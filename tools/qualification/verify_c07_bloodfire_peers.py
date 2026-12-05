"""Qualify Bloodfire and its Flame-only control in both native caster roles."""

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


BASE_ARMS = ("pair", "flame")
DURATION_ARMS = ("pair-one", "pair-two", "flame-two")
RESONANCE_ARMS = ("pair-four", "pair-five")
FIELD_ENDS = {"pair": 151, "flame": 151, "pair-one": 173, "pair-two": 196, "flame-two": 196,
              "pair-four": 218, "pair-five": 218}


def exercise(exe, output, arm, caster, rendered):
    output.mkdir()
    host_log, guest_log = output / "host.log", output / "guest.log"
    with tempfile.TemporaryDirectory(prefix="agip-bloodfire-peers-") as directory:
        scratch = Path(directory)
        host, guest = scratch / "host", scratch / "guest"
        keygen(exe, host, output, "host")
        keygen(exe, guest, output, "guest")
        shutil.copyfile(guest / "guest.pub", host / "guest.pub")
        fingerprint = enroll(exe, scratch, output)
        port = ephemeral_port()
        offered, ready = host / "offered", host / "ready"
        copied = guest / "offered"
        options = {
            "AGIP_WP06_BIND": "127.0.0.1",
            "AGIP_BLOODFIRE_ARM": arm,
            "AGIP_BLOODFIRE_CASTER": caster,
            "AGIP_BLOODFIRE_CAPTURE": str(output),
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
            exits = [child.wait(timeout=20) for child in children]
        finally:
            for child in children:
                stop(child)
    authority, recipient = [passage_facts(log, "C07_BLOODFIRE_PEER ") for log in (host_log, guest_log)]
    host_session, guest_session = map(receipt, (host_log, guest_log))
    captures = [output / f"bloodfire-{tick}.png" for tick in (91, 152)]
    paired = arm.startswith("pair")
    ends = FIELD_ENDS[arm]
    rank_five = arm == "pair-five"
    pulses = list(range(91, ends + 1, 30)) if paired else []
    ticks = [0, 1, 61, 90, 91, 121, 151, 152, 156]
    if arm in DURATION_ARMS + RESONANCE_ARMS:
        late_pulses = [181, 211] if ends == 218 else ([181] if ends == 196 else [])
        ticks = sorted(set(ticks + [ends - 1, ends, ends + 1] + late_pulses))
    samples = [[tick, 100 - 5 * sum(pulse <= tick for pulse in pulses),
                [[120, 128, 28, 61, ends]] if paired and 61 <= tick < ends else []]
               for tick in ticks]
    if rank_five:
        captures.append(output / f"bloodfire-{ends}.png")
        for sample in samples:
            ringing = sample[0] >= ends
            sample[1] = sample[1] * 1000000 - (4361111 if ringing else 0)
            sample.append([[146, 128, 8, ends, ends + 10]] if ringing else [])
    passed = (
        exits == [0, 0]
        and all(facts["passed"] and facts["arm"] == arm and facts["caster"] == caster
                for facts in (authority, recipient))
        and authority["role"] == "host" and recipient["role"] == "guest"
        and authority["strikes"] == [1, 61] and authority["kills"] == [61] and authority["pulses"] == pulses
        and authority.get("resonance", []) == ([ends] if rank_five else [])
        and recipient["acknowledged"] == ([1, 61, 62] if caster == "guest" else [1])
        and authority["samples"] == recipient["samples"] == samples
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] >= 2
        and (not rendered or all(path.is_file() for path in captures))
    )
    result = {"passed": passed, "host": authority, "guest": recipient,
              "native_sessions": [host_session, guest_session]}
    (output / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Bloodfire peer evidence diverged in {output}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--caster", choices=("host", "guest"))
    parser.add_argument("--arm", choices=BASE_ARMS + DURATION_ARMS + RESONANCE_ARMS)
    parser.add_argument("--lingering", action="store_true", help="Include the three P16 duration arms.")
    parser.add_argument("--resonance", action="store_true", help="Include the P16 rank-four and rank-five arms.")
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if bool(options.caster) != bool(options.arm) or (options.rendered and not options.arm):
        parser.error("a single run requires --caster and --arm")
    exe = options.exe.resolve(strict=True)
    output = options.output.resolve()
    if options.arm:
        exercise(exe, output, options.arm, options.caster, options.rendered)
        return
    output.mkdir(parents=True)
    matrix = {}
    arms = BASE_ARMS + DURATION_ARMS if options.lingering else BASE_ARMS
    if options.resonance:
        arms += RESONANCE_ARMS
    for caster in ("host", "guest"):
        for arm in arms:
            label = f"{caster}-{arm}"
            headless = exercise(exe, output / f"headless-{label}", arm, caster, False)
            rendered = exercise(exe, output / f"rendered-{label}", arm, caster, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed the receipt for {label}")
            matrix[label] = headless
    (output / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(f"Passed {2 * len(matrix)} native Bloodfire peer runs with matching renderer receipts")


if __name__ == "__main__":
    main()
