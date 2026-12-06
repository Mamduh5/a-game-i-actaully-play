"""Compare the original weapon Burn and natural-expiry cue across native peers."""

import argparse
import json
from pathlib import Path

from verify_c10_lingering_peers import run_status_peers


SAMPLE_TICKS = (0, 1, 61, 121, 181, 182, 241, 301, 311, 316, 321, 327, 332)
EXPIRY = 316


def check(exe, evidence, caster, rank, rendered):
    exits, host, guest, sessions = run_status_peers(
        exe, evidence, rendered, "C10_WEAPON_BURN_FINALE_PEER ",
        AGIP_INTEGRATION_FIXTURE="c10_weapon_burn_finale_peer_probe",
        AGIP_LINGERING_CASTER=caster, AGIP_LINGERING_RANK=str(rank), AGIP_LINGERING_CAPTURE=str(evidence),
    )
    pulses = [(61, 7), (121, 8), (181, 8)]
    if rank >= 4:
        pulses.extend([(241, 8), (301, 8)])
    final = [EXPIRY] if rank == 5 else []
    expected = []
    for tick in SAMPLE_TICKS:
        hp = 200 - 20 * (tick >= 1) - sum(damage for due, damage in pulses if due <= tick)
        hp -= 14 * bool(final and tick >= EXPIRY)
        burn_cue = next((due for due, _ in pulses if due <= tick < due + 10), -1)
        final_cue = EXPIRY if final and EXPIRY <= tick < EXPIRY + 10 else -1
        expected.append([tick, hp * 1_000_000, burn_cue, final_cue])
    server, client = sessions
    captures = [evidence / f"weapon-burn-finale-{tick}.png" for tick in (311, 316, 327)]
    passed = (
        exits == [0, 0] and host["role"] == "host" and guest["role"] == "guest"
        and all(row["passed"] and row["rank"] == rank and row["caster"] == caster for row in (host, guest))
        and host["strikes"] == [1] and host["burns"] == [due for due, _ in pulses] and host["final_hits"] == final
        and guest["acks"] == ([1, 2] if caster == "guest" else [1])
        and host["observations"] == guest["observations"] == expected
        and server["passed"] and server["admitted"] == server["departures"] == 1
        and server["lost"] == server["rejected"] == 0
        and all(item["host_drain_site"] for item in server["diagnostics"])
        and client["passed"] and client["frames"] == 2 and not client["diagnostics"]
        and (not rendered or all(path.is_file() and path.read_bytes()[:8] == b"\x89PNG\r\n\x1a\n" for path in captures))
    )
    result = {"passed": passed, "host": host, "guest": guest, "sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Weapon Burn finale evidence failed in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    args = parser.parse_args()
    exe = args.exe.resolve(strict=True)
    evidence = args.evidence.resolve()
    evidence.mkdir(parents=True)
    matrix = {}
    for caster in ("host", "guest"):
        for rank in (0, 4, 5):
            arm = f"{caster}-rank-{rank}"
            headless = check(exe, evidence / arm / "headless", caster, rank, False)
            rendered = check(exe, evidence / arm / "rendered", caster, rank, True)
            if headless != rendered:
                raise RuntimeError(f"Rendered and headless receipts differ for {arm}")
            matrix[arm] = headless
            print(f"{arm}: matching authenticated receipts", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
