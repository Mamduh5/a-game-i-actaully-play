"""Check the original P02 mastery fact and visible opponents for either caster."""

import argparse
import json
from math import isclose
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
ARMS = ("learned", "unlearned")
OPPONENTS = ("first", "second", "third", "fourth")
TICKS = (0, 1, 7, 8, 60, 61, 70, 71, 120, 121, 126, 133, 134, 194, 195, 196, 205, 206, 209)
FINISHES = [["first", 7, 8], ["second", 71, 71], ["third", 133, 134], ["fourth", 195, 196]]


def expected_facts(caster, learned):
    if not learned:
        return []
    finishers = [{"target": target, "target_life": 1, "source_life": 1, "activation": launch,
                  "committed": launch, "contact_tick": contact}
                 for (target, contact, _), launch in zip(FINISHES[:3], (1, 61, 121), strict=True)]
    return [{"discovery": "H06", "owner": caster, "source": "P02", "source_slot": 3, "finishers": finishers}]


def valid_samples(observations, learned):
    if [row[0] for row in observations] != list(TICKS):
        return False
    for tick, position, alive, darts in observations:
        gone = {target for target, _, closed in FINISHES if learned and tick >= closed}
        expected_y = 128 + min(6, max(0, tick - 205) * 100 / 60)
        if position[0] != 62 or not isclose(position[1], expected_y, rel_tol=0, abs_tol=0.001):
            return False
        if alive != sorted(set(OPPONENTS) - gone):
            return False
        if darts not in (0, 1) or (not learned and darts != 0) or (tick == 126 and darts != int(learned)):
            return False
    return True


def exercise(executable, evidence, caster, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        executable, evidence, rendered, "WP21_MASTERY_PEER ",
        AGIP_MASTERY_CASTER=caster, AGIP_MASTERY_ARM=arm, AGIP_MASTERY_CAPTURE=str(evidence),
    )
    host, guest = sessions
    learned = arm == "learned"
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["caster"] == caster and row["arm"] == arm for row in (authority, recipient))
        and (authority["role"], recipient["role"]) == ("host", "guest")
        and authority["finishes"] == (FINISHES if learned else [])
        and authority["facts"] == expected_facts(caster, learned)
        and not recipient["finishes"] and not recipient["facts"]
        and recipient["acks"] == ([1, 205, 206] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"]
        and valid_samples(recipient["observations"], learned)
        and host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0
        and all(row["host_drain_site"] for row in host["diagnostics"])
        and guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"]
        and (not rendered or (evidence / "mastery-126.png").stat().st_size > 24)
    )
    result = {"passed": passed, "authority": authority, "recipient": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Companion Mastery peer evidence diverged in {evidence}")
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
                raise RuntimeError(f"Rendering changed Companion Mastery facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
