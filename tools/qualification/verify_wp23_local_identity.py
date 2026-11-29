"""Qualify cold profile identity setup in both native DTLS roles on loopback."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, launch, peer_env, wait_for_host
from verify_wp06_session import receipt, stop


def complete(exe, log, profile_root, *args, expected=0):
    child = launch([exe], log, peer_env(profile_root), *args)
    try:
        if child.wait(timeout=15) != expected:
            raise RuntimeError(f"Unexpected exit for {log.name}")
    finally:
        stop(child)


def paired_exchange(exe, scratch, evidence, host, guest, host_trust):
    stage = scratch / f"host-{host}"
    stage.mkdir()
    pin_root = stage / "pins"
    pin_root.mkdir()
    transfer = stage / "transferred.crt"
    shutil.copyfile(scratch / host / "host.crt", transfer)
    common = ("pair-local", transfer, pin_root, host_trust["name"])
    complete(exe, evidence / f"{host}-refused.log", stage / "refused", *common, "00" * 32, expected=1)
    complete(exe, evidence / f"{host}-paired.log", stage / "enrolled", *common, host_trust["certificate"])
    transfer.unlink()

    invitation = stage / "issued.invite"
    received = stage / "received.invite"
    ready = stage / "host.ready"
    host_log = evidence / f"{host}-host.log"
    guest_log = evidence / f"{guest}-guest.log"
    port = ephemeral_port("127.0.0.1")
    children = []
    try:
        server = launch([exe], host_log, peer_env(stage / "host"), "host", port, host, scratch / host,
                        scratch / guest / "signer.pub", invitation, ready)
        children.append(server)
        wait_for_host(server, ready)
        shutil.copyfile(invitation, received)
        client = launch([exe], guest_log, peer_env(stage / "guest"), "guest", port, guest, scratch / guest,
                        pin_root, host_trust["name"], host_trust["certificate"], received)
        children.append(client)
        exits = [client.wait(timeout=12), server.wait(timeout=12)]
        h, g = receipt(host_log), receipt(guest_log)
        passed = (exits == [0, 0] and h["passed"] and g["passed"]
                  and h["admitted"] == h["departures"] == 1 and h["lost"] == h["rejected"] == 0
                  and h["frames"] == g["frames"] == 2 and not g["diagnostics"]
                  and all(diagnostic["host_drain_site"] for diagnostic in h["diagnostics"]))
        return {"passed": passed, "exits": exits, "host": h, "guest": g}
    finally:
        for child in children:
            stop(child)


def verify(exe, scratch, evidence):
    public = {}
    for profile in ("alice", "bob"):
        directory = scratch / profile
        directory.mkdir()
        complete(exe, evidence / f"{profile}-provision.log", scratch / f"{profile}-setup",
                 "provision-local", profile, directory)
        trust = json.loads((directory / "public.json").read_text(encoding="ascii"))
        certificate = hashlib.sha256((directory / "host.crt").read_bytes()).hexdigest()
        signer = hashlib.sha256((directory / "signer.pub").read_bytes()).hexdigest()
        if trust != {"name": f"agip-{signer[:32]}.local", "certificate": certificate, "signer": signer}:
            raise RuntimeError("Generated public material does not match its identity record")
        public[profile] = trust
    if public["alice"]["signer"] == public["bob"]["signer"]:
        raise RuntimeError("Distinct profiles shared a signing identity")

    # Refuse to open Alice's sealed material for Bob before constructing a host.
    complete(exe, evidence / "wrong-profile.log", scratch / "wrong-profile", "host", ephemeral_port("127.0.0.1"),
             "bob", scratch / "alice", scratch / "bob" / "signer.pub", scratch / "unexpected-invite",
             scratch / "unexpected-ready", expected=1)
    if (scratch / "unexpected-ready").exists() or (scratch / "unexpected-invite").exists():
        raise RuntimeError("A mismatched local profile offered transport credentials")
    arms = {host: paired_exchange(exe, scratch, evidence, host, guest, public[host])
            for host, guest in (("alice", "bob"), ("bob", "alice"))}
    return {"passed": all(arm["passed"] for arm in arms.values()), "wrong_profile_refused": True, "arms": arms}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    options = parser.parse_args()
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    evidence.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="agip-wp23-local-identity-") as directory:
        result = verify(exe, Path(directory), evidence)
    body = json.dumps(result, indent=2, sort_keys=True) + "\n"
    (evidence / "receipt.json").write_bytes(body.encode())
    print(body, end="")
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
