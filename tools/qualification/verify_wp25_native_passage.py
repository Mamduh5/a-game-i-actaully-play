"""Verify a scoped passage with two separate Windows Dev release processes."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, launch, peer_env, wait_for_host
from verify_wp06_session import enroll, keygen, receipt, stop
from storage_support import ROOT, managed_job


def passage_facts(path, marker="WP25_NATIVE "):
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith(marker):
            return json.loads(line[len(marker):])
    raise RuntimeError(f"Missing {marker.strip()} receipt in {path.name}")


# Entry and the three walked module centers of the native seed-2507 fixture.
RETURN_ROUTE = {
    "silent_garden": [(128, 384), (128, 128), (384, 128), (640, 128)],
    "inverted_archive": [(128, 384), (128, 128), (384, 128), (640, 128)],
    "hall_of_echoes": [(384, 384), (128, 384), (128, 128), (384, 128)],
    "fractured_beyond": [(128, 128), (384, 128), (640, 128), (640, 384)],
}


def valid_capture(path):
    """Decode the PNG with the approved native media tool."""
    if not path.is_file():
        return False
    try:
        result = subprocess.run(
            ["magick", "-regard-warnings", f"PNG:{path.resolve()}", "null:"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=8,
        )
    except (OSError, subprocess.TimeoutExpired):
        return False
    return result.returncode == 0


def valid_walk_return(evidence, host, guest, realm, rendered):
    """Cross-check both observed roles against the archived authoritative return."""
    try:
        raw = (evidence / "host-scope" / "return.json").read_bytes()
        if hashlib.sha256(raw).hexdigest() != host["world_digest"]:
            return False
        saved = json.loads(raw)
        if saved["return"] != {key: value for key, value in host.items() if key != "world_digest"}:
            return False
        for key in ("exit_tick", "final_ack", "final_tick", "reentry_tick", "reentry_hp", "legs"):
            if host[key] != guest[key]:
                return False
        end = host["exit_tick"]
        legs = host["legs"]
        if type(end) is not int or end < 760 or not isinstance(legs, list) or len(legs) != 3:
            return False
        previous_tick = 2
        for sequence, (leg, goal) in enumerate(zip(legs, RETURN_ROUTE[realm][1:]), start=3):
            if not isinstance(leg, list) or len(leg) != 4:
                return False
            tick, ack, x, y = leg
            if type(tick) is not int or not previous_tick < tick < end or ack != sequence or (x, y) != goal:
                return False
            previous_tick = tick
        # The return interaction closes on the next simulation tick after the final movement.
        if end != previous_tick + 1 or host["final_ack"] != 5 or host["final_tick"] != end + 60:
            return False
        spawned = end + 30
        later = f"spawn/10:after_exit/{spawned}"
        hp = {"spawn/7:arrival/1": 20, later: 14}
        world = saved["state"]
        actors = world["actors"]
        if (host["spawned_while_empty"] != spawned or host["reentry_tick"] != end + 61
                or world["tick"] != host["reentry_tick"] or world["opportunities"]["after_exit"] != spawned + 60
                or host["reentry_hp"] != hp or actors["host"][0] != "overworld"
                or actors["guest"][:7] != [realm, 1, "20", 0, *RETURN_ROUTE[realm][0], "entry"]):
            return False
        for actor, amount in hp.items():
            if actors[actor][:4] != [realm, 1, str(amount), 0]:
                return False
        return (host["stale_exit_refused"] is True and host["resident_retained"] is True
                and host["later_resident"] is True and guest["returned"] is True
                and guest["exit_cell_retained"] is True
                and (not rendered or valid_capture(evidence / "guest-scope" / "overworld-return.png")))
    except (OSError, ValueError, KeyError, IndexError, TypeError):
        return False


def valid_rescue_scope(host, guest, realm, host_rescue_expected):
    x, y = RETURN_ROUTE[realm][0]
    reports = (host, guest)
    if any(facts.get("realm", "silent_garden") != realm or facts.get("body") != [x + 69, y]
           for facts in reports):
        return False
    if realm == "silent_garden" and not host_rescue_expected:
        # The original guest-rescue receipt predates explicit role labels.
        reverse_fields = {"target", "rescuer", "guest_move_ack", "guest_entry"}
        return all(reverse_fields.isdisjoint(facts) for facts in reports)
    target, rescuer = ("guest", "host") if host_rescue_expected else ("host", "guest")
    if any(facts.get("target") != target or facts.get("rescuer") != rescuer for facts in reports):
        return False
    return not host_rescue_expected or (host.get("guest_move_ack") == 1 and guest.get("guest_entry") == 1)


def run_peers(exe, evidence, secrets, fingerprint, gateway, world, rendered, walk_return, realm, rescue=False,
              early_gateway=False, interrupt_rescue=False, host_rescue_expected=False):
    host, guest = secrets / "host", secrets / "guest"
    port = ephemeral_port()
    offered, ready = host / "offered", host / "ready"
    copied = guest / "offered"
    host_log, guest_log = evidence / "host.log", evidence / "guest.log"
    children = []
    try:
        host_env, guest_env = (dict(peer_env(role / "run"), AGIP_WP06_BIND="127.0.0.1") for role in (host, guest))
        for environment in (host_env, guest_env):
            environment["AGIP_WP25_EARLY_GATEWAY"] = "1" if early_gateway else "0"
        if gateway or early_gateway:
            for environment in (host_env, guest_env):
                environment.pop("AGIP_WP25_GATEWAY_CAPTURE", None)
            if rendered:
                captures = evidence / "guest-scope"
                captures.mkdir()
                guest_env["AGIP_WP25_GATEWAY_CAPTURE"] = str(captures)
        if world or rescue:
            for role, environment in (("host", host_env), ("guest", guest_env)):
                captures = evidence / f"{role}-scope"
                captures.mkdir()
                if rescue:
                    environment["AGIP_WP18_INTERRUPT_RESCUE"] = "1" if interrupt_rescue else "0"
                    environment["AGIP_WP18_RESCUE_REALM"] = realm
                environment["AGIP_WP18_CAPTURE"] = str(captures)
                if walk_return:
                    environment["AGIP_WP18_RETURN_REALM"] = realm
        server = launch([exe], host_log, host_env, "host", port, host / "host.crt", host / "host.key",
                        host / "guest.pub", offered, ready, "paired", rendered=rendered)
        children.append(server)
        wait_for_host(server, ready)
        shutil.copyfile(offered, copied)
        visitor = launch([exe], guest_log, guest_env, "guest", port, guest, fingerprint,
                         guest / "guest.key", copied, "-", "paired", rendered=rendered)
        children.append(visitor)
        exits = [child.wait(timeout=32 if walk_return or rescue else 10) for child in children]
    finally:
        for child in children:
            stop(child)
    host_facts, guest_facts = map(passage_facts, (host_log, guest_log))
    host_session, guest_session = map(receipt, (host_log, guest_log))
    if rescue:
        expected_host = {}
        expected_guest = {}
    elif gateway or early_gateway:
        expected_host = {"arena_movement_ack": 2, "body_wait_preserved": True, "gated_before_rebaseline": True,
                         "generation": 1, "settled": 17, "stale_refused": True}
        expected_guest = {"arena_epoch": 3, "arena_movement_ack": 2, "arrival_tick": 8 if early_gateway else 90000,
                          "party": {"guest": "living", "host": "down"}, "visible": ["guest", "host"]}
        if early_gateway:
            gate = host_facts.get("visible_gate")
            if not isinstance(gate, list) or len(gate) != 2 or not all(type(n) in (int, float) for n in gate):
                raise ValueError("Missing host-visible Observatory gateway position")
            expected_host.update(early_marker=8, premature_refused=True, turns=4, visible_gate=gate)
            expected_guest["clicked_visible_gate"] = gate
    else:
        expected_host = {"crossed_tick": 1, "source_moved_one_unit": True, "stale_refused": True,
                         "guest_realm": realm, "host_realm": "overworld", "movement_ack": 2}
        expected_guest = {"arrival_realm": realm, "visible": ["guest"],
                          "party": {"guest": "living", "host": "living"},
                          "arrival_cell_seen": True, "movement_ack": 2}
        if world:
            expected_guest["visible"].append("spawn/7:arrival/1")
    passed = (exits == [0, 0] and host_session["passed"] and guest_session["passed"]
              and host_session["admitted"] == 1 and host_session["departures"] == 1
              and host_session["lost"] == host_session["rejected"] == 0
              and all(item["host_drain_site"] for item in host_session["diagnostics"])
              and not guest_session["diagnostics"] and host_facts == expected_host and guest_facts == expected_guest)
    result = {"passed": passed, "exits": exits, "host": host_facts, "guest": guest_facts,
              "native_sessions": [host_session, guest_session]}
    if (gateway or early_gateway) and rendered:
        result["passed"] = result["passed"] and all((evidence / "guest-scope" / name).is_file()
                                                    for name in ("approach.png", "arena.png"))
    if world:
        host_world, guest_world = (passage_facts(path, "WP18_SPLIT ") for path in (host_log, guest_log))
        battle = "garden" if realm == "inverted_archive" else "archive"
        trace = evidence / "host-scope" / "world.json"
        result["world"] = {"host": host_world, "guest": guest_world}
        result["passed"] = (passed and host_world["arrived_with_resident"] and host_world["spawned_at_arrival"]
                            and host_world["host_filtered"] and host_world[f"{battle}_unviewed"]
                            and host_world["draws"] == 1 and guest_world["resident_hp"] == 20
                            and guest_world["resident_hidden_before_entry"] and guest_world[f"{battle}_hidden"]
                            and host_world["resident_x"] == guest_world["resident_x"]
                            and host_world["faction_kills"] == [[f"{battle}/legion", 1, f"{battle}/wildborn"]]
                            and hashlib.sha256(trace.read_bytes()).hexdigest() == host_world["digest"]
                            and (not rendered or all((evidence / f"{role}-scope" / "view.png").is_file()
                                                     for role in ("host", "guest"))))
    if walk_return:
        host_return, guest_return = (passage_facts(path, "WP18_EXIT ") for path in (host_log, guest_log))
        result["return"] = {"host": host_return, "guest": guest_return}
        result["passed"] = result["passed"] and valid_walk_return(evidence, host_return, guest_return, realm, rendered)
    if rescue:
        host_rescue, guest_rescue = (passage_facts(path, "WP18_RESCUE ") for path in (host_log, guest_log))
        result["rescue"] = {"host": host_rescue, "guest": guest_rescue}
        result["passed"] = (
            passed and host_rescue.get("split") and guest_rescue.get("hidden_while_split")
            and host_rescue.get("far_refused") and host_rescue.get("same_pose")
            and host_rescue.get("lethal_source") == "rescue-guardian"
            and host_rescue.get("initial_gap", 0) > 32 and host_rescue.get("approach_gap") == 20
            and host_rescue.get("life") == 2 and host_rescue.get("hp") == guest_rescue.get("hp") == 6
            and valid_rescue_scope(host_rescue, guest_rescue, realm, host_rescue_expected)
            and host_rescue.get("channel_tick") == guest_rescue.get("channel_tick")
            and host_rescue.get("revived_tick") == guest_rescue.get("revived_tick")
            and host_rescue["ready_tick"] == host_rescue["death_tick"] + 300
            and guest_rescue["arrived_tick"] == host_rescue["ready_tick"] + 1
            and host_rescue["revived_tick"] == host_rescue["channel_tick"] + 119 + (12 if interrupt_rescue else 0)
            and (not rendered or all((evidence / "guest-scope" / image).is_file() for image in ("downed.png", "revived.png")))
        )
        if interrupt_rescue:
            interrupted = host_rescue.get("interrupted_tick")
            result["passed"] = (result["passed"] and interrupted == guest_rescue.get("interrupted_tick")
                                and interrupted == host_rescue["channel_tick"] + 30
                                and host_rescue.get("resumed_tick") == guest_rescue.get("resumed_tick") == interrupted + 12
                                and host_rescue.get("earned_progress") == host_rescue.get("paused_progress") == 120
                                and guest_rescue.get("retreat_gap") == 24)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path, nargs="?", help="Exported Windows Dev executable for a new run")
    parser.add_argument("evidence", type=Path)
    target = parser.add_mutually_exclusive_group()
    target.add_argument("--gateway", action="store_true")
    target.add_argument("--early-gateway", action="store_true", help="Two-peer entry through the aligned Silent Observatory")
    target.add_argument("--world", action="store_true")
    target.add_argument("--walk-return", action="store_true")
    target.add_argument("--rescue", action="store_true")
    target.add_argument("--replay-return", action="store_true", help="Check the saved walk-return logs and trace in evidence")
    rescue_mode = parser.add_mutually_exclusive_group()
    rescue_mode.add_argument("--interrupt-rescue", action="store_true", help="Pause after 30 channel steps, then resume")
    rescue_mode.add_argument("--host-rescue", action="store_true", help="Require the host to revive the guest")
    parser.add_argument("--rendered", action="store_true")
    parser.add_argument("--realm", choices=("silent_garden", "fractured_beyond", "hall_of_echoes", "inverted_archive"), default="silent_garden")
    options = parser.parse_args()
    if (options.interrupt_rescue or options.host_rescue) and not options.rescue:
        parser.error("rescue direction and interruption options require --rescue")
    if options.replay_return:
        if options.exe is not None:
            parser.error("--replay-return takes only the evidence directory")
        try:
            host, guest = (passage_facts(options.evidence / f"{role}.log", "WP18_EXIT ") for role in ("host", "guest"))
            passed = valid_walk_return(options.evidence, host, guest, options.realm, options.rendered)
        except (OSError, ValueError, RuntimeError):
            passed = False
        print(json.dumps({"scope": "walk_return_trace", "realm": options.realm, "passed": passed}))
        return 0 if passed else 1
    if options.exe is None:
        parser.error("a new run requires the executable and evidence directory")
    if options.rendered and not (options.world or options.walk_return or options.rescue or options.gateway or options.early_gateway):
        parser.error("--rendered requires a gateway, world, walk-return or rescue scenario")
    if options.realm != "silent_garden" and not (options.walk_return or options.rescue):
        parser.error("--realm requires --walk-return or --rescue")
    exe, evidence = options.exe.resolve(strict=True), options.evidence.resolve()
    with managed_job("WP25 native passage", ROOT, "native-peers", evidence) as secrets:
        evidence.mkdir(parents=True, exist_ok=True)
        for role in ("host", "guest"):
            keygen(exe, secrets / role, evidence, role)
        shutil.copyfile(secrets / "guest" / "guest.pub", secrets / "host" / "guest.pub")
        fingerprint = enroll(exe, secrets, evidence)
        result = run_peers(exe, evidence, secrets, fingerprint, options.gateway, options.world or options.walk_return,
                           options.rendered, options.walk_return, options.realm, rescue=options.rescue,
                           early_gateway=options.early_gateway, interrupt_rescue=options.interrupt_rescue,
                           host_rescue_expected=options.host_rescue)
        body = json.dumps(result, indent=2, sort_keys=True)
        (evidence / "receipt.json").write_text(body + "\n", encoding="utf-8")
        print(body)
        if not result["passed"]:
            raise SystemExit(1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
