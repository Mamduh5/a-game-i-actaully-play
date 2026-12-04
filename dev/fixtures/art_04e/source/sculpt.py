"""Build the Root Vault's named, welded sculpts and sampled clearance surface."""

import argparse
from array import array
from bisect import bisect_right
from collections import Counter
from itertools import product
import json
from math import atan2, cos, exp, floor, ceil, sin, sqrt, tau
from pathlib import Path
from struct import pack


SOURCE = Path(__file__).resolve().parent
RUNTIME = SOURCE.parent / "runtime"
FAR = 9.0
CUBE_TETRAHEDRA = ((0, 5, 1, 6), (0, 1, 2, 6), (0, 2, 3, 6),
                  (0, 3, 7, 6), (0, 7, 4, 6), (0, 4, 5, 6))


def add(a, b):
    return tuple(a[i] + b[i] for i in range(3))


def sub(a, b):
    return tuple(a[i] - b[i] for i in range(3))


def times(vector, factor):
    return tuple(x * factor for x in vector)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(vector):
    magnitude = sqrt(dot(vector, vector))
    return times(vector, 1.0 / magnitude) if magnitude > 1e-12 else (0.0, 1.0, 0.0)


def smooth(a, b, value):
    t = max(0.0, min(1.0, (value - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def write(path, payload, check):
    if check:
        if path.read_bytes() != payload:
            raise ValueError(f"Rebuilt contents differ: {path}")
    elif not path.is_file() or path.read_bytes() != payload:
        path.write_bytes(payload)


class Terrain:
    def __init__(self, data):
        self.ox, self.oz = data["origin"]
        self.nx, self.nz = data["grid"]
        self.step = data["step"]
        self.path = data["path"]
        self.heights = []
        for z, x in product(range(self.nz), range(self.nx)):
            px, pz = self.point(x, z)
            y = 0.09 + sin(px * 0.54 + pz * 0.18) * 0.044 + sin(pz * 0.61 - px * 0.19) * 0.062
            y += 0.022 * sin(px * 1.87 - pz * 1.18) * cos(pz * 1.93 + px * 0.81)
            for cx, cz, rx, rz, elevation in data["banks"]:
                y += elevation * exp(-(((px - cx) / rx) ** 2 + ((pz - cz) / rz) ** 2))
            self.heights.append(round(y, 6))
        self.cover = [0.0] * len(self.heights)

    def point(self, x, z):
        return self.ox + x * self.step, self.oz + z * self.step

    def height(self, x, z):
        px, pz = (x - self.ox) / self.step, (z - self.oz) / self.step
        ix, iz = floor(px), floor(pz)
        a = iz * self.nx + ix
        u, v = px - ix, pz - iz
        y0, y1, y2, y3 = (self.heights[k] for k in (a, a + 1, a + self.nx, a + self.nx + 1))
        if u + v <= 1.0:
            return y0 + (y1 - y0) * u + (y2 - y0) * v
        return y3 + (y2 - y3) * (1.0 - u) + (y1 - y3) * (1.0 - v)


def cubic(a, b, c, d, t):
    return 0.5 * (2.0 * b + t * ((c - a) + t * ((2.0 * a - 5.0 * b + 4.0 * c - d)
                                               + t * (3.0 * b - 3.0 * c + d - a))))


def loft(curve, terrain, anchor, datum):
    keys = curve["sections"]
    sections = []
    for i in range(len(keys) - 1):
        points = (keys[max(0, i - 1)], keys[i], keys[i + 1], keys[min(i + 2, len(keys) - 1)])
        for t in (0.0, 0.33, 0.67):
            sections.append([cubic(*values, t) for values in zip(*points)])
    sections.append(keys[-1])
    fitted = []
    for x, y, z, w, depth in sections:
        if curve["ground"]:
            y += terrain.height(x + anchor[0], z + anchor[1]) - datum
        fitted.append((x, y, z, max(w, 0.045), max(depth, 0.045)))
    return fitted


class GrainChart:
    def __init__(self, sections, frames):
        self.sections = sections
        self.frames = frames
        self.origin = sections[0][:3]
        self.axis = unit(sub(sections[-1][:3], self.origin))
        self.stations = [0.0]
        self.lengths = [0.0]
        for start, end in zip(sections, sections[1:]):
            self.stations.append(max(self.stations[-1] + 0.02, dot(sub(end[:3], self.origin), self.axis)))
            travel = sub(end[:3], start[:3])
            self.lengths.append(self.lengths[-1] + sqrt(dot(travel, travel)))
        middle = sections[len(sections) // 2]
        radius = (sections[0][3] + sections[0][4] + middle[3] + middle[4]) * 0.25
        self.turns = max(1, round(tau * radius / 2.64))

    def sample(self, point):
        station = dot(sub(point, self.origin), self.axis)
        n = max(0, min(len(self.stations) - 2, bisect_right(self.stations, station) - 1))
        run = (station - self.stations[n]) / (self.stations[n + 1] - self.stations[n])
        t = max(0.0, min(1.0, run))
        a, b = self.sections[n:n + 2]
        center = add(a[:3], times(sub(b[:3], a[:3]), t))
        u0, v0 = self.frames[n]
        u1, v1 = self.frames[n + 1]
        across = unit(add(times(u0, 1.0 - t), times(u1, t)))
        altitude = unit(add(times(v0, 1.0 - t), times(v1, t)))
        p = sub(point, center)
        u = dot(p, across) / (a[3] + (b[3] - a[3]) * t)
        v = dot(p, altitude) / (a[4] + (b[4] - a[4]) * t)
        return ((atan2(v, u) / tau) % 1.0, self.lengths[n] + (self.lengths[n + 1] - self.lengths[n]) * run)


class Grid:
    def __init__(self, sections, cell):
        self.cell = cell
        self.lo = tuple(cell * floor(min(row[i] - max(row[3:]) - 1.1 for row in sections) / cell) for i in range(3))
        hi = tuple(cell * ceil(max(row[i] + max(row[3:]) + 1.1 for row in sections) / cell) for i in range(3))
        self.nx, self.ny, self.nz = (round((hi[i] - self.lo[i]) / cell) + 1 for i in range(3))
        self.slab = self.nx * self.ny
        self.axes = tuple([origin + j * cell for j in range(n)] for origin, n in zip(self.lo, (self.nx, self.ny, self.nz)))
        count = self.slab * self.nz
        self.values = array("f", [FAR]) * count
        self.best = array("f", [FAR]) * count
        self.second = array("f", [FAR]) * count
        self.grain = array("H", [0]) * count
        self.charts = []

    def index(self, x, y, z):
        return x + y * self.nx + z * self.slab

    def point(self, offset):
        z, m = divmod(offset, self.slab)
        y, x = divmod(m, self.nx)
        return self.axes[0][x], self.axes[1][y], self.axes[2][z]

    def local_range(self, dim, low, high):
        start = max(0, floor((low - self.lo[dim]) / self.cell))
        stop = min(len(self.axes[dim]), ceil((high - self.lo[dim]) / self.cell) + 1)
        return range(start, stop)

    def sweep(self, sections, marks, amount, seed):
        distance = {}
        horizontal = (0.0, 0.0, 1.0)
        axis0 = unit(sub(sections[1][:3], sections[0][:3]))
        across = unit(cross(axis0, horizontal if abs(axis0[1]) > 0.86 else (0.0, 1.0, 0.0)))
        frames = []
        tag = len(self.charts) + 1
        for first, last in zip(sections, sections[1:]):
            a, b = first[:3], last[:3]
            move = sub(b, a)
            length = sqrt(dot(move, move))
            axis = times(move, 1.0 / max(length, 0.000001))
            across = unit(sub(across, times(axis, dot(across, axis))))
            height = unit(cross(axis, across))
            w0, h0 = first[3:]
            wd, hd = last[3] - w0, last[4] - h0
            frames.append((across, height))
            margin = max(first[3], first[4], last[3], last[4]) * 1.19 + amount + 0.16
            ranges = tuple(self.local_range(i, min(a[i], b[i]) - margin, max(a[i], b[i]) + margin) for i in range(3))
            self._segment(distance, ranges, a, axis, across, height, length, (w0, h0, wd, hd), marks, seed)
        frames.append(frames[-1])
        self.charts.append(GrainChart(sections, frames))
        for index, value in distance.items():
            old = self.values[index]
            blend = max(0.0, amount - abs(old - value))
            self.values[index] = min(old, value) - blend * blend / (4.0 * amount)
            if value < self.best[index]:
                self.second[index] = self.best[index]
                self.best[index] = value
                self.grain[index] = tag
            elif value < self.second[index]:
                self.second[index] = value

    def _segment(self, distance, ranges, anchor, axis, across, up, length, radii, marks, seed):
        ax, ay, az = axis
        hx, hy, hz = across
        vx, vy, vz = up
        w0, h0, wd, hd = radii
        xs, ys, zs = self.axes
        start_x, start_y, start_z = anchor
        for z in ranges[2]:
            local_z = zs[z] - start_z
            plane = z * self.slab
            for y in ranges[1]:
                local_y = ys[y] - start_y
                offset = plane + y * self.nx
                axial = local_y * ay + local_z * az
                along_u = local_y * hy + local_z * hz
                along_v = local_y * vy + local_z * vz
                for x in ranges[0]:
                    dx = xs[x] - start_x
                    t = dx * ax + axial
                    section = max(0.0, min(t, length))
                    a = section / length
                    width, height = w0 + wd * a, h0 + hd * a
                    narrow = min(width, height)
                    u, v = (dx * hx + along_u) / width, (dx * vx + along_v) / height
                    end = (t - section) / narrow
                    scaled = u * u + v * v + end * end
                    value = (sqrt(scaled) - 1.0) * narrow
                    if 0.43 < scaled < 1.87 and narrow > 0.145:
                        angle = atan2(v, u)
                        phase = seed + (xs[x] - zs[z]) * 0.47 + ys[y] * 0.51
                        flutes = sin(angle * 5.0 + phase * 0.67) * 0.58 + sin(angle * 8.0 - phase * 0.50) * 0.42
                        rills = sin(angle * 13.0 + phase * 0.63) * cos(angle * 2.0 - phase * 2.14)
                        value += value_envelope(scaled) * marks * narrow * (flutes + rills * 0.34)
                    i = offset + x
                    previous = distance.get(i)
                    if previous is None or value < previous:
                        distance[i] = value

    def notch(self, data):
        x, y, z, a, b, c = data
        for iz in self.local_range(2, z - c - 0.4, z + c + 0.4):
            for iy in self.local_range(1, y - b - 0.4, y + b + 0.4):
                for ix in self.local_range(0, x - a - 0.4, x + a + 0.4):
                    i = self.index(ix, iy, iz)
                    px, py, pz = self.point(i)
                    ellipsoid = (((px - x) / a) ** 2 + ((py - y) / b) ** 2 + ((pz - z) / c) ** 2) ** 0.5
                    hollow = (1.0 - ellipsoid) * min(a, b, c)
                    old = self.values[i]
                    rim = max(0.0, 0.27 - abs(old - hollow))
                    self.values[i] = max(old, hollow) + rim * rim / (4.0 * 0.27)

    def value(self, point):
        spans = [(point[i] - self.lo[i]) / self.cell for i in range(3)]
        bounds = (self.nx, self.ny, self.nz)
        if any(not (0.0 <= value < bounds[i] - 1) for i, value in enumerate(spans)):
            return FAR
        ix, iy, iz = map(floor, spans)
        a, b, c = spans[0] - ix, spans[1] - iy, spans[2] - iz
        at = self.index(ix, iy, iz)
        offsets = (1, self.nx, self.slab)
        return sum(self.values[at + dx * offsets[0] + dy * offsets[1] + dz * offsets[2]]
                   * (a if dx else 1 - a) * (b if dy else 1 - b) * (c if dz else 1 - c)
                   for dx, dy, dz in product((0, 1), repeat=3))

    def bake_cover(self, terrain, anchor, datum):
        ax, az = anchor
        for z in range(terrain.nz):
            pz = terrain.oz + z * terrain.step
            lz = pz - az
            if not self.lo[2] <= lz <= self.axes[2][-1]:
                continue
            for x in range(terrain.nx):
                px = terrain.ox + x * terrain.step
                lx = px - ax
                if not self.lo[0] <= lx <= self.axes[0][-1]:
                    continue
                index = z * terrain.nx + x
                surface = self.value((lx, terrain.heights[index] - datum + 0.15, lz))
                cover = 1.0 - smooth(0.0, 0.84, surface)
                terrain.cover[index] = round(max(cover, terrain.cover[index]), 5)


def value_envelope(scaled):
    return 1.0 - min(1.0, abs(1.0 - scaled) * 1.04)


class Surface:
    def __init__(self, grid):
        self.grid = grid
        self.vertices = []
        self.donors = []
        self.triangles = []
        self.edges = {}

    def edge(self, inside, outside):
        key = (min(inside, outside), max(inside, outside))
        if key not in self.edges:
            field = self.grid.values
            a, b = self.grid.point(inside), self.grid.point(outside)
            part = (0.000013 - field[inside]) / (field[outside] - field[inside])
            self.edges[key] = len(self.vertices)
            self.vertices.append(add(a, times(sub(b, a), part)))
            donor = inside if part <= 0.53 else outside
            self.donors.append(donor if self.grid.grain[donor] else inside)
        return self.edges[key]

    def _tetrahedron(self, indices):
        inside = [i for i in indices if self.grid.values[i] < 0.000013]
        outside = [i for i in indices if self.grid.values[i] >= 0.000013]
        if not inside or not outside:
            return
        hint = sub(self.grid.point(outside[0]), self.grid.point(inside[0]))
        if len(inside) == 2:
            a, b, c, d = (self.edge(i, j) for i in inside for j in outside)
            faces = ((a, b, d), (a, d, c))
        else:
            faces = (tuple(self.edge(i, j) for i in inside for j in outside),)
        for face in faces:
            a, b, c = (self.vertices[i] for i in face)
            self.triangles.append(face if dot(cross(sub(b, a), sub(c, a)), hint) >= 0.0
                                  else (face[0], face[2], face[1]))

    def extract(self):
        field = self.grid.values
        stride = self.grid.nx
        slab = self.grid.slab
        corners = (0, 1, 1 + stride, stride, slab, slab + 1, slab + stride + 1, slab + stride)
        for z in range(self.grid.nz - 1):
            for y in range(self.grid.ny - 1):
                start = self.grid.index(0, y, z)
                for center in range(start, start + self.grid.nx - 1):
                    inside = field[center] < 0.000013
                    if all((field[center + delta] < 0.000013) == inside for delta in corners[1:]):
                        continue
                    ids = tuple(center + offset for offset in corners)
                    for tetra in CUBE_TETRAHEDRA:
                        self._tetrahedron(tuple(ids[i] for i in tetra))
        self.smooth()

    def smooth(self):
        fan = [set() for _ in self.vertices]
        for a, b, c in self.triangles:
            fan[a].update((b, c))
            fan[b].update((a, c))
            fan[c].update((a, b))
        for factor in (0.37, -0.30):
            updated = []
            for point, adjacent in zip(self.vertices, fan):
                goal = tuple(sum(self.vertices[i][axis] for i in sorted(adjacent)) / len(adjacent) for axis in range(3))
                updated.append(add(point, times(sub(goal, point), factor)))
            self.vertices = updated

    def normals(self):
        normals = [(0.0, 0.0, 0.0)] * len(self.vertices)
        for a, b, c in self.triangles:
            raw = cross(sub(self.vertices[b], self.vertices[a]), sub(self.vertices[c], self.vertices[a]))
            for index in (a, b, c):
                normals[index] = add(normals[index], raw)
        return [unit(normal) for normal in normals]


def wrap_grain(surface):
    """Assign each triangle a continuous branch chart and split only texture seams."""
    grid = surface.grid
    zones = [grid.grain[donor] - 1 for donor in surface.donors]
    angle_cache = {}
    lookup = {}
    source_indices, coordinates, faces = [], [], []
    for face in surface.triangles:
        a, b, c = (zones[i] for i in face)
        chart = a if a in (b, c) else b if b == c else min(a, b, c)
        angles = []
        for vertex in face:
            key = (vertex, chart)
            if key not in angle_cache:
                p = surface.vertices[vertex]
                angle, run = grid.charts[chart].sample(p)
                angle_cache[key] = (angle, run)
            angles.append(angle_cache[key])
        unroll = max(row[0] for row in angles) - min(row[0] for row in angles) > 0.5
        triangle = []
        for vertex, (angle, run) in zip(face, angles):
            lift = int(unroll and angle < 0.5)
            key = (vertex, chart, lift)
            if key not in lookup:
                lookup[key] = len(source_indices)
                source_indices.append(vertex)
                coordinates.append(((angle + lift) * grid.charts[chart].turns + chart * 0.171, run * 0.39 + chart * 0.287))
            triangle.append(lookup[key])
        faces.append(triangle)
    return source_indices, coordinates, faces


def glb(surface, model, terrain, datum):
    """Write one conventional glTF 2.0 mesh with grain charts and seam pigment."""
    vertices = surface.vertices
    normals = surface.normals()
    pigment = []
    anchor_x, anchor_z = model["anchor"]
    for point, donor, normal in zip(vertices, surface.donors, normals):
        x, y, z = point
        altitude = y + datum - terrain.height(x + anchor_x, z + anchor_z)
        damp = exp(-max(0.0, altitude) * 1.03)
        broken = 0.51 + 0.30 * sin(x * 2.14 + z * 1.35 - y * 0.61) * cos(z * 0.79 + y * 1.2)
        drape = max(0.0, normal[1]) * (0.41 + broken * 0.41)
        moss = max(0.0, min(1.0, (damp * (0.21 + drape) + max(0.0, broken - 0.49) * 0.39)))
        touch = exp(-max(0.0, altitude) * 3.6) * 0.64
        delta = surface.grid.second[donor] - surface.grid.best[donor]
        blend = 1.0 - smooth(0.015, 0.31, delta)
        pigment.append((model["tint"] * (0.91 + broken * 0.18), moss, touch, blend))
    members, uvs, faces = wrap_grain(surface)

    buffer = bytearray()
    accessors = []
    views = []

    def attribute(items, component, shape, dimensions, target, position=False):
        start = len(buffer)
        format_code = "I" if component == 5125 else "f"
        values = (value for row in items for value in row)
        fmt = "<" + format_code * (len(items) * dimensions)
        buffer.extend(pack(fmt, *values))
        views.append({"buffer": 0, "byteOffset": start, "byteLength": len(buffer) - start, "target": target})
        meta = {"bufferView": len(views) - 1, "componentType": component, "count": len(items), "type": shape}
        if position:
            meta["min"] = [min(row[i] for row in items) for i in range(3)]
            meta["max"] = [max(row[i] for row in items) for i in range(3)]
        accessors.append(meta)
        return len(accessors) - 1

    attrs = {"POSITION": attribute([vertices[i] for i in members], 5126, "VEC3", 3, 34962, True),
             "NORMAL": attribute([normals[i] for i in members], 5126, "VEC3", 3, 34962),
             "TEXCOORD_0": attribute(uvs, 5126, "VEC2", 2, 34962),
             "COLOR_0": attribute([pigment[i] for i in members], 5126, "VEC4", 4, 34962)}
    indices = [(i,) for row in faces for i in row]
    index_accessor = attribute(indices, 5125, "SCALAR", 1, 34963)
    spec = {"asset": {"version": "2.0", "generator": "Root Vault sculpt"},
            "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": model["name"]}],
            "meshes": [{"name": model["name"], "primitives": [{"attributes": attrs, "indices": index_accessor, "mode": 4}]}],
            "buffers": [{"byteLength": len(buffer)}], "bufferViews": views, "accessors": accessors}
    meta = json.dumps(spec, separators=(",", ":")).encode()
    meta += b" " * (-len(meta) % 4)
    return (pack("<4sII", b"glTF", 2, 12 + 8 + len(meta) + 8 + len(buffer))
            + pack("<I4s", len(meta), b"JSON") + meta + pack("<I4s", len(buffer), b"BIN\x00") + buffer)


def build_model(model, terrain, check):
    anchor = model["anchor"]
    datum = terrain.height(*anchor)
    curves = [loft(curve, terrain, anchor, datum) for curve in model["curves"]]
    grid = Grid([row for sequence in curves for row in sequence], model["cell"])
    for index, (curve, sections) in enumerate(zip(model["curves"], curves)):
        grid.sweep(sections, curve["marks"], curve["join"], seed=index * 1.917)
    for cut in model["notches"]:
        grid.notch(cut)
    surface = Surface(grid)
    surface.extract()
    pairs = Counter(tuple(sorted((left, right))) for a, b, c in surface.triangles
                    for left, right in ((a, b), (b, c), (c, a)))
    open_edges = sum(value != 2 for value in pairs.values())
    if open_edges or not surface.triangles:
        raise RuntimeError(f"{model['name']}: {open_edges} unsigned or nonmanifold edges")
    grid.bake_cover(terrain, anchor, datum)
    toes = []
    for x, z in model["toes"]:
        px, pz = x + anchor[0], z + anchor[1]
        y = terrain.height(px, pz) - datum
        expected = next((sequence[-1] for sequence in curves if abs(sequence[-1][0] - x) < .005
                         and abs(sequence[-1][2] - z) < .005), None)
        if expected is None:
            raise ValueError(f"Toe at {x}, {z} must name a curve endpoint")
        toes.append([round(px, 5), round(pz, 5), round(expected[1] - y, 6)])
    plaques = []
    for x, y, size in model.get("plaques", []):
        z = grid.axes[2][-1] - grid.cell / 2.0
        while z > grid.lo[2] and grid.value((x, y, z)) > 0.0:
            z -= grid.cell * 0.18
        if z <= grid.lo[2]:
            raise ValueError(f"No bark surface at the ornament location {x}, {y}")
        plaques.append([round(x + anchor[0], 5), round(y + datum, 5), round(z + anchor[1], 5), size])
    write(RUNTIME / f"{model['name']}.glb", glb(surface, model, terrain, datum), check)
    print(f"{model['name']}: {len(surface.vertices)} vertices, {len(surface.triangles)} triangles, closed mesh", flush=True)
    return {"name": model["name"], "anchor": [*anchor, round(datum, 6)], "contacts": model["contacts"],
            "toes": toes, "plaques": plaques, "faces": len(surface.triangles), "vertices": len(surface.vertices),
            "open_edges": open_edges}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare the build to the committed runtime assets.")
    options = parser.parse_args()
    recipe = json.loads((SOURCE / "root-vault.json").read_text(encoding="utf-8"))
    RUNTIME.mkdir(exist_ok=True)
    terrain = Terrain(recipe["terrain"])
    models = [build_model(model, terrain, options.check) for model in recipe["models"]]
    compiled = {"origin": [terrain.ox, terrain.oz], "step": terrain.step, "grid": [terrain.nx, terrain.nz],
                "path": terrain.path, "extent": recipe["extent"], "heights": terrain.heights,
                "cover": terrain.cover, "models": models}
    write(RUNTIME / "relief.json", (json.dumps(compiled, separators=(",", ":")) + "\n").encode(), options.check)


if __name__ == "__main__":
    main()
