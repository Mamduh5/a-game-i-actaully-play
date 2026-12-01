"""Check paid Force impact ownership and opposing controls across authenticated seats."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
TICKS = (0, 1, 2, 45, 60, 61, 62, 120, 121, 125)
FINAL_X = {"force": 132, "no-force": 119, "open": 139, "resting": 132, "braced": 119}


def expected(arm, caster):
    pushed = arm in ("force", "open", "resting")
    x = FINAL_X[arm]
    contacts = [[1, "first", x, pushed], [61, "second", x, pushed]]
    if arm != "open":
        contacts.append([121, "second", x, pushed])
    observations = []
    initial_x = 132 if arm == "resting" else 119
    for tick in TICKS:
        targets = {}
        for target, y in (("first", 128), ("second", 215)):
            hits = sum(due <= tick and who == target for due, who, _, _ in contacts)
            targets[target] = [x if hits else initial_x, y, 300 - 20 * hits]
        observations.append([tick, targets])
    facts = []
    if arm == "force":
        first = {"activation": 1, "approach": 13, "at": 1, "shape": 0, "solid": "impact-wall",
                 "source_life": 1, "target": "first", "target_life": 1}
        second = dict(first, activation=61, at=61, target="second")
        facts.append({"discovery": "P13", "first": first, "second": second, "owner": caster,
                      "source": "W01", "source_slot": 0})
    return contacts, facts, observations


def exercise(exe, evidence, caster, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "WP21_IMPACT_PEER ",
        AGIP_IMPACT_ARM=arm, AGIP_IMPACT_CASTER=caster, AGIP_IMPACT_CAPTURE=str(evidence),
    )
    host, guest = sessions
    contacts, facts, observations = expected(arm, caster)
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["caster"] == caster and row["arm"] == arm for row in (authority, recipient))
        and (authority["role"], recipient["role"]) == ("host", "guest")
        and authority["facts"] == facts and authority["contacts"] == contacts
        and not recipient["facts"] and not recipient["contacts"]
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"] == observations
        and host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0
        and all(row["host_drain_site"] for row in host["diagnostics"])
        and guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"]
        and (not rendered or (evidence / "impact-61.png").stat().st_size > 24)
    )
    result = {"passed": passed, "authority": authority, "recipient": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Geometry of Impact evidence diverged in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--arm", choices=FINAL_X)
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
        for arm in FINAL_X:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", caster, arm, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", caster, arm, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed Geometry of Impact facts in {label}")
            matrix[label] = headless
            print(f"{label}: both modes matched", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
