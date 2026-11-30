"""Verify personal area discovery and cover on both authenticated caster seats."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
ARMS = ("sword-open", "sword-screen", "staff-screen")
SAMPLE_TICKS = (0, 1, 2, 25, 26, 61, 97, 101)


def expected_case(arm, caster):
    staff = arm == "staff-screen"
    hits_rear = arm != "sword-screen"
    hit_ticks = (25, 97) if staff else (1, 61)
    damage = 24 if staff else 20
    targets = ("front", "left", "rear") if hits_rear else ("front", "left")
    visible = targets if arm == "sword-open" else ("front", "left")
    samples = [
        [tick, dict.fromkeys(visible, 100 - damage * sum(due <= tick for due in hit_ticks))]
        for tick in SAMPLE_TICKS
    ]
    facts = []
    if hits_rear:
        facts.append({
            "activation": 1, "at": hit_ticks[0], "discovery": "P15", "owner": caster,
            "source": "W03" if staff else "W01", "source_life": 1, "source_slot": 0,
            "targets": dict.fromkeys(targets, 1),
        })
    return {
        "hits": [[tick, target] for tick in hit_ticks for target in targets],
        "facts": facts,
        "rear_hp": 100 - 2 * damage * int(hits_rear),
        "samples": samples,
        "capture": 26 if staff else 2,
    }


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "WP21_BOUNDARY_PEER ",
        AGIP_BOUNDARY_ARM=arm, AGIP_BOUNDARY_CASTER=caster, AGIP_BOUNDARY_CAPTURE=str(evidence),
    )
    expected = expected_case(arm, caster)
    guest_acks = [1, 99, 100] if caster == "guest" else [1]
    host_session, guest_session = sessions
    capture = evidence / f"boundary-{expected['capture']}.png"
    passed = (
        exits == [0, 0]
        and all(result["passed"] and result["arm"] == arm and result["caster"] == caster
                for result in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and sorted(authority["hits"]) == expected["hits"] and authority["facts"] == expected["facts"]
        and authority["rear_hp"] == expected["rear_hp"]
        and recipient["hits"] == recipient["facts"] == recipient["host_view"] == []
        and recipient["rear_hp"] == -1 and authority["acks"] == [] and recipient["acks"] == guest_acks
        and authority["host_view"] == authority["observations"] == recipient["observations"] == expected["samples"]
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or (capture.is_file() and capture.stat().st_size > 24))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Beyond the Boundary peer evidence diverged in {evidence}")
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
                raise RuntimeError(f"Rendering changed the Beyond the Boundary receipt for {label}")
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Passed 12 native Beyond the Boundary peer runs with matching renderer receipts")


if __name__ == "__main__":
    main()
