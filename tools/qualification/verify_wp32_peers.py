"""Run both roles through a rendered starter encounter over native loopback."""

import argparse
import json
from math import dist, hypot
from pathlib import Path
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, peer_env, wait_for_host
from verify_wp06_session import enroll, keygen, receipt, stop
from storage_support import ROOT, managed_job

PREFIX = "WP32_PEER "
FAMILIES = {"sword": "W01", "bow": "W02"}
MANUALS = {"sword": "H01.siphon_pulse", "bow": "H03.harmonic_burst"}
OBSERVABLE = {"player", "radius", "enemies", "warnings", "manual_ready", "goal", "passage"}
POSITION_TOLERANCE = 1e-9
PROJECTED_FIELDS = {"player", "actors", "warnings", "focus", "whip", "chakram", "hammer", "daggers", "spear", "cues"}
WEAPON_LAST_TICK = 300
CHAKRAM_SPEED = 10
CHAKRAM_RADIUS = 6


def rendered(exe, log, environment, *args):
    return subprocess.Popen(
        [exe, "--resolution", "960x540", "--log-file", log, "--", *map(str, args)],
        env=environment, creationflags=subprocess.CREATE_NO_WINDOW,
    )


def facts(log):
    for line in log.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith(PREFIX):
            return json.loads(line[len(PREFIX):])
    raise RuntimeError(f"Peer encounter receipt missing from {log}")


def rows(path):
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines()]


def same_point(source, received):
    return dist(source, received) <= POSITION_TOLERANCE


def same_projection(source, received):
    if source is None or source.keys() != received.keys():
        return False
    for field in source.keys() - PROJECTED_FIELDS:
        if source[field] != received[field]:
            return False
    # The wire prioritizes required geometry before optional reactions.
    # Compare cue membership and multiplicity across that order change.
    if sorted(source["cues"]) != sorted(received["cues"]):
        return False
    # The receipt compares decoded double positions with the source before JSON
    # encoding. The payload digest still has to match exactly.
    if not same_point(source["player"], received["player"]):
        return False
    if source["actors"].keys() != received["actors"].keys():
        return False
    for actor, (position, hp) in source["actors"].items():
        guest_position, guest_hp = received["actors"][actor]
        if hp != guest_hp or not same_point(position, guest_position):
            return False
    if len(source["warnings"]) != len(received["warnings"]):
        return False
    for warning, guest_warning in zip(source["warnings"], received["warnings"]):
        if (warning[:2] != guest_warning[:2] or warning[3] != guest_warning[3]
                or not same_point(warning[2], guest_warning[2])):
            return False
    for field in ("focus", "daggers", "spear"):
        authored, guest_cues = source.get(field, []), received.get(field, [])
        if len(authored) != len(guest_cues):
            return False
        for original, decoded in zip(authored, guest_cues):
            if (original[4:] != decoded[4:] or not same_point(original[2:4], decoded[2:4])
                    or not same_point(original[0], decoded[0]) or not same_point(original[1], decoded[1])):
                return False
    whip, guest_whip = source.get("whip", []), received.get("whip", [])
    if len(whip) != len(guest_whip):
        return False
    for (impact, start, end), (decoded_impact, decoded_start, decoded_end) in zip(whip, guest_whip):
        if impact != decoded_impact or not same_point(start, decoded_start) or not same_point(end, decoded_end):
            return False
    blades, guest_blades = source.get("chakram", []), received.get("chakram", [])
    if len(blades) != len(guest_blades):
        return False
    for original, decoded in zip(blades, guest_blades):
        if original[2:] != decoded[2:] or not same_point(original[0], decoded[0]) or not same_point(original[1], decoded[1]):
            return False
    hammers, guest_hammers = source.get("hammer", []), received.get("hammer", [])
    if len(hammers) != len(guest_hammers):
        return False
    for original, decoded in zip(hammers, guest_hammers):
        if original[0] != decoded[0] or original[2:] != decoded[2:] or not same_point(original[1], decoded[1]):
            return False
    return True


def measure(evidence, host_facts, guest_facts, focus_pair, whip_pair=False, chakram_pair=False, hammer_pair=False,
            daggers_pair=False, spear_pair=False):
    host = rows(evidence / "host" / "peer.jsonl")
    guest = rows(evidence / "guest" / "peer.jsonl")
    sent = {row["hash"]: row["sent"] for row in host if "sent" in row}
    accepted = [row for row in guest if "received" in row]
    matched = sum(same_projection(sent.get(row["hash"]), row["received"]) for row in accepted)
    ticks = {row["tick"]: row for row in host if "outcomes" in row}
    displacements = sum(event.get("pushed", False) for row in ticks.values() for event in row["outcomes"])
    damage = {seat: set() for seat in ("host", "guest")}
    for row in ticks.values():
        for event in row["outcomes"]:
            if event.get("damage") and event.get("owner") in damage:
                damage[event["owner"]].add(event["family"])
    avoided = set()
    for row in accepted:
        observation = row["received"]
        for impact, began, center, radius in observation["warnings"]:
            if impact - observation["tick"] < 10 or impact not in ticks:
                continue
            if dist(observation["player"], center) <= radius + 14 and dist(ticks[impact]["seat_poses"][1], center) > radius + 14:
                avoided.add((began, impact, tuple(center)))
    local = {seat: rows(evidence / seat / "input.jsonl") for seat in ("host", "guest")}
    inputs = {seat: sorted({row["action"] for row in data if "action" in row}) for seat, data in local.items()}
    visible_only = all(set(row["visible"]) == OBSERVABLE for data in local.values() for row in data if "visible" in row)
    images = ["warning.png", "end.png"]
    if focus_pair:
        images.append("focus.png")
    if whip_pair:
        images.append("whip.png")
    if chakram_pair:
        images.append("chakram.png")
    if hammer_pair:
        images.extend(("hammer.png", "hammer-front.png"))
    if daggers_pair:
        images.extend(("daggers.png", "daggers-other-hand.png"))
    if spear_pair:
        images.append("spear.png")
    captures = all((evidence / seat / image).is_file()
                   for seat in ("host", "guest") for image in images)
    presets = {"host": host_facts["preset"], "guest": guest_facts["preset"]}
    probe = next((weapon for enabled, weapon in ((focus_pair, "W09"), (whip_pair, "W08"),
                                                   (chakram_pair, "W07"), (hammer_pair, "W05"),
                                                   (daggers_pair, "W06"), (spear_pair, "W04")) if enabled), None)
    paired_weapon = probe or FAMILIES["bow"]
    weapons = FAMILIES | {"bow": paired_weapon}
    mechanic_coverage = all(weapons[presets[seat]] in damage[seat] and "move_axes" in inputs[seat] for seat in damage)
    if not probe:
        mechanic_coverage = mechanic_coverage and all(
            MANUALS[presets[seat]] in damage[seat] and "manual" in inputs[seat] for seat in damage)
    replays = [row["received"] for row in accepted]
    ended_together = bool(replays) and (
        replays[-1]["tick"] == guest_facts["closed_tick"] == host_facts["closed_tick"])
    if ended_together:
        ended_together = replays[-1]["tick"] == WEAPON_LAST_TICK if probe else replays[-1]["cleared"]
    if daggers_pair or spear_pair:
        poses = [row["seat_poses"] for row in ticks.values()]
        motion = bool(poses) and all(any(dist(pose[seat], poses[0][seat]) > 0.25 for pose in poses) for seat in (0, 1))
        scenario = motion and guest_facts["last_move_ack"] > 0
    else:
        scenario = guest_facts["last_move_ack"] >= 8 and bool(avoided) and displacements > 0
    passed = (matched == len(accepted) and captures and visible_only and ended_together and len(ticks) >= 240
              and len(accepted) >= 75 and mechanic_coverage and scenario)
    result = {"passed": passed, "projected_matches": matched, "visible_only": visible_only,
            "source_ticks": len(ticks), "captures": captures, "ended_together": ended_together,
            "families": {seat: sorted(families) for seat, families in damage.items()}, "inputs": inputs,
            "guest_avoided": len(avoided), "displacements": displacements}
    if focus_pair:
        beams = {}
        focus_samples = 0
        translated = set()
        heading_changes = 0
        displaced_origins = 0
        focus_is_guest = presets["guest"] == "bow"
        for observation in replays:
            for at, heading, _, _, _, expiry in observation["focus"]:
                focus_samples += 1
                origin, committed_heading = beams.setdefault(expiry, (at, heading))
                owner_position = observation["player"] if focus_is_guest else observation["actors"]["host"][0]
                if not same_point(at, owner_position):
                    displaced_origins += 1
                if not same_point(heading, committed_heading):
                    heading_changes += 1
                if dist(at, origin) > 0.25:
                    translated.add(expiry)
        result["focus_samples"] = focus_samples
        result["translated_beams"] = len(translated)
        result["heading_changes"] = heading_changes
        result["displaced_origins"] = displaced_origins
        result["passed"] = result["passed"] and bool(translated) and heading_changes == displaced_origins == 0
    if whip_pair:
        owner = "guest" if presets["guest"] == "bow" else "host"
        result.update(measure_whip(ticks, replays, owner))
        result["passed"] = (result["passed"] and result["retraction_samples"] > 0
                            and result["unbacked_or_outward_retractions"] == 0)
    if chakram_pair:
        result.update(measure_chakram(replays, presets["guest"] == "bow"))
        result["passed"] = result["passed"] and result["visible_turns"] > 0 and result["invalid_blade_samples"] == 0
    if hammer_pair:
        owner = "guest" if presets["guest"] == "bow" else "host"
        result.update(measure_hammer(ticks, replays, owner))
        result["passed"] = result["passed"] and result["hammer_passed"]
    if daggers_pair:
        owner = "guest" if presets["guest"] == "bow" else "host"
        result.update(measure_daggers(ticks, replays, owner))
        result["passed"] = result["passed"] and result["daggers_passed"]
    if spear_pair:
        owner = "guest" if presets["guest"] == "bow" else "host"
        result.update(measure_spear(ticks, replays, owner))
        result["passed"] = result["passed"] and result["spear_passed"]
    return result


def measure_whip(ticks, replays, owner):
    settled_ticks = {
        event["at"] for row in ticks.values() for event in row["outcomes"]
        if event.get("family") == "W08.retraction" and event.get("owner") == owner and event.get("pushed")
    }
    samples = 0
    invalid = 0
    for observation in replays:
        for impact, start, end in observation["whip"]:
            samples += 1
            if impact not in settled_ticks or not impact <= observation["tick"] < impact + 9:
                invalid += 1
                continue
            seat = ticks[impact]["seat_poses"][int(owner == "guest")]
            if not inward(start, end, seat):
                invalid += 1
    return {"retraction_samples": samples, "retraction_ticks": len(settled_ticks),
            "unbacked_or_outward_retractions": invalid}


def inward(start, end, seat):
    dx, dy = (seat[0] - start[0], seat[1] - start[1])
    mx, my = (end[0] - start[0], end[1] - start[1])
    return (dist(end, seat) < dist(start, seat)
            and abs(dx * my - dy * mx) <= 1e-6
            and dx * (dx - mx) + dy * (dy - my) >= -1e-6)


def measure_chakram(replays, owner_is_guest):
    previous = None
    traveling_out = False
    samples = invalid = turns = 0
    for observation in replays:
        tick = observation["tick"]
        blades = observation["chakram"]
        samples += len(blades)
        invalid += sum(radius != CHAKRAM_RADIUS or began != tick or ends != began + 1
                       or abs(dist(heading, (0, 0)) - 1) > POSITION_TOLERANCE
                       for _, heading, radius, began, ends in blades)
        owner = observation["player"] if owner_is_guest else observation["actors"].get("host", [None])[0]
        if len(blades) != 1 or owner is None:
            previous = None
            traveling_out = False
            continue
        at, heading, *_ = blades[0]
        radius_from_owner = dist(at, owner)
        if previous is not None:
            prior_tick, prior_position, prior_radius = previous
            elapsed = tick - prior_tick
            if (not 1 <= elapsed <= 3
                    or dist(prior_position, at) > CHAKRAM_SPEED * elapsed + POSITION_TOLERANCE):
                traveling_out = False
        radial_heading = sum((point - center) * direction for point, center, direction in zip(at, owner, heading))
        if radial_heading > 1:
            traveling_out = True
        elif radial_heading < -1 and traveling_out and previous is not None and radius_from_owner < prior_radius:
            turns += 1
            traveling_out = False
        previous = tick, at, radius_from_owner
    return {"blade_samples": samples, "visible_turns": turns, "invalid_blade_samples": invalid}


def measure_hammer(ticks, observations, owner):
    windup = 18
    front_step = 10
    front_ticks = 11
    impact_radius = 20
    starts = {tick + windup: tick for tick, row in ticks.items() for event in row["outcomes"]
              if event.get("weapon") == "W05" and event.get("seat") == owner}
    fronts = {impact + step: impact for impact in starts for step in range(1, front_ticks + 1)}
    centers = {}
    samples = {"windup": 0, "impact": 0, "front": 0}
    invalid = 0
    for view in observations:
        tick = view["tick"]
        seen = set()
        for kind, center, radius, at, ends in view["hammer"]:
            if kind == "W05":
                impact = at
                stage = "windup" if tick < impact else "impact"
                expected_end = impact + (1 if stage == "windup" else 9)
                valid = (impact in starts and starts[impact] <= tick < expected_end
                         and radius == impact_radius and ends == expected_end)
            else:
                impact = fronts.get(at)
                stage = "front"
                valid = (kind == "W05.shockwave" and impact is not None and at == tick and ends == tick + 1
                         and radius == front_step * (tick - impact))
            if not valid or kind in seen or not same_point(center, centers.setdefault(impact, center)):
                invalid += 1
                continue
            seen.add(kind)
            samples[stage] += 1

    hits = {}
    invalid_hits = 0
    legal_times = {"impact": {impact: impact for impact in starts}, "shockwave": fronts}
    for row in ticks.values():
        for event in row["outcomes"]:
            if event.get("family") != "W05" or not event.get("damage"):
                continue
            stage = event.get("stage")
            at = event["at"]
            impact = legal_times.get(stage, {}).get(at)
            key = (impact, event["target"], stage)
            if event["owner"] != owner or impact is None or key in hits:
                invalid_hits += 1
                continue
            hits[key] = event

    opening = min(starts, default=None)
    pinned_center = False
    if opening in centers:
        # The controlled anchor starts 48 units ahead and cannot be displaced.
        # Recompute the compact center from the wielder's pose at the launch.
        owner_index = 0 if owner == "host" else 1
        anchor = ((103, 86), (110, 169))[owner_index]
        origin = ticks[starts[opening]]["seat_poses"][owner_index]
        distance = dist(origin, anchor)
        lead = min(45, max(0, distance - impact_radius / 2))
        expected = origin
        if distance:
            expected = [base + (target - base) * lead / distance for base, target in zip(origin, anchor)]
        pinned_center = same_point(centers[opening], expected)
    compact = hits.get((opening, "hammer-anchor", "impact"))
    rim = hits.get((opening, "hammer-rim", "shockwave"))
    distinct_hits = bool(compact and rim and rim["at"] > compact["at"] and rim["pushed"]
                         and (opening, "hammer-rim", "impact") not in hits)
    return {"hammer_passed": bool(all(samples.values()) and invalid == invalid_hits == 0 and pinned_center and distinct_hits),
            "hammer_samples": samples, "invalid_hammer_samples": invalid, "invalid_hammer_hits": invalid_hits,
            "hammer_center_locked": pinned_center, "hammer_anchor_tick": compact["at"] if compact else None,
            "hammer_rim_tick": rim["at"] if rim else None, "hammer_wielder": owner}


def measure_daggers(ticks, observations, owner):
    activations = sorted(tick for tick, row in ticks.items() for event in row["outcomes"]
                         if event.get("weapon") == "W06" and event.get("seat") == owner)
    expected_offsets = {tick: -5.0 if index % 2 == 0 else 5.0 for index, tick in enumerate(activations)}
    valid_cadence = all(right - left >= 24 for left, right in zip(activations, activations[1:]))
    hits = {tick: [event["target"] for event in row["outcomes"] if event.get("damage")
                   and event.get("family") == "W06" and event.get("owner") == owner]
            for tick, row in ticks.items()}
    staged_hits = sum(len(targets) for tick, targets in hits.items()
                      if targets and (tick not in expected_offsets or len(targets) > 1))
    cues = {}
    invalid = 0
    owner_index = 1 if owner == "guest" else 0
    for view in observations:
        if len(view["daggers"]) > 1:
            invalid += 1
        for cue in view["daggers"]:
            start, heading, reach, radius, impact, ends = cue
            if (impact not in expected_offsets or not impact <= view["tick"] < ends or ends != impact + 9
                    or not 12.0 <= reach <= 50.0 or radius != 6.0
                    or abs(hypot(*heading) - 1.0) > POSITION_TOLERANCE):
                invalid += 1
                continue
            owner_x, owner_y = ticks[impact]["seat_poses"][owner_index]
            dx, dy = start[0] - owner_x, start[1] - owner_y
            side = heading[0] * dy - heading[1] * dx
            along = heading[0] * dx + heading[1] * dy
            if (abs(side - expected_offsets[impact]) > POSITION_TOLERANCE
                    or abs(along) > POSITION_TOLERANCE):
                invalid += 1
            previous = cues.setdefault(impact, cue)
            if previous[2:] != cue[2:] or not same_point(previous[0], start) or not same_point(previous[1], heading):
                invalid += 1
    opening = activations[:2]
    opening_miss = bool(opening) and opening[0] in cues and cues[opening[0]][2] < 50.0 and not hits[opening[0]]
    next_hand_hit = (len(opening) == 2 and opening[1] in cues and cues[opening[1]][2] == 50.0
                     and hits[opening[1]] == ["dagger-front"])
    both_in_path = (next_hand_hit and any(
        any(cue[4] == opening[1] for cue in view["daggers"])
        and all(witness in view["actors"] and capsule_reaches(cues[opening[1]], view["actors"][witness][0], 5.0)
                for witness in ("dagger-front", "dagger-rear")) for view in observations))
    return {"daggers_passed": (len(cues) >= 4 and valid_cadence and invalid == staged_hits == 0
                               and opening_miss and both_in_path),
            "dagger_wielder": owner, "dagger_commits": len(activations), "dagger_views": len(cues),
            "dagger_opening_ticks": opening, "dagger_opening_clipped_miss": opening_miss,
            "dagger_next_hand_hit": next_hand_hit, "dagger_both_in_path": both_in_path,
            "invalid_dagger_cues": invalid,
            "unbacked_or_multi_target_dagger_hits": staged_hits}


def capsule_reaches(cue, center, target_radius):
    start, heading, reach, radius, _, _ = cue
    x, y = center[0] - start[0], center[1] - start[1]
    along = min(reach - radius, max(radius, heading[0] * x + heading[1] * y))
    return hypot(x - heading[0] * along, y - heading[1] * along) <= radius + target_radius


def measure_spear(ticks, observations, owner):
    activations = sorted(tick for tick, row in ticks.items() for event in row["outcomes"]
                         if event.get("weapon") == "W04" and event.get("seat") == owner)
    valid_cadence = all(right - left >= 60 for left, right in zip(activations, activations[1:]))
    hits = {}
    invalid_hits = 0
    for tick, row in ticks.items():
        settled = [event for event in row["outcomes"] if event.get("family") == "W04" and event.get("damage")]
        targets = [event["target"] for event in settled]
        hits[tick] = targets
        if settled and (tick not in activations or len(targets) != len(set(targets))
                        or any(event["owner"] != owner or event["at"] != tick or event["pushed"] for event in settled)):
            invalid_hits += 1

    cues = {}
    invalid = 0
    owner_index = 1 if owner == "guest" else 0
    for view in observations:
        if len(view["spear"]) > 1:
            invalid += 1
        for cue in view["spear"]:
            start, heading, reach, radius, impact, ends = cue
            if (impact not in activations or not impact <= view["tick"] < ends or ends != impact + 9
                    or not 22.0 <= reach <= 125.0 or radius != 11.0
                    or abs(hypot(*heading) - 1.0) > POSITION_TOLERANCE
                    or not same_point(start, ticks[impact]["seat_poses"][owner_index])):
                invalid += 1
                continue
            previous = cues.setdefault(impact, cue)
            if (previous[4:] != cue[4:] or not same_point(previous[2:4], cue[2:4])
                    or not same_point(previous[0], start) or not same_point(previous[1], heading)):
                invalid += 1

    opening = activations[0] if activations else None
    clipped = opening in cues and spear_screened(cues[opening], ticks[opening].get("spear_lane", {}))
    moved = opening in cues and any(dist(cues[opening][0], cue[0]) > 0.25 for cue in cues.values())
    opening_hits = sorted(hits.get(opening, []))
    passed = (opening == 1 and opening_hits == ["spear-front", "spear-middle"] and clipped and moved
              and len(cues) >= 2 and valid_cadence and invalid == invalid_hits == 0)
    return {"spear_passed": passed, "spear_wielder": owner, "spear_commits": len(activations),
            "spear_views": len(cues), "spear_opening_hits": opening_hits, "spear_screened": clipped,
            "spear_opening_reach": cues[opening][2] if opening in cues else None,
            "spear_moved": moved, "invalid_spear_cues": invalid, "invalid_spear_hits": invalid_hits}


def spear_screened(cue, lane):
    if not {"screen", "spear-front", "spear-middle", "spear-rear"} <= lane.keys():
        return False
    start, heading, reach, radius, _, _ = cue
    screen_first, screen_last = lane["screen"]
    contact_x = start[0] + heading[0] * (reach - radius) + radius
    contact_y = start[1] + heading[1] * (reach - radius)
    unobstructed = [start, heading, 125.0, *cue[3:]]
    return (reach < 125.0 and heading[0] > 0.0 and abs(contact_x - screen_first[0]) <= POSITION_TOLERANCE
            and screen_first[1] <= contact_y <= screen_last[1]
            and capsule_reaches(cue, lane["spear-front"], 5.0) and capsule_reaches(cue, lane["spear-middle"], 5.0)
            and not capsule_reaches(cue, lane["spear-rear"], 5.0)
            and capsule_reaches(unobstructed, lane["spear-rear"], 5.0))


def verify(exe, evidence, scratch, preset, focus_pair, whip_pair=False, chakram_pair=False, hammer_pair=False,
           daggers_pair=False, spear_pair=False):
    for seat in ("host", "guest"):
        keygen(exe, scratch / seat, evidence, seat)
        (evidence / seat).mkdir()
    host, guest = scratch / "host", scratch / "guest"
    shutil.copyfile(guest / "guest.pub", host / "guest.pub")
    fingerprint = enroll(exe, scratch, evidence)
    port = ephemeral_port()
    ready, offered = host / "ready", host / "offered"
    copied = guest / "offered"
    policy = Path(__file__).resolve().parent.parent / "pilot" / "wp32_policy.py"
    host_log, guest_log = evidence / "host.log", evidence / "guest.log"
    host_env = dict(peer_env(host / "run"), AGIP_WP06_BIND="127.0.0.1", AGIP_WP32_PRESET=preset)
    guest_preset = "bow" if preset == "sword" else "sword"
    guest_env = dict(peer_env(guest / "run"), AGIP_WP06_BIND="127.0.0.1", AGIP_WP32_PRESET=guest_preset)

    def options(seat):
        return json.dumps({"python": sys.executable, "policy": str(policy), "output": str(evidence / seat),
                           "focus_pair": focus_pair, "whip_pair": whip_pair, "chakram_pair": chakram_pair,
                           "hammer_pair": hammer_pair, "daggers_pair": daggers_pair, "spear_pair": spear_pair})

    server = rendered(exe, host_log, host_env, "host", port, host / "host.crt", host / "host.key",
                      host / "guest.pub", offered, ready, "paired", options("host"))
    children = [server]
    try:
        wait_for_host(server, ready)
        shutil.copyfile(offered, copied)
        children.append(rendered(exe, guest_log, guest_env, "guest", port, guest, fingerprint, guest / "guest.key",
                                 copied, "-", "paired", options("guest")))
        exits = [child.wait(timeout=45) for child in children]
    finally:
        for child in children:
            stop(child)
    host_facts, guest_facts = map(facts, (host_log, guest_log))
    host_session, guest_session = map(receipt, (host_log, guest_log))
    result = measure(evidence, host_facts, guest_facts, focus_pair, whip_pair, chakram_pair, hammer_pair,
                     daggers_pair, spear_pair)
    passed = (exits == [0, 0] and result["passed"] and host_facts["passed"] and guest_facts["passed"]
              and host_facts["profile"] != guest_facts["profile"] and host_session["admitted"] == 1
              and host_session["departures"] == 1 and host_session["lost"] == host_session["rejected"] == 0
              and all(item["host_drain_site"] for item in host_session["diagnostics"])
              and not guest_session["diagnostics"])
    return {"passed": passed, "exits": exits, "host": host_facts, "guest": guest_facts, "measurements": result,
            "native_sessions": [host_session, guest_session]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--host", choices=FAMILIES, action="append")
    loadout = parser.add_mutually_exclusive_group()
    loadout.add_argument("--arcane-focus", action="store_true", help="Equip Arcane Focus on the ranged seat.")
    loadout.add_argument("--chain-whip", action="store_true", help="Equip Chain Whip in place of the Bow.")
    loadout.add_argument("--chakram", action="store_true", help="Equip Chakram in place of the Bow.")
    loadout.add_argument("--warhammer", action="store_true", help="Equip Warhammer in place of the Bow.")
    loadout.add_argument("--twin-daggers", action="store_true", help="Equip Twin Daggers in place of the Bow.")
    loadout.add_argument("--spear", action="store_true", help="Equip the Spear in place of the Bow.")
    options = parser.parse_args()
    evidence = options.evidence.resolve()
    receipts = {}
    presets = options.host or FAMILIES
    with managed_job("WP32 rendered native peers", ROOT, "native-peers", evidence,
                     extra=[(evidence, (len(presets) - 1) * 64 * 1024**2)]) as scratch:
        evidence.mkdir(parents=True, exist_ok=True)
        for preset in presets:
            output = evidence / f"host-{preset}"
            output.mkdir()
            private = scratch / preset
            private.mkdir()
            receipts[preset] = verify(options.exe.resolve(strict=True), output, private, preset,
                                      options.arcane_focus, options.chain_whip, options.chakram, options.warhammer,
                                      options.twin_daggers, options.spear)
        passed = all(arm["passed"] for arm in receipts.values())
        body = json.dumps({"passed": passed, "arms": receipts}, indent=2, sort_keys=True)
        (evidence / "receipt.json").write_text(body + "\n", encoding="utf-8")
        print(body)
        if not passed:
            raise SystemExit(1)
    return 0


if __name__ == "__main__":
    sys.exit(main())
