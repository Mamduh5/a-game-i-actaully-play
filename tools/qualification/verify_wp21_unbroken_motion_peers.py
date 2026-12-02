"""Check accepted ground movement and Unbroken Motion on either native seat."""

import argparse
import json
from math import isclose
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
ARMS = ("undying", "stationary", "safe", "no-hit")
TICKS = (0, 1, 2, 18, 30, 31, 32, 60, 61, 62, 78, 90, 91, 92, 110)
STRIKES = [1, 61]
RELEASES = [31, 91]


def expected_facts(caster, arm):
    if arm != "undying":
        return []
    strikes = [{"activation": tick, "committed": tick, "contact": tick, "life": 1, "target": "striker"}
               for tick in STRIKES]
    evasions = [{"activation": index, "attacker": "striker", "attacker_life": 1,
                 "committed": committed, "released": released, "distance": 47086}
                for index, (committed, released) in enumerate(zip(STRIKES, RELEASES, strict=True), 1)]
    return [{"discovery": "P17", "owner": caster, "life": 1, "verified_at": 91,
             "distance": 94172, "strikes": strikes, "evasions": evasions}]


def valid_samples(observations, arm):
    if [row[0] for row in observations] != list(TICKS):
        return False
    stationary = arm == "stationary"
    for tick, position, hp, striker_hp, warnings in observations:
        travel = 0 if stationary else min(46, max(0, tick - 1) * 100 / 60)
        if not stationary and tick >= 62:
            travel = max(0, 46 - (tick - 61) * 100 / 60)
        if not isclose(position, 128 + travel, abs_tol=0.001, rel_tol=0):
            return False
        incoming = sum(release <= tick for release in RELEASES) if stationary else 0
        strikes = sum(strike <= tick for strike in STRIKES) if arm != "no-hit" else 0
        visible = arm != "safe" and (1 <= tick < 31 or 61 <= tick < 91)
        if (hp, striker_hp, warnings) != (100 - 4 * incoming, 400 - 20 * strikes, int(visible)):
            return False
    return True


def exercise(executable, evidence, caster, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        executable, evidence, rendered, "WP21_MOTION_PEER ",
        AGIP_UNBROKEN_CASTER=caster, AGIP_UNBROKEN_ARM=arm, AGIP_UNBROKEN_CAPTURE=str(evidence),
    )
    host, guest = sessions
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["caster"] == caster and row["arm"] == arm for row in (authority, recipient))
        and (authority["role"], recipient["role"]) == ("host", "guest")
        and authority["strikes"] == ([] if arm == "no-hit" else STRIKES)
        and authority["incoming"] == (RELEASES if arm == "stationary" else [])
        and authority["facts"] == expected_facts(caster, arm)
        and authority["evasions"] == (2 if arm in ("undying", "no-hit") else 0)
        and not any(recipient[field] for field in ("strikes", "incoming", "facts"))
        and recipient["acks"] == ([1, 2, 61, 62] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"]
        and valid_samples(recipient["observations"], arm)
        and host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0
        and all(row["host_drain_site"] for row in host["diagnostics"])
        and guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"]
        and (not rendered or all((evidence / f"motion-{tick}.png").stat().st_size > 24 for tick in (18, 91)))
    )
    result = {"passed": passed, "authority": authority, "recipient": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Unbroken Motion peer evidence diverged in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--arm", choices=ARMS)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if bool(options.caster) != bool(options.arm) or (options.rendered and not options.arm):
        parser.error("a single run requires --caster and --arm")
    executable = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if options.arm:
        exercise(executable, evidence, options.caster, options.arm, options.rendered)
        return
    evidence.mkdir()
    matrix = {}
    for caster in CASTERS:
        for arm in ARMS:
            label = f"{caster}-{arm}"
            headless = exercise(executable, evidence / f"headless-{label}", caster, arm, False)
            rendered = exercise(executable, evidence / f"rendered-{label}", caster, arm, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed Unbroken Motion facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
