"""Check Lightning reactions and scoped cues on separate native peers."""

import argparse
from collections import Counter
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
from verify_c10_lingering_peers import run_status_peers

LIGHTNING = "R02.lightning"
FIRE = "RP06.flashfire"
RIME = "RP07.conductive_rime"
ARMS = ("flashfire", "rime", "lightning", "rime-cover", "flashfire-team", "rime-team")
CASTERS = ("host", "guest")
SAMPLES = (0, 1, 2, 10, 11, 12, 16)
TARGETS = ("alpha", "beta", "third")


def expected(arm, caster):
    teammate = "host" if caster == "guest" else "guest"
    team = arm.endswith("-team")
    first = [100, 80, 100] if team else [70, 70, 100]
    second = first.copy()
    rime = arm in ("rime", "rime-cover")
    hidden_third = arm == "rime-cover" and caster == "guest"
    if team:
        hits = [(1, teammate, "W01", "beta"), (2, caster, "W01", "alpha"), (2, caster, LIGHTNING, "beta")]
        second = [80, 70, 100]
        arcs = [[LIGHTNING, 118, 128, 162, 128, 2, 12]]
    else:
        hits = [(1, caster, family, target) for family in ("W01", LIGHTNING) for target in TARGETS[:2]]
        arcs = [[LIGHTNING, 122, 106, 122, 150, 1, 11], [LIGHTNING, 122, 150, 122, 106, 1, 11]]
    bursts = []
    if arm == "flashfire":
        hits.append((1, caster, FIRE, "beta"))
        first[1] = second[1] = 62
        bursts = [[122, 150, 24, 1, 11]]
    elif arm == "rime":
        hits.extend([(1, caster, RIME, "third")] * 2)
        first[2] = second[2] = 88
        arcs += [[RIME, 122, y, 173, 128, 1, 11] for y in (106, 150)]

    observations = []
    for tick in SAMPLES:
        hp = [100, 100, 100] if tick == 0 else first if tick == 1 else second
        chilled = {"alpha", "beta"} if rime else {"beta"} if arm == "rime-team" else set()
        actors = [[target, hp[index], tick > 0 and target in chilled
                   or (arm == "rime-team" and target == "alpha" and tick >= 2)]
                  for index, target in enumerate(TARGETS) if target != "third" or not hidden_third]
        active = (2 <= tick < 12) if team else (1 <= tick < 11)
        observations.append([tick, actors, sorted(arcs) if active else [], bursts if active else []])
    status = [[1, True, False], [2, True, False]] if team else []
    return Counter(hits), [[1, first], [2, second]], status, observations


def normalized_samples(observations):
    return [[tick, actors, sorted(arcs), bursts] for tick, actors, arcs, bursts in observations]


def exercise(exe, evidence, arm, caster, rendered):
    exits, authority, recipient, sessions = run_status_peers(
        exe, evidence, rendered, "C07_LIGHTNING_PAIR_PEER ",
        AGIP_LIGHTNING_PAIR_ARM=arm, AGIP_LIGHTNING_PAIR_CASTER=caster, AGIP_LIGHTNING_PAIR_CAPTURE=str(evidence),
    )
    hits, hp, beta_status, observations = expected(arm, caster)
    host_session, guest_session = sessions
    passed = (
        exits == [0, 0] and authority["role"] == "host" and recipient["role"] == "guest"
        and all(facts["passed"] and facts["arm"] == arm and facts["caster"] == caster
                and normalized_samples(facts["observations"]) == observations for facts in (authority, recipient))
        and Counter(map(tuple, authority["hits"])) == hits and not recipient["hits"]
        and authority["settled_hp"] == hp and not recipient["settled_hp"]
        and authority["beta_status"] == beta_status and not recipient["beta_status"]
        and recipient["acks"] == ([1, 2] if caster == "guest" else [1])
        and host_session["passed"] and host_session["admitted"] == host_session["departures"] == 1
        and host_session["lost"] == host_session["rejected"] == 0
        and all(item["host_drain_site"] for item in host_session["diagnostics"])
        and guest_session["passed"] and not guest_session["diagnostics"] and guest_session["frames"] == 2
        and (not rendered or (evidence / "lightning-pair-2.png").is_file())
    )
    result = {"passed": passed, "host": authority, "guest": recipient, "native_sessions": sessions}
    (evidence / "receipt.json").write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if not passed:
        raise RuntimeError(f"Lightning pair peer evidence diverged in {evidence}")
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("evidence", type=Path)
    parser.add_argument("--caster", choices=CASTERS)
    parser.add_argument("--arm", choices=ARMS)
    parser.add_argument("--rendered", action="store_true")
    options = parser.parse_args()
    if bool(options.caster) != bool(options.arm) or (options.rendered and not options.arm):
        parser.error("a single run requires --caster and --arm")
    exe = options.exe.resolve(strict=True)
    evidence = options.evidence.resolve()
    if options.arm:
        exercise(exe, evidence, options.arm, options.caster, options.rendered)
        return
    evidence.mkdir(parents=True)
    matrix = {}
    for caster in CASTERS:
        for arm in ARMS:
            label = f"{caster}-{arm}"
            headless = exercise(exe, evidence / f"headless-{label}", arm, caster, False)
            rendered = exercise(exe, evidence / f"rendered-{label}", arm, caster, True)
            if headless != rendered:
                raise RuntimeError(f"Rendering changed the Lightning pair receipt for {label}")
            matrix[label] = headless
    (evidence / "matrix.json").write_text(json.dumps(matrix, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Passed 24 native Lightning-pair runs with matching renderer receipts")


if __name__ == "__main__":
    main()
