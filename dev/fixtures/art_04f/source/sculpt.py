"""Bake the four authored Root Vault forms, their paint coordinates and ground contact."""

import argparse
from collections import Counter
import importlib.util
import json
from math import atan2, cos, sin, sqrt
from pathlib import Path
from struct import pack


HERE = Path(__file__).resolve().parent
RUNTIME = HERE.parent / "runtime"
PREVIOUS = HERE.parents[1] / "art_04e" / "source" / "sculpt.py"
SPEC = importlib.util.spec_from_file_location("welded_sculpt", PREVIOUS)
sculpt = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(sculpt)


class BladeGrid(sculpt.Grid):
    """Asymmetric flattened flutes on selected sections of the existing weld."""

    blade = 0.0

    def _segment(self, distance, ranges, anchor, axis, across, up, length, radii, marks, seed):
        ax, ay, az = axis
        hx, hy, hz = across
        vx, vy, vz = up
        w0, h0, wd, hd = radii
        xs, ys, zs = self.axes
        start_x, start_y, start_z = anchor
        blade = self.blade
        for z in ranges[2]:
            dz = zs[z] - start_z
            plane = z * self.slab
            for y in ranges[1]:
                dy = ys[y] - start_y
                offset = plane + y * self.nx
                axial = dy * ay + dz * az
                along_u = dy * hy + dz * hz
                along_v = dy * vy + dz * vz
                for x in ranges[0]:
                    dx = xs[x] - start_x
                    t = dx * ax + axial
                    section = max(0.0, min(t, length))
                    mix = section / length
                    width, height = w0 + wd * mix, h0 + hd * mix
                    narrow = min(width, height)
                    u = (dx * hx + along_u) / width
                    v = (dx * vx + along_v) / height
                    peak = max(0.0, 1.0 - abs(u - 0.17 * sin(seed + section * 0.19)))
                    v -= peak * peak * blade * 0.27
                    tail = (t - section) / narrow
                    roundness = u * u + v * v
                    flanks = abs(u) ** 1.34 + abs(v) ** 2.42
                    radius = sqrt(roundness + blade * 0.62 * (flanks - roundness) + tail * tail)
                    value = (radius - 1.0) * narrow
                    if 0.52 < radius < 1.39 and narrow > 0.145:
                        theta = atan2(v, u)
                        turn = seed + (xs[x] - zs[z]) * 0.28 + ys[y] * 0.23
                        split = sin(theta * 3.0 + turn * 0.67) * 0.72 + cos(theta * 7.0 - turn * 0.86) * 0.29
                        flutes = sin(theta * 9.0 + turn * 0.56) * 0.54 + sin(theta * 14.0 - turn * 0.42) * 0.25
                        value += marks * narrow * (split + flutes) * (1.0 - abs(radius - 1.0))
                    index = offset + x
                    if value < distance.get(index, sculpt.FAR):
                        distance[index] = value


def branch_vertices(surface, model):
    """Split the UV seam while retaining shared normals from the welded surface."""
    grid = surface.grid
    zones = [grid.grain[donor] - 1 for donor in surface.donors]
    coords, lookup, members, triangle_indices = {}, {}, [], []
    for face in surface.triangles:
        a, b, c = (zones[i] for i in face)
        chart = a if a in (b, c) else b if b == c else min(a, b, c)
        branch = grid.charts[chart]
        points = []
        for vertex in face:
            pair = vertex, chart
            if pair not in coords:
                angle, run = branch.sample(surface.vertices[vertex])
                # The seam turns away from the main path.
                coords[pair] = ((angle + 0.23) % 1.0, run)
            points.append(coords[pair])
        unroll = max(p[0] for p in points) - min(p[0] for p in points) > 0.5
        for vertex, (angle, run) in zip(face, points):
            offset = int(unroll and angle < 0.5)
            key = vertex, chart, offset
            if key not in lookup:
                lookup[key] = len(members)
                fibre = ((angle + offset) * branch.turns + chart * 0.171, run * 0.40 + chart * 0.291)
                sweep = (angle + offset, run / branch.lengths[-1])
                members.append((vertex, fibre, sweep, model["curves"][chart]))
            triangle_indices.append((lookup[key],))
    return members, triangle_indices


def export(surface, model, terrain, datum):
    normals = surface.normals()
    members, indices = branch_vertices(surface, model)
    colors = []
    ax, az = model["anchor"]
    for v, _, _, curve in members:
        x, y, z = surface.vertices[v]
        altitude = y + datum - terrain.height(x + ax, z + az)
        pressure = 0.50 + 0.24 * sin(x * 1.31 + z * 2.13 - y * 0.53) * cos(z * 0.67 + y * 1.3)
        moss = sculpt.smooth(0.03, 0.75, max(0.0, normals[v][1]) * (0.39 + pressure * 0.61))
        contact = 1.0 - sculpt.smooth(0.01, 1.58, altitude)
        donor = surface.donors[v]
        crease = 1.0 - sculpt.smooth(0.02, 0.75, surface.grid.second[donor] - surface.grid.best[donor])
        strength = curve["paint"] * (0.78 + 0.22 * pressure) * (1.0 - crease * 0.39)
        colors.append(((curve["coat"] + 0.5) / 4.0, min(0.99, moss + 0.41 * contact), contact, strength))

    binary, views, accessors = bytearray(), [], []

    def add(rows, shape, dims, positions=False, indexed=False):
        offset = len(binary)
        fmt, component, target = ("I", 5125, 34963) if indexed else ("f", 5126, 34962)
        binary.extend(pack(f"<{len(rows) * dims}{fmt}", *(value for row in rows for value in row)))
        entry = {"bufferView": len(views), "componentType": component, "count": len(rows), "type": shape}
        views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(binary) - offset, "target": target})
        if positions:
            entry["min"] = [min(row[i] for row in rows) for i in range(3)]
            entry["max"] = [max(row[i] for row in rows) for i in range(3)]
        accessors.append(entry)
        return len(accessors) - 1

    attributes = {
        "POSITION": add([surface.vertices[v] for v, *_ in members], "VEC3", 3, positions=True),
        "NORMAL": add([normals[v] for v, *_ in members], "VEC3", 3),
        "TEXCOORD_0": add([member[1] for member in members], "VEC2", 2),
        "TEXCOORD_1": add([member[2] for member in members], "VEC2", 2),
        "COLOR_0": add(colors, "VEC4", 4),
    }
    item = {"attributes": attributes, "indices": add(indices, "SCALAR", 1, indexed=True), "mode": 4}
    name = model["name"]
    data = {"asset": {"version": "2.0", "generator": "ART-04F welded Root Vault"},
            "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
            "meshes": [{"name": name, "primitives": [item]}], "buffers": [{"byteLength": len(binary)}],
            "bufferViews": views, "accessors": accessors}
    meta = json.dumps(data, separators=(",", ":")).encode("utf-8")
    meta += b" " * (-len(meta) % 4)
    return (pack("<4sII", b"glTF", 2, 28 + len(meta) + len(binary))
            + pack("<I4s", len(meta), b"JSON") + meta + pack("<I4s", len(binary), b"BIN\x00") + binary)


def bake(model, terrain, check):
    at = model["anchor"]
    datum = terrain.height(*at)
    curves = [sculpt.loft(curve, terrain, at, datum) for curve in model["curves"]]
    grid = BladeGrid([part for curve in curves for part in curve], model["cell"])
    for index, (curve, sections) in enumerate(zip(model["curves"], curves)):
        grid.blade = curve["blade"]
        grid.sweep(sections, curve["marks"], curve["join"], seed=index * 1.917)
    for cut in model["notches"]:
        grid.notch(cut)
    surface = sculpt.Surface(grid)
    surface.extract()
    incidence = Counter(tuple(sorted((a, b))) for x, y, z in surface.triangles for a, b in ((x, y), (y, z), (z, x)))
    if not surface.triangles or any(value != 2 for value in incidence.values()):
        raise ValueError(f"{model['name']} did not weld as a closed surface")
    grid.bake_cover(terrain, at, datum)
    plaques = []
    for x, y, size in model.get("plaques", []):
        z = grid.axes[2][-1] - grid.cell * 0.5
        while z > grid.lo[2] and grid.value((x, y, z)) > 0.0:
            z -= grid.cell * 0.12
        if z <= grid.lo[2]:
            raise ValueError(f"Missing bark near plaque {x}, {y}")
        plaques.append([round(x + at[0], 5), round(y + datum, 5), round(z + at[1], 5), size])
    ends = {(curve["sections"][-1][0], curve["sections"][-1][2]): curve["sections"][-1][1]
            for curve in model["curves"]}
    toes = [[round(at[0] + x, 5), round(at[1] + z, 5), ends[x, z]] for x, z in model["toes"]]
    key = model["name"]
    sculpt.write(RUNTIME / f"{key}.glb", export(surface, model, terrain, datum), check)
    print(f"{key} ({model['kind']}): {len(surface.triangles):,} triangles, closed geometric mesh", flush=True)
    return {"name": key, "kind": model["kind"], "anchor": [*at, round(datum, 6)], "contacts": model["contacts"],
            "toes": toes, "plaques": plaques, "faces": len(surface.triangles), "open_edges": 0}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    recipe = json.loads((HERE / "root-vault.json").read_text(encoding="utf-8"))
    layout = recipe["terrain"]
    terrain = sculpt.Terrain(layout)
    RUNTIME.mkdir(exist_ok=True)
    models = [bake(model, terrain, args.check) for model in recipe["models"]]
    result = {key: layout[key] for key in ("origin", "step", "grid", "path", "branch", "clearings", "canopy")}
    result.update(extent=recipe["extent"], heights=terrain.heights, cover=terrain.cover, models=models)
    sculpt.write(RUNTIME / "relief.json", (json.dumps(result, separators=(",", ":")) + "\n").encode(), args.check)


if __name__ == "__main__":
    main()
