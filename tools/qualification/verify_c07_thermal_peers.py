"""Verify personal Thermal Shock pre-state and cooldown on both native caster seats."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

CASTERS = ("host", "guest")
ARMS = ("paired", "flame", "foreign")
PAIR_SAMPLES = (0, 1, 61, 70, 71, 121, 180, 181, 190, 191, 238)
FOREIGN_SAMPLES = (0, 1, 2, 12, 16)


def expected_samples(arm, burns, shocks):
    if arm == "foreign":
        return [[tick, 200 - 20 * (int(tick >= 1) + int(tick >= 2)), tick >= 1, -1, -1]
                for tick in FOREIGN_SAMPLES]
    strikes = (1, 61, 121, 181)
    damage = [*((tick, 20) for tick in strikes), *zip(burns, (7, 8, 8)), *((tick, 12) for tick in shocks)]
    return [[tick, 200 - sum(amount for due, amount in damage if due <= tick),
             arm == "paired" and tick >= 1,
             next((due for due in burns if due <= tick < due + 10), -1),
             next((due for due in shocks if due <= tick < due + 10), -1)]
            for tick in PAIR_SAMPLES]


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C07_THERMAL_PEER ",
        AGIP_THERMAL_ARM=arm, AGIP_THERMAL_CASTER=caster, AGIP_THERMAL_CAPTURE=str(evidence),
    )
    other = "guest" if caster == "host" else "host"
    burns = [] if arm == "foreign" else [61, 121, 181]
    shocks = [61, 181] if arm == "paired" else []
    sword_hits = [[1, other], [2, caster]] if arm == "foreign" else [[tick, caster] for tick in (1, 61, 121, 181)]
    prestate = [True, False, False] if arm == "foreign" else []
    captures = (1, 12) if arm == "foreign" else (61, 121, 181)
    guest_acks = ([1, 2] if arm == "foreign" else [1, 181, 182]) if caster == "guest" else [1]
    host_session, guest_session = sessions
    passed = (
        exits == [0, 0]
        and all(facts["passed"] and facts["arm"] == arm and facts["caster"] == caster
                for facts in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and authority["sword_hits"] == sword_hits and authority["burns"] == burns and authority["shocks"] == shocks
        and authority["foreign_prestate"] == prestate and recipient["foreign_prestate"] == []
        and recipient["acks"] == guest_acks
        and authority["observations"] == recipient["observations"] == expected_samples(arm, burns, shocks)
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / f"thermal-{tick}.png").is_file() for tick in captures))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Thermal Shock peer evidence diverged in {evidence}")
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
                raise RuntimeError(f"Rendering changed the Thermal Shock receipt for {label}")
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Passed 12 native Thermal Shock peer runs with matching renderer receipts")


if __name__ == "__main__":
    main()
