"""Check exact Frozen Wounds damage and Chill expiry on native peers."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

ARMS = {"paired": 390, "half": 345, "immune": 300, "bleed": 300}
CASTERS = ("host", "guest")
TICKS = (0, 1, 61, 120, 121, 122, 180, 181, 182, 272)


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C07_FROZEN_PEER ",
        AGIP_FROZEN_ARM=arm, AGIP_FROZEN_CASTER=caster, AGIP_FROZEN_CAPTURE=str(evidence),
    )
    damage = ((1, 2000), (61, ARMS[arm]), (121, ARMS[arm]), (181, 300))
    observations = [[tick, 20000 - sum(amount for due, amount in damage if due <= tick),
                     arm != "bleed" and 1 <= tick <= 121] for tick in TICKS]
    stacks = [[tick, int(1 <= tick < 181)] for tick in TICKS]
    host_session, guest_session = sessions
    passed = (
        exits == [0, 0] and authority["role"] == "host" and recipient["role"] == "guest"
        and all(facts["passed"] and facts["arm"] == arm and facts["caster"] == caster
                and facts["observations"] == observations for facts in (authority, recipient))
        and authority["strikes"] == [1] and authority["bleeds"] == [61, 121, 181]
        and authority["bleed_stacks"] == stacks and recipient["bleed_stacks"] == []
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / f"frozen-{tick}.png").is_file() for tick in (121, 181)))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Frozen Wounds peer evidence diverged in {evidence}")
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
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if options.arm:
        exercise(exe, evidence, options.arm, options.caster, options.rendered)
        return
    evidence.mkdir(parents=True)
    matrix = {}
    for caster in CASTERS:
        for arm in ARMS:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", arm, caster, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", arm, caster, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed the Frozen Wounds receipt for {label}")
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Passed 16 native Frozen Wounds peer runs with matching renderer receipts")


if __name__ == "__main__":
    main()
