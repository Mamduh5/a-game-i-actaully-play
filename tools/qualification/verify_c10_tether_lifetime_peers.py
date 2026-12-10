"""Verify Arcane Tether lifetime and Final Resonance on separate native seats."""

import argparse
import json
import os
from pathlib import Path

from verify_c10_lingering_peers import run_status_peers


CASES = {
    "base": (0, ((1, 91), (121, 211)), 137, (84, 97, 125)),
    "extended": (4, ((1, 158), (159, 316)), 175, (151, 165)),
    "screen": (4, ((1, 158), (159, 316)), 175, (120, 138, 151, 165)),
    "late-rank": (4, ((1, 91), (121, 278), (279, 436)), 281, (84, 97, 125, 272)),
}
EXPIRY = 158
FINALE_CASES = {
    arm: (5, ((1, EXPIRY), (EXPIRY + 1, 316)), 175, (151, EXPIRY, 169))
    for arm in ("fifth", "fifth-screened", "fifth-legacy", "fifth-late")
}
CASES.update(FINALE_CASES)
ENDPOINTS = [[170, 128], [218, 128]]


def expected(arm, links, last):
    screened = range(124, 147) if arm == "screen" else ()
    pulses = [tick for start, end in links for tick in range(start + 15, min(end, last) + 1, 15)
              if tick not in screened]
    hit_rows = sorted([tick, target] for tick in pulses for target in ("target", "endpoint"))
    finale = arm == "fifth"
    final_hits = [[EXPIRY, "endpoint"], [EXPIRY, "target"]] if finale else []
    samples = []
    for tick in range(last + 1):
        hp = 200 - 8 * sum(pulse <= tick for pulse in pulses)
        visible = any(start <= tick < end for start, end in links) and tick not in screened
        if arm in FINALE_CASES:
            hp = hp * 1_000_000 - (6_977_778 if finale and tick >= EXPIRY else 0)
        sample = [tick, hp, hp, ENDPOINTS if visible else []]
        if arm in FINALE_CASES:
            sample.append([170, 218] if finale and EXPIRY <= tick < EXPIRY + 10 else [])
        samples.append(sample)
    return hit_rows, final_hits, samples


def run(exe, folder, caster, arm, rendered):
    exits, host, guest, sessions = run_status_peers(
        exe, folder, rendered, "C10_TETHER_LIFETIME_PEER ",
        AGIP_LINGERING_CASTER=caster, AGIP_LINGERING_CAPTURE=str(folder), AGIP_TETHER_LIFETIME_ARM=arm,
    )
    result = {"host": host, "guest": guest}
    (folder / "receipt.json").write_text(json.dumps({**result, "sessions": sessions}, indent=2) + "\n", encoding="utf-8")
    assert exits == [0, 0], folder
    rank, links, last, captures = CASES[arm]
    hits, final_hits, observations = expected(arm, links, last)
    for role, receipt in result.items():
        assert receipt["passed"] and receipt["role"] == role and receipt["caster"] == caster, (folder, receipt)
        assert receipt["arm"] == arm and receipt["rank"] == rank, (folder, receipt)
        assert receipt["observations"] == observations, (folder, role, next(
            ((got, want) for got, want in zip(receipt["observations"], observations) if got != want), None))
    assert sorted(host["hits"]) == hits and not guest["hits"], folder
    assert sorted(host["final_hits"]) == final_hits and not guest["final_hits"], folder
    assert guest["acks"] == ([1, 2] if caster == "guest" else [1]), folder
    authority, recipient = sessions
    assert authority["passed"] and authority["admitted"] == authority["departures"] == 1, folder
    assert authority["lost"] == authority["rejected"] == 0, folder
    assert all(event["host_drain_site"] for event in authority["diagnostics"]), folder
    assert recipient["passed"] and not recipient["diagnostics"] and recipient["frames"] == 2, folder
    if rendered:
        for tick in captures:
            png = folder / f"tether-lifetime-{tick}.png"
            assert png.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), png
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=("host", "guest"))
    scopes = parser.add_mutually_exclusive_group()
    scopes.add_argument("--arm", choices=CASES)
    scopes.add_argument("--resonance-only", action="store_true")
    args = parser.parse_args()
    if bool(args.caster) != bool(args.arm):
        parser.error("Supply both --caster and --arm for a focused replay")
    os.environ["AGIP_INTEGRATION_FIXTURE"] = "c10_tether_lifetime_peer_probe"
    executable = args.executable.resolve(strict=True)
    evidence = args.evidence.resolve()
    evidence.mkdir(parents=True)
    matrix = {}
    arms = (args.arm,) if args.arm else (FINALE_CASES if args.resonance_only else CASES)
    for caster in ((args.caster,) if args.caster else ("host", "guest")):
        for arm in arms:
            label = f"{caster}-{arm}"
            result = run(executable, evidence / f"headless-{label}", caster, arm, False)
            assert result == run(executable, evidence / f"rendered-{label}", caster, arm, True), label
            matrix[label] = result
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"{len(matrix)} native Arcane Tether case pairs matched across render modes.")


if __name__ == "__main__":
    main()
