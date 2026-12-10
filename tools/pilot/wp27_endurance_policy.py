"""Steer a real-time solo run from the current rendered terrain and HUD."""

from heapq import heappop, heappush
from math import dist
import json
import sys

SIZE = 256
# Preserve the original million-HP bound on the six-decimal observation grid.
MAX_HEALTH_COUNTS = 1_000_000_000_000
TARGET_SECONDS = 29 * 60 + 5
ROUTE_TO_GATE = 28 * 60
CARDINAL = ((0, -1), (-1, 0), (1, 0), (0, 1))
AXES = [(0, 0), *CARDINAL, (-1, -1), (1, -1), (-1, 1), (1, 1)]
FIELDS = {"seconds", "cell", "player", "foes", "warnings", "seams", "gate_cell", "gate", "health"}


def integers(item, length, limit=1_000_000):
    return (isinstance(item, list) and len(item) == length
            and all(type(value) is int and abs(value) <= limit for value in item))


def valid(view):
    return (isinstance(view, dict) and set(view) == FIELDS
            and type(view["seconds"]) is int and 0 <= view["seconds"] <= 7200
            and integers(view["cell"], 2) and integers(view["player"], 3) and view["player"][2] > 0
            and integers(view["health"], 2, MAX_HEALTH_COUNTS) and view["health"][0] >= 0 and view["health"][1] > 0
            and all(isinstance(view[name], list) and len(view[name]) <= bound
                    for name, bound in (("foes", 12), ("warnings", 12), ("seams", 4)))
            and all(integers(foe, 3) and foe[2] > 0 for foe in view["foes"])
            and all(integers(warning, 5) and warning[4] > 0 for warning in view["warnings"])
            and all(integers(seam, 3) and tuple(seam[:2]) in CARDINAL and seam[2] in (0, 1)
                    for seam in view["seams"])
            and all(view[name] == [] or integers(view[name], 2) for name in ("gate_cell", "gate")))


def plus(a, b):
    return a[0] + b[0], a[1] + b[1]


def center(cell):
    return cell[0] * SIZE + SIZE // 2, cell[1] * SIZE + SIZE // 2


def segment_distance(point, warning):
    ax, ay, bx, by, _ = warning
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    if not length:
        return dist(point, (ax, ay))
    fraction = max(0, min(1, ((point[0] - ax) * dx + (point[1] - ay) * dy) / length))
    return dist(point, (ax + dx * fraction, ay + dy * fraction))


def can_step(start, point, cell, doors):
    low = (cell[0] * SIZE, cell[1] * SIZE)
    high = plus(low, (SIZE, SIZE))
    for axis in (0, 1):
        if low[axis] + 13 <= point[axis] <= high[axis] - 13:
            continue
        sign = -1 if point[axis] < low[axis] + 13 else 1
        face = (sign, 0) if axis == 0 else (0, sign)
        if face not in doors or abs(point[1-axis] - center(cell)[1-axis]) > 24:
            # A pose that is already next to a wall can move back toward the room.
            if abs(point[axis] - center(cell)[axis]) >= abs(start[axis] - center(cell)[axis]):
                return False
    return True


class Pilot:
    def __init__(self):
        self.doors = {}
        self.visits = {}
        self.risk_until = {}
        self.last_health = None
        self.cell = None
        self.leg = None
        self.pause_until = 0
        self.frames = 0
        self.previous = None
        self.last_axes = (0, 0)
        self.stuck = 0
        self.detour = ((0, 0), 0)

    def risk(self, cell, seconds):
        return self.risk_until.get(cell, 0) > seconds

    def route(self, start, target, seconds):
        pending = [(0, start, (0, 0))]
        visited = set()
        frontier = []
        while pending:
            cost, cell, first = heappop(pending)
            if cell in visited:
                continue
            if cell == target:
                return first
            visited.add(cell)
            if cell not in self.visits:
                remaining = abs(cell[0] - target[0]) + abs(cell[1] - target[1])
                frontier.append((cost + remaining, remaining, first))
            for direction in sorted(self.doors.get(cell, ())):
                neighbor = plus(cell, direction)
                if neighbor not in visited:
                    step = 4 if self.risk(neighbor, seconds) else 1
                    heappush(pending, (cost + step, neighbor, first if cost else direction))
        return min(frontier)[2] if frontier else None

    def destination(self, cell, player, seconds, gate_cell, gate, cautious):
        middle = center(cell)
        if seconds >= ROUTE_TO_GATE and gate and (cell == tuple(gate_cell) or dist(player, gate) < 118):
            return tuple(gate)
        if self.leg is None:
            if dist(player, middle) > 25 or seconds < self.pause_until:
                return middle
            if seconds >= ROUTE_TO_GATE and gate_cell:
                if cell == tuple(gate_cell):
                    return middle
                self.leg = self.route(cell, tuple(gate_cell), seconds)
            if self.leg is None and self.doors[cell]:
                def preference(step):
                    neighbor = plus(cell, step)
                    return (self.risk(neighbor, seconds), cautious and neighbor not in self.visits,
                            self.visits.get(neighbor, -1), step)
                self.leg = min(self.doors[cell], key=preference)
        if self.leg is None:
            return middle
        direction = self.leg
        return plus(middle, (166 * direction[0], 166 * direction[1]))

    def decide(self, view):
        if not valid(view):
            raise ValueError("Unexpected visible frame")
        self.frames += 1
        seconds = view["seconds"]
        cell = tuple(view["cell"])
        doors = self.doors.setdefault(cell, set())
        for x, y, opened in view["seams"]:
            doors.add((x, y)) if opened else doors.discard((x, y))
        if cell != self.cell:
            self.visits[cell] = seconds
            self.cell, self.leg, self.pause_until = cell, None, seconds + 7
            self.stuck, self.detour = 0, ((0, 0), 0)
        if self.leg is not None and self.leg not in doors:
            self.leg = None
        player = tuple(view["player"][:2])
        radius = view["player"][2]
        health, maximum = view["health"]
        cautious = health * 4 < maximum * 3
        if self.last_health is not None and health < self.last_health:
            self.risk_until[cell] = seconds + 240
        self.last_health = health
        for foe in view["foes"]:
            actor_cell = (foe[0] // SIZE, foe[1] // SIZE)
            self.risk_until[actor_cell] = seconds + 150
        if self.previous is not None and dist(player, self.previous) < 1.8 and self.last_axes != (0, 0):
            self.stuck += 1
        else:
            self.stuck = 0
        if self.stuck >= 3:
            self.detour = self.last_axes, self.frames + 8
            self.stuck = 0
        self.previous = player
        gate = view["gate"]
        if seconds >= TARGET_SECONDS and gate and dist(player, gate) <= 22:
            self.last_axes = (0, 0)
            return self.command(click=[], interact=True)
        goal = self.destination(cell, player, seconds, view["gate_cell"], gate, cautious)
        closest = min(view["foes"], key=lambda foe: dist(player, foe[:2]), default=None)
        click = []
        if closest and dist(player, closest[:2]) <= 108 and self.frames % 5 == 0:
            click = closest[:2]
        radius_of_danger = 165 if cautious else 122
        movement_pressure = 1.1 if seconds >= ROUTE_TO_GATE and view["gate_cell"] else 3

        def cost(axes):
            x, y = axes
            scale = 8 if x and y else 11
            point = plus(player, (x * scale, y * scale))
            if not can_step(player, point, cell, doors):
                return float("inf")
            warning_cost = sum(max(0, warning[4] + radius + 12 - segment_distance(point, warning))
                               for warning in view["warnings"])
            separation_cost = sum(max(0, radius_of_danger - dist(point, foe[:2]))
                                  for foe in view["foes"])
            avoided, until = self.detour
            delay = 36 if axes == avoided and self.frames < until else 0
            return dist(point, goal) + 30 * warning_cost + movement_pressure * separation_cost + delay

        self.last_axes = min(sorted(AXES), key=cost)
        return self.command(click=click, interact=False)

    def command(self, click, interact):
        x, y = self.last_axes
        return {"horizontal": x, "vertical": y, "manual": False, "click": click, "interact": interact}


def main():
    pilot = Pilot()
    for line in sys.stdin:
        request = json.loads(line)
        if not isinstance(request, dict) or set(request) != {"protocol", "id", "view"} or request["protocol"] != 1:
            raise ValueError("Unexpected pilot request")
        reply = {"protocol": 1, "id": request["id"], "command": pilot.decide(request["view"])}
        print(json.dumps(reply, separators=(",", ":")), flush=True)


if __name__ == "__main__":
    main()
