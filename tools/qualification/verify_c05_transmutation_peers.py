"""Check the H08 field after a scoped manual command from either native seat."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

ARMS = ("spread", "paired", "lone")
CASTERS = ("host", "guest")
TICKS = (0, 1, 2, 31, 32, 61, 91, 92, 121, 126, 130)
FIELD = [[130, 128, 48, 2, 122]]


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C05_TRANSMUTATION_PEER ",
        AGIP_TRANSMUTATION_ARM=arm, AGIP_TRANSMUTATION_CASTER=caster,
        AGIP_TRANSMUTATION_CAPTURE=str(evidence),
    )
    samples = authority["observations"]
    by_tick = {row[0]: row[1:] for row in samples}
    spread = arm == "spread"
    burns = [["donor", 61], ["donor", 121]]
    if spread:
        burns.insert(1, ["receiver", 92])
    pulses = [32, 62, 92] if arm == "paired" else []
    marks = [120, 151] if spread else [120]
    field_matches = (
        [row[0] for row in samples] == list(TICKS)
        and all(by_tick[tick][0] == (FIELD if 2 <= tick < 122 else []) for tick in TICKS)
        and by_tick[31][1] == [] and by_tick[32][1] == marks and by_tick[126][1] == []
        and (not spread or (by_tick[32][2][2] is True and by_tick[92][2][2] is False
                            and by_tick[91][2][1] == 0 and by_tick[92][2][1] == -1
                            and by_tick[92][2][0] != by_tick[91][2][0]))
    )
    host_session, guest_session = sessions
    passed = (
        exits == [0, 0] and authority["role"] == "host" and recipient["role"] == "guest"
        and all(facts["passed"] and facts["arm"] == arm and facts["caster"] == caster
                for facts in (authority, recipient))
        and field_matches and samples == recipient["observations"]
        and authority["casts"] == [2] and authority["strikes"] == [1]
        and authority["burns"] == burns and authority["pulses"] == pulses
        and not recipient["casts"] and not recipient["strikes"] and not recipient["burns"] and not recipient["pulses"]
        and recipient["acks"] == ([1, 2, 3] if caster == "guest" else [1])
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(event["host_drain_site"] for event in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / f"transmutation-peer-{tick}.png").is_file() for tick in (32, 126)))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Transmutation peer evidence diverged in {evidence}")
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
                raise RuntimeError(f"Rendering changed the Transmutation receipt for {label}")
            matrix[label] = headless
            print(f"{label}: matched both displays", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
