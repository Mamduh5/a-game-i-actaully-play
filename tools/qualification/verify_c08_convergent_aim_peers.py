"""Verify paid Convergent Aim trajectories and contacts across native caster seats."""

import argparse
import json
from math import dist
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
TICKS = (0, 1, 8, 9, 10, 12, 15, 16, 17, 18, 19, 31, 35)
FIRST = [0.975620, -0.219466]
SECOND = [0.971005, 0.239060]
# Goldens from the exact approved C08 rank-five and rank-four controlled paths.
CASES = {
    "split": ([FIRST, SECOND], [[16, "near"], [18, "far"]]),
    "screened": ([FIRST, FIRST], [[16, "near"], [16, "near"]]),
    "dodge": ([FIRST, SECOND], [[16, "near"]]),
    "rank-four": ([[0.962797, -0.270226], [0.985769, -0.168106]], [[16, "near"], [16, "near"]]),
}


def check_samples(observations, headings, hits):
    if [row[0] for row in observations] != list(TICKS):
        return False
    samples = {tick: (points, hp) for tick, points, hp in observations}
    launch, visible = samples[9]
    if len(launch) != 2 or set(visible) != {"near", "far"}:
        return False
    for tick, (points, hp) in samples.items():
        if "near" not in hp or (tick == TICKS[-1] and "far" not in hp):
            return False
        if any(health != 100 - 10 * sum(due <= tick and who == enemy for due, who in hits)
               for enemy, health in hp.items()):
            return False
        if (tick < 9 or tick >= 31) and points:
            return False
        if 9 < tick <= 12:
            if len(points) != 2:
                return False
            for point, at, heading in zip(points, launch, headings, strict=True):
                expected = [coord + 12 * (tick - 9) * axis for coord, axis in zip(at, heading, strict=True)]
                if dist(point, expected) > 0.002:
                    return False
    return True


def exercise(exe, evidence, caster, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C08_CONVERGENT_PEER ",
        AGIP_CONVERGENT_ARM=arm, AGIP_CONVERGENT_CASTER=caster, AGIP_CONVERGENT_CAPTURE=str(evidence),
    )
    host, guest = sessions
    headings, hits = CASES[arm]
    rank = 4 if arm == "rank-four" else 5
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["caster"] == caster and row["arm"] == arm and row["rank"] == rank
                for row in (authority, recipient))
        and (authority["role"], recipient["role"]) == ("host", "guest")
        and authority["paid_source"] == [caster, 3, 9] and authority["visible_targets"] == ["far", "near"]
        and authority["headings"] == headings and authority["hits"] == hits
        and not any(recipient[field] for field in ("paid_source", "visible_targets", "headings", "hits"))
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"]
        and check_samples(recipient["observations"], headings, hits)
        and host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0
        and all(row["host_drain_site"] for row in host["diagnostics"])
        and guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"]
        and (not rendered or all((evidence / f"quills-{tick}.png").stat().st_size > 24 for tick in (12, 19)))
    )
    result = {"passed": passed, "authority": authority, "recipient": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Convergent Aim peer evidence diverged in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--arm", choices=CASES)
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
        for arm in CASES:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", caster, arm, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", caster, arm, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed Convergent Aim facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
