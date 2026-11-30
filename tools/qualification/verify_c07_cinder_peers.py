"""Qualify Cinder Transfer on two authenticated native starter seats."""

import argparse
import json
from pathlib import Path
import shutil
import sys
import tempfile
import time

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, launch, peer_env, wait_for_host
from verify_wp06_session import enroll, keygen, receipt, stop
from verify_wp25_native_passage import passage_facts


def run(exe, output, arm, caster, rendered, guest_delay=0.0):
    output.mkdir(parents=True, exist_ok=False)
    logs = {role: output / f"{role}.log" for role in ("host", "guest")}
    with tempfile.TemporaryDirectory(prefix="agip-cinder-peers-") as directory:
        secrets = Path(directory)
        host, guest = secrets / "host", secrets / "guest"
        for role in logs:
            keygen(exe, secrets / role, output, role)
        shutil.copyfile(guest / "guest.pub", host / "guest.pub")
        fingerprint = enroll(exe, secrets, output)
        port = ephemeral_port()
        offered, ready = host / "offered", host / "ready"
        copied = guest / "offered"
        options = {"AGIP_WP06_BIND": "127.0.0.1", "AGIP_C07_ARM": arm, "AGIP_C07_CASTER": caster,
                   "AGIP_C07_CAPTURE": str(output)}
        children = []
        try:
            server = launch([exe], logs["host"], dict(peer_env(host / "run"), **options),
                            "host", port, host / "host.crt", host / "host.key", host / "guest.pub",
                            offered, ready, "paired", rendered=rendered)
            children.append(server)
            wait_for_host(server, ready)
            shutil.copyfile(offered, copied)
            if guest_delay:
                time.sleep(guest_delay)
            children.append(launch([exe], logs["guest"], dict(peer_env(guest / "run"), **options),
                                   "guest", port, guest, fingerprint, guest / "guest.key", copied,
                                   "-", "paired", rendered=rendered))
            exits = [child.wait(timeout=20) for child in children]
        finally:
            for child in children:
                stop(child)
    authority, recipient = [passage_facts(path, "C07_CINDER_PEER ") for path in logs.values()]
    host_session, guest_session = map(receipt, logs.values())
    ticks = [0, 1, 61, 120, 121, 242]
    expected = [[tick, 9650 if arm == "clear" and tick >= 121 else 10000, arm == "clear" and tick == 121]
                for tick in ticks]
    passed = (
        exits == [0, 0]
        and all(facts["passed"] and facts["arm"] == arm and facts["caster"] == caster
                for facts in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and authority["strikes"] == [1, 61, 121]
        and authority["donor_burns"] == ([] if arm == "force" else [61, 121, 181, 241])
        and authority["receiver_burns"] == ([121] if arm == "clear" else [])
        and authority["samples"] == recipient["samples"] == expected
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] >= 2
        and (not rendered or (output / "cinder-121.png").is_file())
    )
    return {"passed": passed, "host": authority, "guest": recipient,
            "native_sessions": [host_session, guest_session]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--arm", choices=("clear", "tangent", "force"), required=True)
    parser.add_argument("--caster", choices=("host", "guest"), required=True)
    parser.add_argument("--rendered", action="store_true")
    parser.add_argument("--guest-delay", type=float, default=0.0, help="Seconds after host readiness before guest launch")
    options = parser.parse_args()
    if not 0.0 <= options.guest_delay <= 3.0:
        parser.error("--guest-delay requires a value between 0 and 3 seconds")
    output = options.output.resolve()
    result = run(options.exe.resolve(strict=True), output, options.arm, options.caster, options.rendered,
                 options.guest_delay)
    body = json.dumps(result, indent=2, sort_keys=True)
    (output / "receipt.json").write_text(body + "\n", encoding="utf-8")
    print(body)
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
