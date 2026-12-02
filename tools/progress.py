"""Report package and milestone status directly from the implementation plan."""

import re
from collections import Counter
from pathlib import Path


PACKAGE_ID = r"(?:WP|C)\d{2}"
STATES = (
    "COMPLETE", "IN PROGRESS", "NOT STARTED", "READY",
    "IMPLEMENTED — VERIFICATION PENDING", "VERIFIED", "REVIEW REQUIRED",
    "CHANGES REQUESTED", "APPROVED FOR INTEGRATION", "INTEGRATED", "BLOCKED",
)


def package_ids(text):
    """Read a list of package IDs, expanding inclusive ranges."""
    for prefix, first, last in re.findall(r"\b(WP|C)(\d{2})(?:–\1(\d{2}))?\b", text):
        yield from (f"{prefix}{number:02}" for number in range(int(first), int(last or first) + 1))


def read_progress(plan):
    cards = re.findall(rf'^\| ({PACKAGE_ID}) [^|]*<a id="(?:wp|c)\d{{2}}"></a> \| ([^|]*)', plan, re.M)
    expected = set(package_ids("WP01–WP42, C01–C48"))
    if len(cards) != len(expected) or {package for package, _ in cards} != expected:
        raise ValueError("The plan must define each package card exactly once.")

    status = {}
    current = plan.split('<a id="plan-status"></a>', 1)[1].split('<a id="plan-review-queue"></a>', 1)[0]
    for line in current.splitlines():
        if line.startswith("| ["):
            row = re.match(rf"\| \[({PACKAGE_ID})\]\(#({PACKAGE_ID.lower()})\) \| \*\*([^*]+)\*\* \|", line)
            if not row:
                raise ValueError(f"Invalid package status row: {line}")
            package, anchor, state = row.groups()
            if package not in expected or anchor != package.lower() or package in status or state not in STATES:
                raise ValueError(f"Invalid or duplicate status for {package}: {state}")
            status[package] = state

    status = {package: status.get(package, "NOT STARTED") for package, _ in cards}
    for package, prerequisites in cards:
        for dependency in package_ids(prerequisites):
            if dependency not in expected or (status[package] == "COMPLETE" and status[dependency] != "COMPLETE"):
                raise ValueError(f"Invalid prerequisite state for {package}: {dependency}")

    milestones = {}
    assigned = []
    for line in plan.splitlines():
        milestone = re.match(r"\| (M[1-8]) · ", line)
        if milestone:
            identifier = milestone[1]
            _, prerequisites, _, _, verdict = (column.strip() for column in line.strip("|").split("|"))
            # The first sentence lists the packages. Later prose explains inherited work.
            members = list(package_ids(prerequisites.split(". ", 1)[0]))
            remaining = [package for package in members if status.get(package) != "COMPLETE"]
            if identifier in milestones or not re.fullmatch(r"\*\*(?:COMPLETE|OPEN)\*\*(?: \(.*\))?", verdict):
                raise ValueError(f"Invalid or duplicate milestone verdict for {identifier}.")
            complete = verdict.startswith("**COMPLETE**")
            if complete and remaining:
                raise ValueError(f"{identifier} is complete with unfinished packages: {', '.join(remaining)}")
            milestones[identifier] = (complete, remaining)
            assigned.extend(members)
    if len(milestones) != 8 or len(assigned) != len(expected) or set(assigned) != expected:
        raise ValueError("Each package must belong to exactly one of the eight milestones.")
    return status, milestones


def main():
    plan = Path(__file__).resolve().parents[1] / "docs" / "IMPLEMENTATION_PLAN.md"
    try:
        status, milestones = read_progress(plan.read_text(encoding="utf-8"))
    except (OSError, ValueError, IndexError) as error:
        raise SystemExit(f"Invalid progress data: {error}") from None
    counts = Counter(status.values())
    remaining_states = ", ".join(f"{counts[state]} {state}" for state in STATES[1:] if counts[state])
    print(f"Packages: {counts['COMPLETE']}/{len(status)} COMPLETE" + (f", {remaining_states}" if remaining_states else ""))
    exits = [identifier for identifier, (complete, _) in sorted(milestones.items()) if complete]
    print(f"Milestones: {len(exits)}/{len(milestones)} complete ({', '.join(exits) or 'none'})")
    for identifier, (complete, remaining) in sorted(milestones.items()):
        if not complete:
            print(f"Current milestone: {identifier}. Unfinished packages: {', '.join(remaining) or 'none'}.")
            print(f"See docs/IMPLEMENTATION_PLAN.md#{identifier.lower()} for the integration demonstration.")
            break


if __name__ == "__main__":
    main()
