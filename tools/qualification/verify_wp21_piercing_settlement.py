"""Rebuild a solo Piercing Mastery award from its original profile frontier."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


PROBE = "res://dev/fixtures/wp21_piercing_settlement_probe.tscn"
RECEIPT = "WP21_PIERCING_SETTLEMENT "
ADMISSION = "fixture/piercing-admission"


def run_process(command, evidence, label, profile, phase, *extras, interrupt=False):
    log = evidence / f"{label}.log"
    args = [command[0], "--headless", "--log-file", log, *command[1:], "--", phase, profile, *extras]
    environment = {**os.environ, "GODOT_MCP_RUNTIME": "off"}
    process = subprocess.Popen(args, env=environment, creationflags=subprocess.CREATE_NO_WINDOW)
    try:
        if interrupt:
            deadline = time.monotonic() + 12
            marker = profile / "commit-boundary.json"
            while time.monotonic() < deadline and process.poll() is None:
                try:
                    observation = json.loads(marker.read_text(encoding="utf-8"))
                except (FileNotFoundError, PermissionError, json.JSONDecodeError):
                    time.sleep(0.02)
                    continue
                process.kill()
                assert process.wait(timeout=4) != 0, label
                return observation
            raise RuntimeError(f"{label} did not reach the commit boundary. See {log}")
        status = process.wait(timeout=15)
        output = log.read_text(encoding="utf-8")
        errors = [line for line in output.splitlines() if "ERROR:" in line]
        result = next((json.loads(line[len(RECEIPT):]) for line in output.splitlines()
                       if line.startswith(RECEIPT)), {})
        assert status == 0 and result.get("passed") and not errors, (label, status, result, errors)
        return result
    finally:
        if process.poll() is None:
            process.kill()
            process.wait(timeout=4)


def check_locked(state, generation=3, frontier=ADMISSION):
    assert state["generation"] == generation, state
    assert state["tick"] == (0 if frontier else -1) and state["frontier_operation"] == frontier, state
    assert (state["known"], state["common"], state["access"], state["priced"], state["prepared"]) == (
        0, 30, "LOCKED", False, ""), state
    assert state["claim"]["status"] == state["purchase"]["status"] == "MISSING", state


def check_awarded(state, issue, resolution):
    assert state["generation"] == 4 and state["tick"] == resolution["tick"], state
    assert state["frontier_operation"] == issue["id"] and state["claim"]["digest"] == issue["digest"], state
    assert state["claim"]["id"] == issue["id"] and state["claim"]["status"] == "COMMITTED", state
    assert (state["known"], state["common"], state["access"], state["priced"], state["prepared"]) == (
        1, 30, "DISCOVERED", True, ""), state
    assert state["purchase"]["status"] == "MISSING", state


def check_replay(first, replay, arm, contacts):
    assert first["arm"] == replay["arm"] == arm, (first, replay)
    assert first["input_sha256"] == replay["input_sha256"], (first, replay)
    assert first["resolution"] == replay["resolution"], (first, replay)
    assert replay["resolution"]["contacts"] == contacts, replay
    assert replay["resolution"]["accepted"] == [
        {"realm": "overworld", "seat": "player", "sequence": 1, "action": "move_to", "point": [72, 128]}], replay
    assert first.get("authorization") == replay.get("authorization"), (first, replay)


def check_purchase(replay, cold):
    purchased = replay["state"]
    assert cold["state"] == purchased, (cold, purchased)
    assert purchased["generation"] == 5 and purchased["known"] == 1, purchased
    assert (purchased["access"], purchased["common"], purchased["priced"], purchased["prepared"]) == (
        "OWNED", 6, False, "W04"), purchased
    assert purchased["claim"] == replay["award_state"]["claim"], purchased
    assert purchased["frontier_operation"] == replay["authorization"]["operation"], purchased
    assert replay["buy"] == purchased["purchase"], purchased
    assert replay["buy"]["status"] == "COMMITTED" and replay["buy_again"]["status"] == "DUPLICATE", replay
    assert replay["buy"]["digest"] == replay["buy_again"]["digest"], replay
    foreign = replay["foreign"]
    check_locked(foreign, generation=1, frontier="")
    assert foreign["apply"]["status"] == "INVALID" and not foreign["acknowledgement"], foreign
    assert foreign["buy"]["status"] == "MISSING", foreign


def exercise(command, evidence, scratch):
    observations = {}
    for boundary in ("refused", "before", "after"):
        profile = scratch / boundary
        profile.mkdir()
        first = run_process(command, evidence, f"{boundary}-start", profile, "start", "aligned", boundary,
                            interrupt=boundary != "refused")
        replay = run_process(command, evidence, f"{boundary}-replay", profile, "replay")
        cold = run_process(command, evidence, f"{boundary}-cold", profile, "inspect")
        check_locked(first["entry"])
        check_replay(first, replay, "aligned", [["front", 6], ["rear", 9]])
        resolution = replay["resolution"]
        assert resolution["tick"] == 10, resolution
        assert resolution["fact"] == {
            "discovery": "W04", "owner": "player", "source": "P04", "activation": 1,
            "source_slot": 6, "source_life": 1, "first": ["front", 1, 6], "second": ["rear", 1, 9]}, resolution
        assert first["attempted"] and replay["attempted"], (first, replay)
        issue = replay["issue"]
        assert issue["id"] == replay["authorization"]["operation"], replay
        assert issue["status"] == ("DUPLICATE" if boundary == "after" else "COMMITTED"), replay
        assert replay["issue_again"] == {**issue, "status": "DUPLICATE"}, replay
        if boundary == "after":
            check_awarded(replay["entry"], issue, resolution)
        else:
            check_locked(replay["entry"])
        if boundary == "refused":
            check_locked(first["state"])
            assert first["issue"]["status"] == first["buy"]["status"] == "MISSING", first
            assert first["issue"]["id"] == issue["id"], (first, replay)
        check_awarded(replay["award_state"], issue, resolution)
        check_purchase(replay, cold)
        observations[boundary] = {"initial": first, "replay": replay, "cold": cold}

    for arm, contacts in (("screened", [["front", 6]]), ("off-axis", [["front", 6]]), ("unlearned", [])):
        profile = scratch / arm
        profile.mkdir()
        first = run_process(command, evidence, f"{arm}-start", profile, "start", arm, "none")
        replay = run_process(command, evidence, f"{arm}-replay", profile, "replay")
        check_replay(first, replay, arm, contacts)
        for verdict in (first, replay):
            check_locked(verdict["entry"])
            check_locked(verdict["state"])
            assert not verdict["attempted"] and not verdict["resolution"]["fact"], verdict
            assert verdict["buy"]["status"] == "MISSING", verdict
        observations[arm] = {"initial": first, "replay": replay}
    return observations


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path, help="Windows Dev fixture export or pinned Godot with --project")
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--project", type=Path, help="Exercise the same fixture directly from source")
    options = parser.parse_args()
    command = [options.exe.resolve(strict=True)]
    if options.project:
        command.extend(["--path", options.project.resolve(strict=True), PROBE])
    evidence = options.evidence.resolve()
    evidence.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="agip-wp21-piercing-") as scratch:
        observations = exercise(command, evidence, Path(scratch))
    (evidence / "receipt.json").write_text(json.dumps(observations, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Passed {len(observations)} Piercing Mastery settlement arms")


if __name__ == "__main__":
    main()
