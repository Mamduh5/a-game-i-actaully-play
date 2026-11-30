"""Verify the three-process native rescue fixture with both authenticated join orders."""

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
from verify_wp06_link import ephemeral_port, launch, peer_env, wait_for_host
from verify_wp06_session import keygen, receipt, stop, wait_for_signal
from verify_wp25_native_passage import passage_facts, valid_capture

SEATS = {1: "ally", 2: "body"}
EXPECTED_HOST = [
    # Tick, progress, alive, life, HP, corpse or revival pose, helper x, interrupted.
    [1, 0, False, 1, 0, 128, 384, 148, False],
    [300, 0, False, 1, 0, 128, 384, 148, False],
    [301, 4, False, 1, 0, 128, 384, 148, False],
    [302, 10, False, 1, 0, 128, 384, 148, False],
    [321, 124, False, 1, 0, 128, 384, 148, False],
    [322, 128, False, 1, 0, 128, 384, 149, True],
    [326, 144, False, 1, 0, 128, 384, 152, True],
    [327, 150, False, 1, 0, 128, 384, 152, False],
    [381, 474, False, 1, 0, 128, 384, 152, False],
    [382, 0, True, 2, 6, 128, 384, 152, False],
]
EXPECTED_GUEST = [[0, "living", 128, 384, 148]] + [
    [tick, "living" if alive else "down", x, y, helper] for (
        tick, _, alive, _, _, x, y, helper, _
    ) in EXPECTED_HOST
]
EXPECTED_INPUTS = [[301, 1, "ally", 1], [322, 1, "ally", 1], [327, 1, "ally", 2]]


def provision(executable, private, output):
    host = private / "host"
    keygen(executable, host, output, "host")
    cert = host / "host.crt"
    fingerprint = hashlib.sha256(cert.read_bytes()).hexdigest()
    for role in SEATS.values():
        directory = private / role
        logs = output / role
        logs.mkdir()
        keygen(executable, directory, logs, "guest")
        pair = launch([executable], logs / "pair.log", peer_env(directory / "pair"),
                      "pair", cert, directory, fingerprint)
        try:
            if pair.wait(timeout=10) != 0:
                raise RuntimeError(f"The {role} profile could not pin the host certificate")
        finally:
            stop(pair)
    return fingerprint


def exchange(executable, private, output, order, rendered, fingerprint):
    host = private / "host"
    port = ephemeral_port()
    ready = host / "ready"
    invitation = host / "invite"
    children = {}
    logs = {role: output / f"{role}.log" for role in ("host", *SEATS.values())}
    try:
        server = launch([executable], logs["host"], peer_env(host / "runtime"),
                        "host", port, host / "host.crt", host / "host.key",
                        private / "ally" / "guest.pub", invitation, ready, "-", private / "body" / "guest.pub")
        children["host"] = server
        wait_for_host(server, ready)
        for seat in order:
            role = SEATS[seat]
            directory = private / role
            ticket = directory / "invite"
            shutil.copyfile(Path(f"{invitation}.{seat}"), ticket)
            environment = peer_env(directory / "runtime")
            environment["AGIP_TWO_HELPERS_CAPTURE"] = str(output / role) if rendered else ""
            children[role] = launch(
                [executable], logs[role], environment, "guest", port, directory, fingerprint,
                directory / "guest.key", ticket, "-", "-", seat, rendered=rendered,
            )
            wait_for_signal(server, Path(f"{ready}.{seat}"), 8)
        exits = {role: child.wait(timeout=35) for role, child in children.items()}
    finally:
        for child in children.values():
            stop(child)

    samples = {role: passage_facts(path, "WP18_TWO_RESCUERS ") for role, path in logs.items()}
    sessions = {role: receipt(path) for role, path in logs.items()}
    admissions = [
        int(line.split()[-1]) for line in logs["host"].read_text(encoding="utf-8").splitlines()
        if line.startswith("WP18_HELPER_ADMISSION ")
    ]
    passed = (all(code == 0 for code in exits.values()) and admissions == list(order)
              and samples["host"]["host"] == EXPECTED_HOST and samples["host"]["inputs"] == EXPECTED_INPUTS
              and sessions["host"]["admitted"] == 2 and sessions["host"]["departures"] == 2
              and sessions["host"]["rejected"] == sessions["host"]["lost"] == 0
              and all(item["host_drain_site"] for item in sessions["host"]["diagnostics"]))
    for role, sample in samples.items():
        passed = passed and sample["passed"] is True and sample["role"] == role and sessions[role]["passed"] is True
        if role != "host":
            passed = passed and sample["guest"] == EXPECTED_GUEST and not sessions[role]["diagnostics"]
    if rendered:
        passed = passed and all(valid_capture(output / role / f"rescue-{tick}.png")
                                for role in SEATS.values() for tick in (1, 382))
    return {"passed": passed, "rendered": rendered, "admissions": admissions, "exits": exits,
            "sessions": sessions, "observations": samples}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--reverse", action="store_true")
    parser.add_argument("--rendered", action="store_true")
    args = parser.parse_args()
    output = args.evidence.resolve()
    output.mkdir(parents=True)
    with tempfile.TemporaryDirectory(prefix="agip-two-rescuers-") as private:
        private = Path(private)
        executable = args.executable.resolve()
        fingerprint = provision(executable, private, output)
        order = (2, 1) if args.reverse else (1, 2)
        result = exchange(executable, private, output, order, args.rendered, fingerprint)
    (output / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"WP18 three native seats ({order}): {'PASS' if result['passed'] else 'FAIL'}")
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
