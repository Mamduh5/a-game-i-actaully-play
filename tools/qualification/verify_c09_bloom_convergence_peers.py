"""Compare the approved Bloom Convergence contact and cascade across native caster seats."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
TICKS = (0, 1, 2, 5, 10, 11, 13)
CASE_HEALTH = {
    "overlap": {"lane_2": 60, "lane_3": 68},
    "screen": {"lane_2": 84, "lane_3": 84},
    "rank-four": {"lane_2": 68, "lane_3": 68},
    "triple": {"lane_2": 44, "lane_3": 52},
    "convergent-kill": {"lane_3": 48},
}


def expected(arm):
    defeats = [[1, "W01", "lane_0"], [1, "W01", "lane_1"]]
    centers = [[130, 110, 40, 1, 11], [130, 146, 40, 1, 11]]
    contacts = [] if arm in ("screen", "rank-four") else [[157, 128, 5, 1, 11]]
    initial = {"lane_0": 10, "lane_1": 10, "lane_2": 100, "lane_3": 100}
    if arm == "triple":
        initial["lane_4"] = 10
        defeats.append([1, "W01", "lane_4"])
        centers.append([130, 128, 40, 1, 11])
    if arm == "convergent-kill":
        initial["lane_2"] = 40
        defeats.append([1, "P09", "lane_2"])
        centers.append([157, 128, 46, 1, 11])
    samples = [[tick, initial if tick == 0 else CASE_HEALTH[arm],
                centers if 1 <= tick < 11 else [], contacts if 1 <= tick < 11 else []] for tick in TICKS]
    return defeats, samples


def exercise(exe, evidence, caster, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C09_BLOOM_PEER ",
        AGIP_BLOOM_ARM=arm, AGIP_BLOOM_CASTER=caster, AGIP_BLOOM_CAPTURE=str(evidence),
    )
    host, guest = sessions
    rank = 4 if arm == "rank-four" else 5
    defeats, samples = expected(arm)
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["caster"] == caster and row["arm"] == arm and row["rank"] == rank
                for row in (authority, recipient))
        and (authority["role"], recipient["role"]) == ("host", "guest")
        and authority["eliminations"] == defeats and not recipient["eliminations"]
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"] == samples
        and host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0
        and all(row["host_drain_site"] for row in host["diagnostics"])
        and guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"]
        and (not rendered or all((evidence / f"bloom-peer-{tick}.png").stat().st_size > 24 for tick in (5, 11)))
    )
    result = {"passed": passed, "authority": authority, "recipient": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Bloom Convergence peer evidence diverged in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--arm", choices=CASE_HEALTH)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if bool(options.caster) != bool(options.arm) or (options.rendered and not options.arm):
        parser.error("a single run requires --caster and --arm")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if options.arm:
        exercise(exe, evidence, options.caster, options.arm, options.rendered)
        return
    evidence.mkdir()
    matrix = {}
    for caster in CASTERS:
        for arm in CASE_HEALTH:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", caster, arm, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", caster, arm, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed Bloom Convergence facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
