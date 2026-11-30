"""Verify learned, screened and unlearned Collision Burst across native seats."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

ARMS = ("shared", "opposed", "unearned")
CASTERS = ("host", "guest")
TICKS = (0, 1, 60, 61, 62, 70, 71, 73)


def expected_samples(arm, can_see):
    if not can_see:
        return [[tick, [], []] for tick in TICKS]
    learned = arm != "unearned"
    samples = []
    for tick in TICKS:
        x = 100 if tick == 0 else 120 if tick < 61 else 131
        hp = 100 - 20 * int(tick >= 1) - (48 if learned else 20) * int(tick >= 61)
        rings = [[139, 128, 44, 61, 71]] if learned and 61 <= tick < 71 else []
        samples.append([tick, [x, 128, hp], rings])
    return samples


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C09_COLLISION_PEER ",
        AGIP_COLLISION_ARM=arm, AGIP_COLLISION_CASTER=caster, AGIP_COLLISION_CAPTURE=str(evidence),
    )
    host_session, guest_session = sessions
    host_view = expected_samples(arm, arm != "opposed" or caster == "host")
    guest_view = expected_samples(arm, arm != "opposed" or caster == "guest")
    reactions = [] if arm == "unearned" else [[61, caster, "target"]]
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["arm"] == arm and row["caster"] == caster
                for row in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and authority["strikes"] == [1, 61] and authority["reactions"] == reactions
        and not recipient["strikes"] and not recipient["reactions"] and not recipient["host_view"]
        and recipient["acks"] == ([1, 61, 62] if caster == "guest" else [1])
        and authority["host_view"] == host_view
        and authority["observations"] == recipient["observations"] == guest_view
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(row["host_drain_site"] for row in host_session["diagnostics"])
        and guest_session["passed"] and guest_session["frames"] == 2 and not guest_session["diagnostics"]
        and (not rendered or (evidence / "collision-61.png").stat().st_size > 24)
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Collision Burst peer evidence diverged in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--arm", choices=ARMS)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if bool(options.caster) != bool(options.arm) or (options.rendered and not options.arm):
        parser.error("a single run requires --caster and --arm")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if options.arm:
        exercise(exe, evidence, options.arm, options.caster, options.rendered)
        return
    evidence.mkdir()
    matrix = {}
    for caster in CASTERS:
        for arm in ARMS:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", arm, caster, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", arm, caster, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed Collision Burst facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
