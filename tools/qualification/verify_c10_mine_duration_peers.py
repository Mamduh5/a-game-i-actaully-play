"""Compare Runic Mine placement and expiry across authenticated native seats."""

import argparse
import json
import os
from pathlib import Path

from verify_c10_lingering_peers import run_status_peers


CASES = {
    "base-deadline": (0, 151, True),
    "rank-four-deadline": (4, 254, True),
    "rank-four-late": (4, 254, False),
    "learn-after-placement": (4, 151, False),
}


def run(exe, evidence, caster, arm, rendered):
    rank, expiry, hit = CASES[arm]
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C10_MINE_DURATION_PEER ",
        AGIP_LINGERING_CASTER=caster,
        AGIP_LINGERING_CAPTURE=str(evidence),
        AGIP_MINE_DURATION_CASE=arm,
    )
    result = {"host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    assert exits == [0, 0], evidence
    for role, receipt in (("host", authority), ("guest", recipient)):
        assert receipt["passed"] and receipt["role"] == role and receipt["caster"] == caster, (evidence, receipt)
        assert receipt["arm"] == arm and receipt["rank"] == rank, (evidence, receipt)
    assert authority["hits"] == ([expiry] if hit else []) and not recipient["hits"], evidence
    assert recipient["acks"] == ([1, 2] if caster == "guest" else [1]), evidence
    samples = authority["observations"]
    assert samples == recipient["observations"], evidence
    assert [row[0] for row in samples] == [0, 1, expiry - 1, expiry, expiry + 1, expiry + 4], evidence
    assert [row[1] for row in samples] == [False, True, True, not hit, False, False], evidence
    assert samples[1][2] == 1 and samples[2][2] >= 2, evidence
    assert [row[3] for row in samples] == [200] * 3 + [184 if hit else 200] * 3, evidence
    host, guest = sessions
    assert host["passed"] and host["admitted"] == host["departures"] == 1, evidence
    assert host["lost"] == host["rejected"] == 0, evidence
    assert all(event["host_drain_site"] for event in host["diagnostics"]), evidence
    assert guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"], evidence
    if rendered:
        for tick in (expiry - 1, expiry + 1):
            capture = evidence / f"mine-duration-{tick}.png"
            assert capture.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), capture
    return {"host": authority, "guest": recipient}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=("host", "guest"))
    parser.add_argument("--arm", choices=CASES)
    args = parser.parse_args()
    if bool(args.caster) != bool(args.arm):
        parser.error("Supply both --caster and --arm for a focused replay")
    os.environ["AGIP_INTEGRATION_FIXTURE"] = "c10_mine_duration_peer_probe"
    executable = args.executable.resolve(strict=True)
    evidence = args.evidence.resolve()
    evidence.mkdir(parents=True)
    matrix = {}
    for caster in ((args.caster,) if args.caster else ("host", "guest")):
        for arm in ((args.arm,) if args.arm else CASES):
            label = f"{caster}-{arm}"
            headless = run(executable, evidence / f"headless-{label}", caster, arm, False)
            rendered = run(executable, evidence / f"rendered-{label}", caster, arm, True)
            assert headless == rendered, label
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"{len(matrix)} native Runic Mine case pairs matched across render modes.")


if __name__ == "__main__":
    main()
