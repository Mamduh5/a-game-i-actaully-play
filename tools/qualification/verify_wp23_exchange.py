"""Reconcile durable grants across two authenticated native sessions and a host switch."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, launch, peer_env, wait_for_host
from verify_wp06_session import enroll, keygen, receipt, stop


def exchange_receipt(log, prefix="WP23_EXCHANGE "):
    lines = log.read_text(encoding="utf-8").splitlines()
    return next(json.loads(line[len(prefix):]) for line in lines if line.startswith(prefix))


def enroll_profile_pins(exe, evidence, alice, bob):
    fingerprints = {peer.name: hashlib.sha256((peer / "peer.pub").read_bytes()).hexdigest()
                    for peer in (alice, bob)}
    for local, peer in ((alice, bob), (bob, alice)):
        root = local / "profile-pins"
        root.mkdir()
        for label, expected in (("mismatch", 1), ("pinned", 0), ("repeat", 0)):
            fingerprint = "0" * 64 if expected else fingerprints[peer.name]
            log = evidence / f"profile-{local.name}-{label}.log"
            worker = launch([exe], log, peer_env(local / label), "pair-profile", root, local.name,
                            fingerprints[local.name], peer.name, fingerprint, peer / "peer.pub")
            try:
                assert worker.wait(timeout=10) == expected, log
                assert exchange_receipt(log, "WP23_PROFILE_ENROLL ") == {"paired": expected == 0}, log
            finally:
                stop(worker)
            assert len(list(root.iterdir())) == (0 if expected else 1), (local.name, label)
    return fingerprints


def run_session(exe, evidence, scratch, host_identity, guest_identity, reverse, dispatch,
                host_bound=False, guest_owned=False, profile_pins=None):
    host, guest = scratch / "host", scratch / "guest"
    host.mkdir(parents=True)
    guest.mkdir()
    shutil.copyfile(host_identity / "host.crt", host / "host.crt")
    guest_key = "-" if profile_pins else host / "paired-guest.pub"
    if not profile_pins:
        shutil.copyfile(guest_identity / "peer.pub", guest_key)
        if not reverse:
            shutil.copyfile(host_identity / "peer.pub", guest / "paired-issuer.pub")
    fingerprint = enroll(exe, scratch, evidence)
    host_env = dict(peer_env(host / "session"), AGIP_WP23_PROFILES=str(host_identity / "profiles"),
                    AGIP_WP23_REVERSED=str(int(reverse)), AGIP_WP06_BIND="127.0.0.1")
    guest_env = dict(peer_env(guest / "session"), AGIP_WP23_PROFILES=str(guest_identity / "profiles"),
                     AGIP_WP23_REVERSED=str(int(reverse)), AGIP_WP06_BIND="127.0.0.1")
    if profile_pins:
        for env, local, peer in ((host_env, host_identity, guest_identity), (guest_env, guest_identity, host_identity)):
            env["AGIP_WP23_PROFILE_PINS"] = str(local / "profile-pins")
            env["AGIP_WP23_PEER_ID"] = profile_pins[peer.name]
    elif not reverse:
        host_env["AGIP_WP23_ORIGINAL_PEER"] = str(host / "paired-guest.pub")
        guest_env["AGIP_WP23_ORIGINAL_PEER"] = str(guest / "paired-issuer.pub")
    if host_bound:
        host_env["AGIP_WP23_HOST_BOUND"] = "1"
    if guest_owned:
        guest_env["AGIP_WP23_GUEST_OWNED"] = "1"
    if dispatch and reverse:
        host_env["AGIP_WP23_DISPATCH"] = "1"
        guest_env["AGIP_WP23_DISPATCH"] = "1"
        if not profile_pins:
            host_key = guest / "paired-current-host.pub"
            shutil.copyfile(host_identity / "peer.pub", host_key)
            guest_env["AGIP_WP23_DISPATCH_PEER"] = str(host_key)
    ready, offered, invitation = host / "ready", host / "offered", guest / "invitation"
    host_log, guest_log = evidence / "host.log", evidence / "guest.log"
    port = ephemeral_port()
    children = []
    try:
        server = launch([exe], host_log, host_env, "host", port, host / "host.crt", host_identity / "peer.key",
                        guest_key, offered, ready, "paired")
        children.append(server)
        wait_for_host(server, ready)
        shutil.copyfile(offered, invitation)
        client = launch([exe], guest_log, guest_env, "guest", port, guest, fingerprint,
                        guest_identity / "peer.key", invitation, "-", "paired")
        children.append(client)
        exits = [client.wait(timeout=10), server.wait(timeout=10)]
        natives = [receipt(host_log), receipt(guest_log)]
        assert exits == [0, 0], (scratch.name, exits, natives)
        assert natives[0]["admitted"] == 1 and natives[0]["departures"] == 1
        assert all(side["passed"] and side["rejected"] == side["lost"] == 0 for side in natives)
        assert all(error["host_drain_site"] for error in natives[0]["diagnostics"])
        assert not natives[1]["diagnostics"]
        if host_bound:
            binding = exchange_receipt(host_log, "WP23_HOST_BINDING ")
            assert binding == {"departed_fenced": True, "scheduled_first": not reverse}, binding
        if guest_owned:
            admission = exchange_receipt(guest_log, "WP23_GUEST_ADMISSION ")
            assert admission == {"admitted": True, "orderly": True}, admission
            socket = exchange_receipt(guest_log, "WP23_GUEST_SOCKET ")
            assert socket == {"before_ack_fenced": True, "after_leave_fenced": True, "link_closed": True}, socket
        if profile_pins:
            admission = exchange_receipt(host_log, "WP23_PROFILE_ADMISSION ")
            assert admission == {"matched": True}, admission
        return {"host": exchange_receipt(host_log), "guest": exchange_receipt(guest_log)}
    finally:
        for child in children:
            stop(child)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--earned", action="store_true")
    parser.add_argument("--dispatch", action="store_true")
    parser.add_argument("--host-bound", action="store_true")
    parser.add_argument("--guest-owned", action="store_true")
    parser.add_argument("--profile-pins", action="store_true")
    parser.add_argument("--host-opening", action="store_true")
    options = parser.parse_args()
    if options.earned and options.host_bound:
        parser.error("--host-bound uses the direct award fixture")
    if options.host_opening and not options.earned:
        parser.error("--host-opening uses the earned award fixture")
    os.environ["AGIP_WP23_HOST_OPENING"] = "1" if options.host_opening else "0"
    exe, evidence = options.exe.resolve(strict=True), options.evidence.resolve()
    evidence.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="agip-wp23-exchange-") as root:
        scratch = Path(root)
        alice, bob = scratch / "alice", scratch / "bob"
        for identity in (alice, bob):
            keygen(exe, identity, evidence, identity.name)
        pins = enroll_profile_pins(exe, evidence, alice, bob) if options.profile_pins else None
        report = {}
        for label, host, guest, reverse in (("original", alice, bob, False), ("reversed", bob, alice, True)):
            session = evidence / label
            session.mkdir()
            report[label] = run_session(exe, session, scratch / label, host, guest, reverse,
                                        options.dispatch, options.host_bound, options.guest_owned, pins)
    expected = {
        "original": {
            "host": {"reversed": False, "profile": "alice", "balance": 0, "pending": 2,
                     "generation": 3, "received": [], "passed": True},
            "guest": {"reversed": False, "profile": "bob", "balance": 17, "pending": 0,
                      "generation": 2, "received": [0], "passed": True},
        },
        "reversed": {
            "host": {"reversed": True, "profile": "bob", "balance": 40, "pending": 0,
                     "generation": 3, "received": [5, 5, 1, 0], "passed": True},
            "guest": {"reversed": True, "profile": "alice", "balance": 0, "pending": 0,
                      "generation": 5, "received": [0, 1, 0], "passed": True},
        },
    }
    if options.earned:
        expected["original"]["host"].update(balance=40, generation=7 + int(options.host_opening))
        expected["reversed"]["guest"].update(balance=40, generation=9 + int(options.host_opening))
    if options.dispatch:
        expected["reversed"]["host"]["received"] = [0, 1, 1]
        expected["reversed"]["guest"]["received"] = [0, 0]
    assert report == expected, report
    if options.host_opening:
        opening = exchange_receipt(evidence / "original" / "host.log", "WP23_HOST_OPENING ")
        assert opening == {"tick": 0, "epoch": 2, "recipient_count": 2, "recipe_matches": True}, opening
        report["opening"] = opening
    if options.earned:
        sources = exchange_receipt(evidence / "original" / "host.log", "WP23_PEER_EARNINGS ")
        assert sources == {"kills": ["first", "second"], "guest_damage": False,
                           "host_balance": 40, "guest_pending_grants": 2}, sources
        report["sources"] = sources
    body = json.dumps(report, indent=2, sort_keys=True) + "\n"
    (evidence / "receipt.json").write_text(body, encoding="utf-8")
    print(body)


if __name__ == "__main__":
    main()
