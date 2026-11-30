"""Compare actual Burn and Chill clocks on both native caster seats."""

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


def expected_samples(rank, burns):
    freeze_ends = (121, 151, 181)[rank]
    ticks = (0, 1, 61, 121, 122, 131, 151, 152, 161, 181, 182, 191, 241, 251, 272)
    damage = [(1, 20), *zip(burns, (7, 8, 8, 8))]
    return [[tick, 200 - sum(amount for due, amount in damage if due <= tick),
             0 < tick <= freeze_ends, next((due for due in burns if due <= tick < due + 10), -1)]
            for tick in ticks]


def run(exe, evidence, caster, rank, rendered):
    evidence.mkdir(parents=True)
    host_log, guest_log = evidence / "host.log", evidence / "guest.log"
    with tempfile.TemporaryDirectory(prefix="agip-lingering-peers-") as directory:
        scratch = Path(directory)
        host, guest = scratch / "host", scratch / "guest"
        keygen(exe, host, evidence, "host")
        keygen(exe, guest, evidence, "guest")
        shutil.copyfile(guest / "guest.pub", host / "guest.pub")
        fingerprint = enroll(exe, scratch, evidence)
        port = ephemeral_port()
        offered, ready = host / "offered", host / "ready"
        copied = guest / "offered"
        options = {
            "AGIP_WP06_BIND": "127.0.0.1",
            "AGIP_LINGERING_CASTER": caster,
            "AGIP_LINGERING_RANK": str(rank),
            "AGIP_LINGERING_CAPTURE": str(evidence),
        }
        children = []
        try:
            server = launch([exe], host_log, dict(peer_env(host / "run"), **options),
                            "host", port, host / "host.crt", host / "host.key", host / "guest.pub",
                            offered, ready, "paired", rendered=rendered)
            children.append(server)
            wait_for_host(server, ready)
            shutil.copyfile(offered, copied)
            children.append(launch([exe], guest_log, dict(peer_env(guest / "run"), **options),
                                   "guest", port, guest, fingerprint, guest / "guest.key", copied,
                                   "-", "paired", rendered=rendered))
            exits = [child.wait(timeout=22) for child in children]
        finally:
            for child in children:
                stop(child)
    authority, recipient = [passage_facts(path, "C10_LINGERING_PEER ") for path in (host_log, guest_log)]
    sessions = [receipt(path) for path in (host_log, guest_log)]
    host_session, guest_session = sessions
    burns = [61, 121, 181, 241] if rank == 2 else [61, 121, 181]
    samples = expected_samples(rank, burns)
    passed = (
        exits == [0, 0]
        and all(facts["passed"] and facts["rank"] == rank and facts["caster"] == caster
                for facts in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and authority["strikes"] == [1] and authority["burns"] == burns
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"] == samples
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(event["host_drain_site"] for event in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / f"lingering-{tick}.png").is_file() for tick in (161, 241)))
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Lingering Essence peer test failed in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=("host", "guest"))
    parser.add_argument("--rank", type=int, choices=(0, 1, 2))
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    single = options.rank is not None
    if bool(options.caster) != single or (options.rendered and not single):
        parser.error("a single run requires --caster and --rank")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if single:
        run(exe, evidence, options.caster, options.rank, options.rendered)
        return
    evidence.mkdir(parents=True)
    matrix = {}
    for caster in ("host", "guest"):
        for rank in (0, 1, 2):
            label = f"{caster}-rank-{rank}"
            headless = run(exe, evidence / f"headless-{label}", caster, rank, False)
            rendered = run(exe, evidence / f"rendered-{label}", caster, rank, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed scoped Burn or Chill for {label}")
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Passed 12 native Lingering Essence peer runs with matching renderer receipts")


if __name__ == "__main__":
    main()
