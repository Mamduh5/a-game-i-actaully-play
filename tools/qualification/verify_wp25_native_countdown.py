"""Check both closed final-arena preparation deadlines over native peers."""

import argparse
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

OFFSETS = (599, 600, 601)
ENTRIES = {"normal": 90_000, "early": 8}


def run(exe, evidence, arm, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "WP25_COUNTDOWN ",
        AGIP_WP25_EARLY_GATEWAY="1" if arm == "early" else "0",
        AGIP_WP25_GATEWAY_CAPTURE=str(evidence) if rendered else "",
    )
    entry = ENTRIES[arm]
    party = {"guest": "living", "host": "down"}
    host_samples = [[step, max(0, 600 - step), step >= 600, entry + 299] for step in OFFSETS]
    guest_samples = [[step, [124, 128], [149, 128], party] for step in OFFSETS]
    before = authority["gateway"]
    arrival = recipient["gateway"]
    host_session, guest_session = sessions
    passed = (
        exits == [0, 0] and authority["role"] == "host" and recipient["role"] == "guest"
        and all(facts["passed"] and facts["entry"] == entry for facts in (authority, recipient))
        and authority["samples"] == host_samples and recipient["samples"] == guest_samples
        and before["body_wait_preserved"] and before["gated_before_rebaseline"] and before["stale_refused"]
        and before["settled"] == 17 and before["generation"] == 1
        and before["arena_movement_ack"] == arrival["arena_movement_ack"] == 2
        and arrival["arena_epoch"] == 3 and arrival["arrival_tick"] == entry and arrival["party"] == party
        and (arm == "normal" or (before["premature_refused"] and before["turns"] == 4
                                  and before["early_marker"] == entry
                                  and before["visible_gate"] == arrival["clicked_visible_gate"]))
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / name).is_file() for name in ("arena.png", "deadline.png")))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Native final-arena countdown failed for {arm} in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--arm", choices=ENTRIES)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if options.rendered and not options.arm:
        parser.error("--rendered selects the display mode for a single --arm")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if options.arm:
        run(exe, evidence, options.arm, options.rendered)
        return
    for arm in ENTRIES:
        headless = run(exe, evidence / f"{arm}-headless", arm, False)
        rendered = run(exe, evidence / f"{arm}-rendered", arm, True)
        if headless != rendered:
            raise RuntimeError(f"Rendering changed the {arm} countdown receipt")
    print("Passed four native final-arena countdown runs with matching renderer receipts")


if __name__ == "__main__":
    main()
