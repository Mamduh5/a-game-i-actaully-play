"""Verify the closed Enduring Influence fact for either authenticated caster seat."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
TIMELINE = (0, 1, 2, 61, 121, 181, 193, 194, 210, 211, 217, 222)
STANDARD = [1, 61, 121, 181, 241]
ACTIVE_BLEED = [61, 121, 121, 181, 181, 181, 241, 241, 241]
ARMS = {
    "steady": (STANDARD, ACTIVE_BLEED, 402),
    "gap": ([1, 217], [61, 121, 181], 471),
    "light": (STANDARD[:-1], ACTIVE_BLEED[:-3], 51),
    "unruned": (STANDARD, [], 420),
}


def exercise(exe, evidence, caster, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "WP21_ENDURING_PEER ",
        AGIP_ENDURING_ARM=arm, AGIP_ENDURING_CASTER=caster, AGIP_ENDURING_CAPTURE=str(evidence),
    )
    host, guest = sessions
    weapon, bleed, boundary_hp = ARMS[arm]
    facts = [{"began": 1, "discovery": "P16", "elapsed": 210, "owner": caster, "source_life": 1,
              "target": "target", "target_life": 1, "verified_at": 211}] if arm == "steady" else []
    ticks = list(TIMELINE if arm == "light" else (*TIMELINE, 241, 255))
    expected_acks = [1, 2, 193, 194] if caster == "guest" and arm == "gap" else [1, 2] if caster == "guest" else [1]
    observations = recipient["observations"]
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["caster"] == caster and row["arm"] == arm for row in (authority, recipient))
        and (authority["role"], recipient["role"]) == ("host", "guest")
        and authority["facts"] == facts and authority["weapon"] == weapon and authority["bleed"] == bleed
        and not any(recipient[field] for field in ("facts", "weapon", "bleed"))
        and recipient["acks"] == expected_acks
        and authority["observations"] == observations and [row[0] for row in observations] == ticks
        and observations[0][1] == (149 if arm == "light" else 500) and dict(observations).get(211) == boundary_hp
        and all(0 < later[1] <= earlier[1] for earlier, later in zip(observations, observations[1:]))
        and host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0
        and all(row["host_drain_site"] for row in host["diagnostics"])
        and guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"]
        and (not rendered or (evidence / "enduring-211.png").stat().st_size > 24)
    )
    result = {"passed": passed, "authority": authority, "recipient": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Enduring Influence evidence diverged in {evidence}")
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
        exercise(exe, evidence, options.caster, options.arm, options.rendered)
        return
    evidence.mkdir()
    matrix = {}
    for caster in CASTERS:
        for arm in ARMS:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", caster, arm, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", caster, arm, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed Enduring Influence facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
