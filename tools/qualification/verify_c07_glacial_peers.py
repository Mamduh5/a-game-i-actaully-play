"""Check Glacial Impact against the scoped views of two native peers."""

import argparse
import json
from pathlib import Path
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, launch, peer_env, wait_for_host
from verify_wp06_session import enroll, keygen, receipt, stop
from verify_wp25_native_passage import passage_facts

LAST_TICK = 125
SEATS = ("host", "guest")
POSITIONS = {"creature": (140, 160), "tangent": (140, 160), "solid": (131, 131), "force": (131, 131)}
REACTION_DAMAGE = {"creature": 300, "solid": 600}


def expected_samples(arm):
    second, third = POSITIONS[arm]
    chilled = arm != "force"
    receiver = []
    if arm in ("creature", "tangent"):
        receiver = [155, 144 if arm == "tangent" else 128, 10000, False]
    damage = REACTION_DAMAGE.get(arm, 0)
    cue = [[139 if arm == "creature" else 131, 128]] if damage else []
    return [
        [0, 100, 10000, False, [], receiver],
        [1, 120, 8000, chilled, [], receiver],
        [61, second, 6000 - damage, chilled, cue, receiver],
        [121, third, 4000 - damage, chilled, [], receiver],
        [LAST_TICK, third, 4000 - damage, chilled, [], receiver],
    ]


def run(exe, output, arm, caster, rendered):
    output.mkdir(parents=True, exist_ok=False)
    logs = [output / f"{seat}.log" for seat in SEATS]
    with tempfile.TemporaryDirectory(prefix="agip-glacial-peers-") as directory:
        keys = Path(directory)
        host, guest = (keys / seat for seat in SEATS)
        for seat in SEATS:
            keygen(exe, keys / seat, output, seat)
        shutil.copyfile(guest / "guest.pub", host / "guest.pub")
        fingerprint = enroll(exe, keys, output)
        port = ephemeral_port()
        offered, ready = host / "offered", host / "ready"
        invitation = guest / "offered"
        options = {
            "AGIP_WP06_BIND": "127.0.0.1",
            "AGIP_GLACIAL_ARM": arm,
            "AGIP_GLACIAL_CASTER": caster,
            "AGIP_GLACIAL_CAPTURE": str(output),
        }
        peers = []
        try:
            host_proc = launch([exe], logs[0], dict(peer_env(host / "run"), **options),
                               "host", port, host / "host.crt", host / "host.key", host / "guest.pub",
                               offered, ready, "paired", rendered=rendered)
            peers.append(host_proc)
            wait_for_host(host_proc, ready)
            shutil.copyfile(offered, invitation)
            peers.append(launch([exe], logs[1], dict(peer_env(guest / "run"), **options),
                                "guest", port, guest, fingerprint, guest / "guest.key",
                                invitation, "-", "paired", rendered=rendered))
            exits = [peer.wait(timeout=15) for peer in peers]
        finally:
            for peer in peers:
                stop(peer)

    authority, recipient = (passage_facts(log, "C07_GLACIAL_PEER ") for log in logs)
    host_session, guest_session = map(receipt, logs)
    passed = (
        exits == [0, 0]
        and all(row["passed"] and row["role"] == seat and row["arm"] == arm and row["caster"] == caster
                for seat, row in zip(SEATS, (authority, recipient)))
        and authority["strikes"] == [1, 61, 121]
        and authority["reactions"] == ([61] if arm in REACTION_DAMAGE else [])
        and authority["views"] == recipient["views"] == expected_samples(arm)
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(note["host_drain_site"] for note in host_session["diagnostics"])
        and guest_session["passed"] and guest_session["frames"] == 2 and not guest_session["diagnostics"]
        and (not rendered or (output / "glacial-61.png").is_file())
    )
    return {"passed": passed, "host": authority, "guest": recipient,
            "native_sessions": [host_session, guest_session]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--arm", choices=tuple(POSITIONS), required=True)
    parser.add_argument("--caster", choices=SEATS, required=True)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    path = options.output.resolve()
    result = run(options.exe.resolve(strict=True), path, options.arm, options.caster, options.rendered)
    body = json.dumps(result, indent=2, sort_keys=True)
    (path / "receipt.json").write_text(body + "\n", encoding="utf-8")
    print(body)
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
