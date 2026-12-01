"""Compare Recovery Surge HP on the authority and an authenticated recipient."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

ARMS = {"surge": (5, 2500, 3650), "above": (5, 2600, 3405), "rank-four": (4, 2500, 3305)}
CASTERS = ("host", "guest")
CAPTURE_TICKS = (7, 61)


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C09_RECOVERY_SURGE_PEER ",
        AGIP_RECOVERY_SURGE_ARM=arm, AGIP_RECOVERY_SURGE_CASTER=caster,
        AGIP_RECOVERY_SURGE_CAPTURE=str(evidence),
    )
    rank, crossing_hp, recovered_hp = ARMS[arm]
    samples = [
        [0, 10000, 10000, 400],
        [1, 10000, 10000, 380],
        [7, crossing_hp, 10000, 380],
        [60, crossing_hp, 10000, 380],
        [61, recovered_hp, 10000, 357],
        [70, recovered_hp, 10000, 357],
    ]
    host_session, guest_session = sessions
    passed = (
        exits == [0, 0] and authority["role"] == "host" and recipient["role"] == "guest"
        and all(facts["passed"] and facts["arm"] == arm and facts["rank"] == rank
                and facts["caster"] == caster and facts["observations"] == samples
                for facts in (authority, recipient))
        and authority["wounds"] == [7] and authority["strikes"] == [1, 61] and authority["bleeds"] == [61]
        and not recipient["wounds"] and not recipient["strikes"] and not recipient["bleeds"]
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(event["host_drain_site"] for event in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / f"recovery-surge-{tick}.png").is_file() for tick in CAPTURE_TICKS))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Recovery Surge peer evidence diverged in {evidence}")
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
    matrix = {}
    for caster in CASTERS:
        for arm in ARMS:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", arm, caster, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", arm, caster, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed the Recovery Surge receipt for {label}")
            matrix[label] = headless
            print(f"{label}: matched both displays", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
