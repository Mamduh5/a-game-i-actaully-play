"""Compare Lingering Essence status clocks on both native caster seats."""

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

BURN_CHILL_TICKS = (0, 1, 61, 121, 122, 131, 151, 152, 161, 181, 182, 191, 241, 251, 272)
BLEED_TICKS = (0, 1, 61, 121, 180, 181, 182, 225, 226, 227, 241, 270, 271, 272)
BLEED_RESONANCE_TICKS = (0, 1, 61, 121, 181, 241, 301, 315, 316, 318)


def expected_samples(rank, pulses, status="burn-chill"):
    if status == "bleed" and rank >= 4:
        return [[tick, 200_000_000 - (20_000_000 if tick >= 1 else 0)
                 - 3_000_000 * sum(due <= tick for due in pulses)
                 - (5_250_000 if rank == 5 and tick >= 316 else 0),
                 False, 316 if rank == 5 and tick >= 316 else -1]
                for tick in BLEED_RESONANCE_TICKS]
    if status == "bleed":
        return [[tick, 200 - (20 if tick >= 1 else 0) - 3 * sum(due <= tick for due in pulses), False, -1]
                for tick in BLEED_TICKS]
    freeze_ends = (121, 151, 181)[rank]
    damage = [(1, 20), *zip(pulses, (7, 8, 8, 8))]
    return [[tick, 200 - sum(amount for due, amount in damage if due <= tick),
             0 < tick <= freeze_ends, next((due for due in pulses if due <= tick < due + 10), -1)]
            for tick in BURN_CHILL_TICKS]


def run_status_peers(exe, evidence, rendered, marker, *, completion_timeout=22, **configuration):
    evidence.mkdir(parents=True)
    host_log, guest_log = evidence / "host.log", evidence / "guest.log"
    with tempfile.TemporaryDirectory(prefix="agip-status-peers-") as directory:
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
            **configuration,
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
            exits = [child.wait(timeout=completion_timeout) for child in children]
        finally:
            for child in children:
                stop(child)
    authority, recipient = [passage_facts(path, marker) for path in (host_log, guest_log)]
    sessions = [receipt(path) for path in (host_log, guest_log)]
    return exits, authority, recipient, sessions


def run(exe, evidence, caster, rank, rendered, status="burn-chill"):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C10_LINGERING_PEER ",
        AGIP_LINGERING_CASTER=caster, AGIP_LINGERING_RANK=str(rank),
        AGIP_LINGERING_CAPTURE=str(evidence), AGIP_LINGERING_STATUS=status,
    )
    host_session, guest_session = sessions
    bleed = status == "bleed"
    ranked_bleed = bleed and rank >= 4
    pulses = [61, 121, 181]
    if rank == 2 or ranked_bleed:
        pulses.append(241)
    if ranked_bleed:
        pulses.append(301)
    pulse_field = "bleeds" if bleed else "burns"
    samples = expected_samples(rank, pulses, status)
    captures = (181, 241) if bleed else (161, 241)
    if ranked_bleed:
        captures = (301, 316)
    expiry = 316 if ranked_bleed else (181, 226, 271)[rank]
    sample_ticks = BLEED_RESONANCE_TICKS if ranked_bleed else BLEED_TICKS
    bleed_stacks = [[tick, int(1 <= tick < expiry)] for tick in sample_ticks]
    passed = (
        exits == [0, 0]
        and all(facts["passed"] and facts["rank"] == rank and facts["caster"] == caster
                for facts in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and authority["strikes"] == [1] and authority[pulse_field] == pulses
        and (not bleed or (authority["bleed_stacks"] == bleed_stacks and recipient["bleed_stacks"] == []))
        and (not ranked_bleed or (authority["resonances"] == ([316] if rank == 5 else [])
                                  and recipient["resonances"] == []))
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and authority["observations"] == recipient["observations"] == samples
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(event["host_drain_site"] for event in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or all((evidence / f"lingering-{tick}.png").is_file() for tick in captures))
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
    parser.add_argument("--rank", type=int, choices=(0, 1, 2, 4, 5))
    parser.add_argument("--status", choices=("burn-chill", "bleed"), default="burn-chill")
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if options.rank in (4, 5) and options.status != "bleed":
        parser.error("ranks four and five require --status bleed")
    single = options.rank is not None
    if bool(options.caster) != single or (options.rendered and not single):
        parser.error("a single run requires --caster and --rank")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if single:
        run(exe, evidence, options.caster, options.rank, options.rendered, options.status)
        return
    evidence.mkdir(parents=True)
    matrix = {}
    for caster in ("host", "guest"):
        for rank in (0, 1, 2):
            label = f"{caster}-rank-{rank}"
            headless = run(exe, evidence / f"headless-{label}", caster, rank, False, options.status)
            rendered = run(exe, evidence / f"rendered-{label}", caster, rank, True, options.status)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed scoped {options.status} for {label}")
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Passed 12 native Lingering Essence {options.status} peer runs with matching renderer receipts")


if __name__ == "__main__":
    main()
