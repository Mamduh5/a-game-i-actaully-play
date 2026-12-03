"""Assemble ART-03 map plates and owner-review evidence from the retained sources."""

import argparse
from collections import Counter
from hashlib import sha256
from io import BytesIO
import json
import math
import os
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

from PIL import Image, ImageDraw, ImageFont


SOURCE = Path(__file__).resolve().parent
FIXTURE = SOURCE.parent
STUDIES = ("open-wilderness", "dense-woodland", "mill-cutaway", "layered-passes",
           "ancient-worldtree", "unfinished-rim")
TITLES = ("Open pasture", "Alder ravine", "Tidal mill cutaway", "Slate saddle",
          "Ancient Worldtree", "Unfinished rim")
FOOT_FRACTIONS = ((.54, .68), (.55, .72), (.47, .59), (.53, .74), (.53, .73), (.79, .76))
ANCHORS = {"Ancient Worldtree": "wilds", "Ancient Foundry": "runic", "Fallen Citadel": "forgotten"}
CATEGORIES = {"open", "dense", "elevation", "water", "underground", "inhabited", "abandoned", "unnatural"}
COLORS = {"wilds": "#485d46", "runic": "#7d551f", "forgotten": "#614c74"}
WASHES = {"wilds": "#ced8b9", "runic": "#ded5bc", "forgotten": "#d9cddc"}
PAPER = "#faf6ed"
INK = "#282d2a"
MUTED = "#5f6154"
ROUTES = {
    "road": ("#674b33", ()),
    "damaged": ("#936044", (15, 6)),
    "overgrown": ("#6c713f", (4, 5)),
    "natural": ("#345c56", ()),
    "hidden": ("#6d4b78", (3, 7)),
    "destroyed": ("#924558", (7, 7)),
}
USER_REFERENCE_SHA = "9dc61f29a0188eaac9f51ed8e5fc5809f32d2a5ed884654181fbd8333bf0280b"


def file_hash(path):
    return sha256(path.read_bytes()).hexdigest()


def font(size, family="segoeui"):
    return ImageFont.truetype(Path(os.environ["WINDIR"]) / "Fonts" / f"{family}.ttf", size)


def png(path, image):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)


def smooth(points, closed=False):
    """Sample a smooth outline passing through the authored control points."""
    points = [tuple(point) for point in points]
    extended = ([points[-1]] + points + points[:2] if closed
                else points[:1] + points + points[-1:])
    curve = []
    for p0, p1, p2, p3 in zip(extended, extended[1:], extended[2:], extended[3:]):
        for step in range(10):
            t = step / 10
            curve.append(tuple(round(0.5 * (2*b + (-a+c)*t
                + (2*a-5*b+4*c-d)*t*t + (-a+3*b-3*c+d)*t*t*t))
                for a, b, c, d in zip(p0, p1, p2, p3)))
    return curve + [points[0] if closed else points[-1]]


def dashed(draw, points, ink, width, pattern):
    if not pattern:
        draw.line(points, fill=ink, width=width, joint="curve")
        return
    # Maintain the pattern across sampled segments so dashes follow the route.
    index = 0
    remaining = pattern[0]
    for start, end in zip(points, points[1:]):
        length = math.dist(start, end)
        traveled = 0.0
        while traveled < length:
            stride = min(remaining, length - traveled)
            if index % 2 == 0:
                left = tuple(a + (b-a) * traveled / length for a, b in zip(start, end))
                right = tuple(a + (b-a) * (traveled + stride) / length for a, b in zip(start, end))
                draw.line([left, right], fill=ink, width=width)
            traveled += stride
            remaining -= stride
            if remaining < 1e-6:
                index = (index + 1) % len(pattern)
                remaining = pattern[index]


def validate_geography(world):
    nodes = world["nodes"]
    anchor_regions = {node[3]: node[2] for node in nodes.values() if node[3] in ANCHORS}
    categories = {category for node in nodes.values() for category in node[4]}
    if anchor_regions != ANCHORS or categories != CATEGORIES:
        raise ValueError(f"{world['title']} has incomplete content")
    seen_links = set()
    safe_links = []
    for a, b, style, _ in world["links"]:
        edge = frozenset((a, b))
        if a == b or a not in nodes or b not in nodes or style not in ROUTES or edge in seen_links:
            # The alternative hidden tunnel can connect sites that also have a surface road.
            if not (style == "hidden" and len(edge) == 2 and edge in seen_links):
                raise ValueError(f"Invalid route {a} to {b} in {world['title']}")
        if style == "destroyed":
            raise ValueError("Destroyed connections must be outside the traversable graph")
        seen_links.add(edge)
        if style != "hidden":
            safe_links.append((a, b))
    regional_pairs = Counter(" / ".join(sorted((nodes[a][2], nodes[b][2])))
                             for a, b in safe_links if nodes[a][2] != nodes[b][2])
    if len(regional_pairs) != 3 or min(regional_pairs.values()) < 2:
        raise ValueError("Each region pair needs two illustrated alternatives")

    for removed in [None, *[edge for edge in safe_links if nodes[edge[0]][2] != nodes[edge[1]][2]]]:
        reachable = {world["spawn"]}
        pending = [world["spawn"]]
        while pending:
            node = pending.pop()
            for a, b in safe_links:
                if (a, b) == removed or node not in (a, b):
                    continue
                neighbor = b if a == node else a
                if neighbor not in reachable:
                    pending.append(neighbor)
                    reachable.add(neighbor)
        if reachable != set(nodes):
            raise ValueError(f"{world['title']} disconnects with route {removed} unavailable")
    return {"starting_region": nodes[world["spawn"]][2], "sites": len(nodes),
            "links": len(world["links"]), "region_pair_links": dict(regional_pairs),
            "guaranteed_categories": sorted(categories)}


def schematic(world):
    size = (1536, 1024)
    image = Image.new("RGB", size, "#e5edeb")
    draw = ImageDraw.Draw(image)
    shore = smooth(world["shore"], closed=True)
    for width, tint in ((33, "#dce7e3"), (18, "#d5e1db"), (7, "#93a39a")):
        draw.line(shore, width=width, fill=tint, joint="curve")
    draw.polygon(shore, fill="#e6dfcb")
    land_mask = Image.new("L", size)
    ImageDraw.Draw(land_mask).polygon(shore, fill=255)
    regions = Image.new("RGB", size, "#e6dfcb")
    for region, points in world["regions"].items():
        ImageDraw.Draw(regions).polygon(smooth(points, closed=True), fill=WASHES[region])
    image.paste(regions, mask=land_mask)
    draw = ImageDraw.Draw(image)
    for ridge in world["relief"]:
        for delta, tint in ((-25, "#aba798"), (-12, "#c0b9a9"), (0, "#7d7a6d"),
                            (13, "#aaa892"), (26, "#b5ae99")):
            draw.line(smooth([(x, y+delta) for x, y in ridge]), fill=tint, width=(3 if delta == 0 else 2))
    for river in world["rivers"]:
        points = smooth(river)
        draw.line(points, fill="#f3eee1", width=13, joint="curve")
        draw.line(points, fill="#789d9e", width=8, joint="curve")
    for lake in world.get("lakes", ()):
        shape = smooth(lake, closed=True)
        draw.polygon(shape, fill="#b7cfd0")
        draw.line(shape, fill="#7d9a98", width=3, joint="curve")
    draw.line(shore, fill="#6f8174", width=3, joint="curve")
    # A dry boundary has a visible cliff stroke. It remains part of the outline.
    rim = next(node for node in world["nodes"].values() if "unnatural" in node[4])
    x, y = rim[:2]
    scarp = smooth([(x-44, y-45), (x-52, y-2), (x-35, y+24), (x-18, y+43)])
    dashed(draw, scarp, "#8b6d94", 7, (10, 5))
    for i in range(2, len(scarp)-1, 5):
        px, py = scarp[i]
        draw.line([(px-11, py+10), (px, py)], fill="#9d83a5", width=2)
    return image


def map_plate(world, painted=None):
    width, height = 2144, 1168
    origin = (28, 115)
    base = Image.new("RGBA", (width, height), PAPER)
    base.paste(painted if painted is not None else schematic(world), origin)
    ink_layer = Image.new("RGBA", base.size)
    draw = ImageDraw.Draw(ink_layer)
    draw.text((29, 19), world["title"], fill=INK, font=font(48, "georgia"))
    draw.text((32, 76), world["subtitle"], fill=MUTED, font=font(25))
    draw.line([(28, 106), (width-27, 106)], fill="#b6b0a0", width=2)
    draw.rectangle((origin[0], origin[1], origin[0]+1536, origin[1]+1024),
                   outline="#a49e8e", width=2)
    nodes = world["nodes"]

    def at(point):
        return tuple(component + shift for component, shift in zip(point, origin))

    for a, b, style, turns in world["links"]:
        points = smooth([at(nodes[a][:2]), *[at(point) for point in turns], at(nodes[b][:2])])
        color, pattern = ROUTES[style]
        if not pattern:
            draw.line(points, fill="#fcf6e4", width=8, joint="curve")
        dashed(draw, points, color, 4, pattern)
    for path in world["breaks"]:
        points = smooth([at(point) for point in path])
        dashed(draw, points, ROUTES["destroyed"][0], 4, ROUTES["destroyed"][1])
        x, y = points[len(points)//2]
        for d in (-1, 1):
            draw.line([(x-8, y-8*d), (x+8, y+8*d)], fill="#8c354a", width=5)
    for x, y, label in world["labels"]:
        draw.text(at((x, y)), label, anchor="mm", font=font(22 if label.isupper() else 16, "segoeuib"),
                  fill=INK, stroke_width=3, stroke_fill=PAPER)
    for key, (x, y, region, label, _, number) in nodes.items():
        x, y = at((x, y))
        color = COLORS[region]
        if label in ANCHORS:
            draw.polygon([(x, y-16), (x+16, y), (x, y+16), (x-16, y)],
                         fill=color, outline=PAPER, width=2)
            label_at = (x, y-35) if painted is None and label == "Fallen Citadel" else (x+21, y-20)
            label_anchor = "mm" if painted is None and label == "Fallen Citadel" else None
            draw.text(label_at, label, anchor=label_anchor, font=font(22, "georgiab"), fill=INK,
                      stroke_width=3, stroke_fill=PAPER)
        elif key == world["spawn"]:
            draw.ellipse((x-15, y-15, x+15, y+15), fill="#f9f2dd", outline="#30291b", width=3)
            draw.ellipse((x-5, y-5, x+5, y+5), fill="#30291b")
            draw.text((x+22, y-20), "Start", fill=INK, font=font(22, "segoeuib"),
                      stroke_width=3, stroke_fill=PAPER)
        elif number:
            draw.ellipse((x-13, y-13, x+13, y+13), fill=color, outline=PAPER, width=2)
            draw.text((x, y-1), number, anchor="mm", fill="white", font=font(15, "segoeuib"))
        else:
            draw.ellipse((x-4, y-4, x+4, y+4), fill=color, outline=PAPER, width=1)
    draw.text(at((1472, 48)), "N ↑", font=font(20, "segoeuib"), fill=INK,
              stroke_width=2, stroke_fill=PAPER)
    left = 1609
    draw.text((left, 124), "Routes", fill=INK, font=font(31, "georgia"))
    route_names = ("Intact road or crossing", "Damaged road, passable", "Overgrown road",
                   "Natural route", "Hidden lower connection", "Destroyed, no connection")
    for index, (style, name) in enumerate(zip(ROUTES, route_names)):
        y = 190 + index * 40
        dashed(draw, [(left, y), (left+76, y)], ROUTES[style][0], 4, ROUTES[style][1])
        draw.text((left+94, y-14), name, font=font(21), fill=INK)
    draw.text((left, 441), "Regional anchors", fill=INK, font=font(31, "georgia"))
    for index, (anchor, region) in enumerate(ANCHORS.items()):
        y = 499 + index * 37
        draw.polygon([(left+11, y-10), (left+21, y), (left+11, y+10), (left+1, y)],
                     fill=COLORS[region])
        draw.text((left+38, y-14), anchor, font=font(21), fill=INK)
    draw.text((left, 622), "Terrain studies", fill=INK, font=font(31, "georgia"))
    for index, item in enumerate(sorted((node[5], node[3]) for node in nodes.values() if node[5])):
        number, name = item
        prefix = "Start" if number == "1" else number
        y = 681 + index * 34
        if number == "5":
            draw.polygon([(left+7, y-8), (left+15, y), (left+7, y+8), (left-1, y)],
                         fill=COLORS["wilds"])
        else:
            draw.text((left, y-13), prefix, font=font(17, "segoeuib"), fill=MUTED)
        draw.text((left+62, y-13), name, font=font(21), fill=INK)
    draw.line([(left, 917), (width-32, 917)], fill="#b6b0a0", width=2)
    draw.multiline_text((left, 945), "Geography and paths are design studies.\n"
                        "Distances must be measured on traversable terrain.\n"
                        "Hidden links appear here for review only.", fill=MUTED,
                        font=font(20), spacing=9)
    draw.multiline_text((left, 1055), "Planning reference\n60,000 u of direct travel · 10 min at 100 u/s",
                        fill=MUTED, font=font(20), spacing=7)
    return base, ink_layer


def ora(path, title, size, layers, merged):
    """Write a standard OpenRaster stack with editable transparent layers."""
    path.parent.mkdir(parents=True, exist_ok=True)
    root = ElementTree.Element("image", w=str(size[0]), h=str(size[1]), name=title, version="0.0.3")
    stack = ElementTree.SubElement(root, "stack")

    def write(archive, name, data, compression=ZIP_DEFLATED):
        # Stable entry metadata keeps a rebuild with the same images reproducible.
        archive.writestr(ZipInfo(name), data, compress_type=compression)

    def add_layers(archive, parent, items, prefix=""):
        for index, (name, content, xy, visible) in enumerate(items):
            attrs = {"name": name, "opacity": "1.0", "visibility": "visible" if visible else "hidden",
                     "composite-op": "svg:src-over"}
            if isinstance(content, list):
                group = ElementTree.SubElement(parent, "stack", attrs, isolation="isolate")
                add_layers(archive, group, content, f"{prefix}{index}-")
                continue
            src = f"data/layer-{prefix}{index}.png"
            ElementTree.SubElement(parent, "layer", attrs, src=src, x=str(xy[0]), y=str(xy[1]))
            data = BytesIO()
            content.save(data, format="PNG")
            write(archive, src, data.getvalue())

    with ZipFile(path, "w", compression=ZIP_DEFLATED) as bundle:
        write(bundle, "mimetype", "image/openraster", ZIP_STORED)
        add_layers(bundle, stack, layers)
        write(bundle, "stack.xml", ElementTree.tostring(root, encoding="utf-8"))
        data = BytesIO()
        merged.save(data, format="PNG")
        write(bundle, "mergedimage.png", data.getvalue())
        thumbnail = merged.copy()
        thumbnail.thumbnail((256, 256), Image.Resampling.LANCZOS)
        data = BytesIO()
        thumbnail.save(data, format="PNG")
        write(bundle, "Thumbnails/thumbnail.png", data.getvalue())


def studies_master():
    atlas = Image.open(FIXTURE.parent / "art_01/runtime/body.png").convert("RGBA")
    idle = atlas.crop((0, 0, 272, 336))
    if idle.getchannel("A").point(lambda value: 255 if value >= 128 else 0).getbbox() != (92, 32, 181, 302):
        raise ValueError("Undying atlas front idle frame differs from ART-02")
    actor_scale = 75 / 270
    actor = idle.resize((round(272*actor_scale), round(336*actor_scale)), Image.Resampling.LANCZOS)
    shadow = Image.new("RGBA", (36, 13))
    ImageDraw.Draw(shadow).ellipse((3, 3, 33, 11), fill=(61, 48, 41, 56))
    groups = []
    merged = None
    for index, (stem, title, (foot_x, foot_y)) in enumerate(zip(STUDIES, TITLES, FOOT_FRACTIONS)):
        background = Image.open(FIXTURE / "illustration" / f"{stem}.png").convert("RGBA")
        background = background.resize((1920, 1080), Image.Resampling.LANCZOS)
        x, y = round(1920*foot_x), round(1080*foot_y)
        actor_origin = (round(x-136*actor_scale), round(y-294*actor_scale))
        shadow_origin = (x-16, y-8)
        groups.append((title, [("Registered Undying", actor, actor_origin, True),
                               ("Contact shadow", shadow, shadow_origin, True),
                               ("Environment illustration", background, (0, 0), True)],
                       (0, 0), index == 0))
        if index == 0:
            merged = background.copy()
            merged.alpha_composite(shadow, shadow_origin)
            merged.alpha_composite(actor, actor_origin)
    ora(SOURCE / "gameplay-studies.ora", "Gameplay perspective studies", (1920, 1080), groups, merged)


def heading(draw, title, detail=None):
    draw.text((30, 23), title, fill=INK, font=font(38, "georgia"))
    if detail:
        draw.text((32, 77), detail, fill=MUTED, font=font(21))


def survey(reference_path, output):
    reference = Image.open(reference_path).convert("RGB")
    native = output / "native"
    comparison = output / "comparison"
    if reference.size != (1536, 1024) or file_hash(reference_path) != USER_REFERENCE_SHA:
        raise ValueError("Owner reference identity differs from the inspected original")

    sheet = Image.new("RGB", (2010, 840), PAPER)
    draw = ImageDraw.Draw(sheet)
    heading(draw, "Environment composition", "The full benchmark and the mill study at their original aspect ratios")
    for x, label, frame in ((30, "Owner illustration", reference),
                            (1020, "ART-03 · tidal mill", Image.open(native / "mill-cutaway-75.png").convert("RGB"))):
        draw.text((x, 121), label, fill=INK, font=font(21, "segoeuib"))
        frame = frame.resize((960, round(frame.height*960/frame.width)), Image.Resampling.LANCZOS)
        sheet.paste(frame, (x, 158))
    png(comparison / "whole-scene.png", sheet)

    # Match subject size with measurements from the visible door and exposed material planes.
    rows = [
        ("Architecture", (287, 229, 696, 590), "mill-cutaway", (422, 176, 1026, 708),
         "Shingles, timber joints, limewash and grounded entrance"),
        ("Vegetation", (4, 29, 386, 391), "dense-woodland", (14, 25, 396, 387),
         "Bark, crown structure, leaf clusters and contact shadows"),
        ("Terrain and water", (686, 578, 1106, 960), "dense-woodland", (648, 245, 1068, 627),
         "Fractured stone, foliage seams and interrupted reflections"),
        ("Unfinished geography", (1100, 20, 1500, 358), "unfinished-rim", (84, 124, 484, 462),
         "Solid-to-erased edge, pencil guides and violet wash"),
    ]
    for title, reference_box, stem, candidate_box, description in rows:
        a = reference.crop(reference_box)
        b = Image.open(native / f"{stem}-75.png").convert("RGB").crop(candidate_box)
        # Review layout labels and panels are independent of both images.
        target_height = 410
        a = a.resize((round(a.width*target_height/a.height), target_height), Image.Resampling.LANCZOS)
        b = b.resize((round(b.width*target_height/b.height), target_height), Image.Resampling.LANCZOS)
        panel_width = max(a.width, b.width)
        sheet = Image.new("RGB", (panel_width*2 + 90, 596), PAPER)
        draw = ImageDraw.Draw(sheet)
        heading(draw, title, description)
        for index, (image, label) in enumerate([(a, "Owner illustration"), (b, "ART-03 · 75 px view")]):
            x = 30 + index*(panel_width+30)
            draw.text((x, 120), label, fill=INK, font=font(21, "segoeuib"))
            sheet.paste(image, (x, 155))
        png(comparison / f"{title.lower().replace(' ', '-')}.png", sheet)

    sheet = Image.new("RGB", (1590, 1496), PAPER)
    draw = ImageDraw.Draw(sheet)
    heading(draw, "Gameplay perspective", "Native 1920 × 1080 views · nominal 75 px Undying")
    for index, (stem, title) in enumerate(zip(STUDIES, TITLES)):
        x, y = 30 + (index%2)*780, 126 + (index//2)*455
        draw.text((x, y), title, fill=INK, font=font(24, "georgia"))
        frame = Image.open(native / f"{stem}-75.png").convert("RGB")
        sheet.paste(frame.resize((750, 422), Image.Resampling.LANCZOS), (x, y+30))
    png(output / "gameplay-previews.png", sheet)

    sheet = Image.new("RGB", (1972, 516), PAPER)
    draw = ImageDraw.Draw(sheet)
    heading(draw, "Tidal mill camera range", "The same registered Undying and the same scene across zoom settings")
    for index, nominal in enumerate((60, 75, 90)):
        x = 30 + index*648
        draw.text((x, 122), f"{nominal} px", fill=INK, font=font(21, "segoeuib"))
        frame = Image.open(native / f"mill-cutaway-{nominal}.png").convert("RGB")
        sheet.paste(frame.resize((616, 347), Image.Resampling.LANCZOS), (x, 154))
    png(output / "zoom-comparison.png", sheet)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reference", required=True, type=Path)
    parser.add_argument("--evidence", required=True, type=Path)
    args = parser.parse_args()
    worlds = json.loads((SOURCE / "geography.json").read_text(encoding="utf-8"))
    primary = Image.open(FIXTURE / "illustration/world-map.png").convert("RGBA")
    receipt = {key: validate_geography(world) for key, world in worlds.items()}
    if {world["starting_region"] for world in receipt.values()} != set(COLORS):
        raise ValueError("The seed studies must demonstrate all three starting regions")
    for key, world in worlds.items():
        base, overlay = map_plate(world, primary if key == "estuary" else None)
        merged = Image.alpha_composite(base, overlay)
        png(FIXTURE / "maps" / f"{key}.png", merged.convert("RGB"))
        if key == "estuary":
            ora(SOURCE / "world-map.ora", world["title"], base.size,
                [("Route and label overlay", overlay, (0, 0), True),
                 ("Illustrated geography", base, (0, 0), True)], merged)
    studies_master()
    survey(args.reference, args.evidence)
    receipt["owner_reference_sha256"] = file_hash(args.reference)
    claims = [*sorted((FIXTURE / "illustration").glob("*.png")), *sorted((FIXTURE / "maps").glob("*.png")),
              *sorted(SOURCE.glob("*.ora"))]
    receipt["source_sha256"] = {str(path.relative_to(FIXTURE)).replace("\\", "/"): file_hash(path)
                                for path in claims}
    (args.evidence / "review-checks.json").write_text(json.dumps(receipt, indent=2)+"\n", encoding="utf-8")


if __name__ == "__main__":
    main()
