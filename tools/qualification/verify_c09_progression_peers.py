"""Verify C09 Fracture and Reprisal outcomes on two authenticated Windows peers."""

import argparse
from fractions import Fraction
import json
import os
from pathlib import Path

from verify_c10_lingering_peers import run_status_peers


CASTERS = ("host", "guest")
EXPOSURE = ("single-owner", "two-owners", "rank-four")
REPRISAL = ("hostile-barrier", "self-payment")


def verify_exposure(authority, caster, arm):
    observations = authority["observations"]
    ticks = [0, 1, 61, 121, 181, 190]
    assert [row[0] for row in observations] == ticks, observations
    assert authority["caster_ward"] == []
    assert all(row[2:] == [100, 0, False] for row in observations), observations

    sword_hits = [[tick, "W01", seat, "target"] for tick in ticks[1:5] for seat in CASTERS]
    assert sorted(authority["contacts"]) == sorted(sword_hits), authority["contacts"]
    both = arm == "two-owners"
    reductions = [0, 800, 1800, 3000]
    expected_stocks = []
    for tick, stacks in zip(ticks, [0, 1, 2, 3, 3, 3], strict=True):
        exposed = 1500 if stacks == 3 and arm != "rank-four" else 0
        expected_stocks.append([
            tick, stacks if both or caster == "host" else 0, stacks if both or caster == "guest" else 0,
            min(3000, reductions[stacks] * (2 if both else 1)), exposed,
        ])
    assert authority["stocks"] == expected_stocks, authority["stocks"]

    # Each paired Sword wave reads the previous stock. The two rank-five
    # owners contribute one 15% bonus to each hit, and one owner
    # contributes that same bonus to their rank-zero teammate.
    expected_hp = 400_000_000
    assert observations[0][1] == expected_hp
    for before, after in zip(expected_stocks[:4], observations[1:5], strict=True):
        _, _, _, reduction, exposure = before
        effective_defense = Fraction(10_000 - reduction, 100)
        hit = Fraction(20 * 100 * 1_000_000, 100 + effective_defense)
        expected_hp -= 2 * round(hit * Fraction(10_000 + exposure, 10_000))
        assert abs(after[1] - expected_hp) <= 2, (after, expected_hp)
    assert observations[-1][1] == observations[-2][1], observations


def verify_reprisal(authority, caster, arm):
    observations = authority["observations"]
    ticks = [0, 1, 18, 19, 23]
    assert [row[0] for row in observations] == ticks, observations
    assert authority["stocks"] == []
    hits = authority["contacts"]
    if arm == "hostile-barrier":
        expected_ward = [0, 18, 17, 1, 1]
        assert [row[2] for row in observations] == [100] * len(ticks), observations
        assert [row[4] for row in observations] == [False, False, False, True, True], observations
        assert sorted(hits[:2]) == [
            [1, "H01.siphon_pulse", caster, "target"], [1, "W01", caster, "target"],
        ], hits
        assert hits[2:] == [
            [19, "fixture/duelist", "target", caster], [19, "P12", caster, "target"],
        ], hits
        assert [row[1] for row in observations] == [
            400_000_000, 356_000_000, 356_000_000, 341_120_000, 341_120_000,
        ], observations
    else:
        expected_ward = [0] * len(ticks)
        assert [row[2] for row in observations] == [100, 75, 75, 75, 75], observations
        assert all(not row[4] for row in observations), observations
        assert hits == [[1, "W01", caster, "target"]], hits
    assert authority["caster_ward"] == [list(row) for row in zip(ticks, expected_ward, strict=True)]
    assert [row[3] for row in observations] == (expected_ward if caster == "guest" else [0] * len(ticks))


def exercise(exe, evidence, caster, arm, rendered):
    exits, authority, replica, sessions = run_status_peers(
        exe, evidence, rendered, "C09_PROGRESSION_PEER ",
        AGIP_C09_ARM=arm, AGIP_C09_CASTER=caster, AGIP_C09_CAPTURE=str(evidence),
    )
    result = {"authority": authority, "replica": replica, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    assert exits == [0, 0], exits
    rank = 4 if arm == "rank-four" else 5
    for row, role in zip((authority, replica), CASTERS, strict=True):
        assert row["passed"] and (row["caster"], row["arm"], row["role"], row["rank"]) == (caster, arm, role, rank), row
    assert replica["observations"] == authority["observations"], result
    assert not replica["contacts"] and not replica["stocks"] and not replica["caster_ward"], replica
    assert replica["acks"] == ([1, 2] if caster == "guest" else [1]), replica
    host, guest = sessions
    assert host["passed"] and host["admitted"] == host["departures"] == 1 and host["lost"] == host["rejected"] == 0, host
    assert all(row["host_drain_site"] for row in host["diagnostics"]), host
    assert guest["passed"] and guest["frames"] == 2 and not guest["diagnostics"], guest
    if arm in EXPOSURE:
        verify_exposure(authority, caster, arm)
    else:
        verify_reprisal(authority, caster, arm)
    if rendered:
        for tick in (121, 181) if arm in EXPOSURE else (1, 19):
            png = evidence / f"c09-peer-{tick}.png"
            assert png.read_bytes().startswith(bytes.fromhex("89504e470d0a1a0a")), png
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--arm", choices=EXPOSURE + REPRISAL)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if bool(options.caster) != bool(options.arm) or (options.rendered and not options.arm):
        parser.error("a single run requires --caster and --arm")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    os.environ["AGIP_INTEGRATION_FIXTURE"] = "c09_progression_peer_probe"
    if options.arm:
        exercise(exe, evidence, options.caster, options.arm, options.rendered)
        return
    evidence.mkdir()
    matrix = {}
    for caster in CASTERS:
        for arm in EXPOSURE + REPRISAL:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", caster, arm, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", caster, arm, True)
            assert headless == rendered, label
            matrix[label] = headless
            print(f"{label}: headless and rendered outcomes match", flush=True)
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
