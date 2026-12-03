"""Register the illustrated poses and publish the ART-01 review artwork.

Run with Python and Pillow. The source OpenRaster is editable in Krita.
The compiler reads its original PNG layers by their stable names.
"""

import argparse
import io
import json
import math
import os
from pathlib import Path
import xml.etree.ElementTree as ET
import zipfile

from PIL import Image, ImageDraw, ImageFilter, ImageFont


SOURCE = Path(__file__).resolve().parent
RUNTIME = SOURCE.parent / "runtime"
RES = "res://dev/fixtures/art_01/runtime/"
MASTER = SOURCE / "perfect-vessel.ora"
PLATES = {
    "master": "Pristine body",
    "turn": "Front, profile and rear turnaround",
    "portrait": "Face and collar study",
    "front_walk": "Front oblique pose sheet",
    "profile_walk": "Profile pose sheet",
    "rear_walk": "Rear oblique pose sheet",
    "opposites": "Revised opposite contacts",
    "passings": "Second passing drawings",
    "open": "Life Harvest open reference",
    "vessel": "Siphon Pulse storyboard",
    "pigment": "Intake pigment and vessel fragment",
}
PORTS = {
    "sternum": ((490, 244, 576, 416), (536, 331),
                [(494, 253), (532, 268), (562, 249), (567, 267), (567, 341),
                 (553, 412), (537, 383), (521, 311), (504, 277)]),
    "left_arm": ((291, 606, 345, 720), (318, 663),
                 [(300, 616), (338, 610), (335, 651), (325, 710), (311, 713), (303, 674)]),
    "right_arm": ((662, 599, 718, 701), (689, 649),
                  [(665, 603), (698, 603), (703, 636), (713, 684), (704, 698), (687, 673)]),
}
ALPHA_CURVE = [0 if value < 8 else min(255, round((value - 7) * 255 / 245)) for value in range(256)]
PAPER = "#f4f0e7"
INK = "#302a28"
MUTED = "#5d5146"
RULE = "#c6b9a6"
GOLD = "#75603f"


def png(image):
    output = io.BytesIO()
    image.save(output, format="PNG", compress_level=9)
    return output.getvalue()


def decoded(data):
    with Image.open(io.BytesIO(data)) as image:
        return image.convert("RGBA")


def clean_edges(image):
    image = image.copy()
    image.putalpha(image.getchannel("A").point(ALPHA_CURVE))
    return image


def ink_bounds(image):
    return image.getchannel("A").point(lambda a: 255 if a >= 24 else 0).getbbox()


def patch_from_open(image, item):
    bounds, center, edge = item
    cropped = image.crop(bounds)
    mask = Image.new("L", cropped.size)
    x, y = bounds[:2]
    ImageDraw.Draw(mask).polygon([(px - x, py - y) for px, py in edge], fill=255)
    cropped.putalpha(mask.filter(ImageFilter.GaussianBlur(2.5)))
    return cropped, (center[0] - x, center[1] - y)


def open_raster(size, name, layers, merged):
    """Layers are ordered from top to bottom. Source PNG bytes can pass through intact."""
    root = ET.Element("image", w=str(size[0]), h=str(size[1]), name=name, version="0.0.3")
    stack = ET.SubElement(root, "stack")
    output = io.BytesIO()
    with zipfile.ZipFile(output, "w") as archive:
        archive.writestr("mimetype", "image/openraster")
        for i, (label, content, (x, y), visible) in enumerate(layers):
            path = f"data/layer{i:02}.png"
            archive.writestr(path, content if isinstance(content, bytes) else png(content))
            ET.SubElement(stack, "layer", name=label, x=str(x), y=str(y), src=path,
                          opacity="1.0", visibility="visible" if visible else "hidden",
                          **{"composite-op": "svg:src-over"})
        archive.writestr("stack.xml", ET.tostring(root, encoding="utf-8", xml_declaration=True))
        archive.writestr("mergedimage.png", png(merged))
        thumb = merged.copy()
        thumb.thumbnail((256, 256), Image.Resampling.LANCZOS)
        archive.writestr("Thumbnails/thumbnail.png", png(thumb))
    return output.getvalue()


def pack_master(source_map):
    data = {key: Path(source_map[key]).read_bytes() for key in PLATES}
    copies = {key: decoded(value) for key, value in data.items()}
    size = tuple(max(im.size[axis] for im in copies.values()) for axis in (0, 1))
    canvas = Image.new("RGBA", size)
    canvas.alpha_composite(copies["master"])
    layers = []
    for name, item in PORTS.items():
        patch, _ = patch_from_open(copies["open"], item)
        layers.append((f"Open {name}", patch, item[0][:2], False))
    layers.extend((label, data[key], (0, 0), key == "master") for key, label in PLATES.items())
    MASTER.write_bytes(open_raster(size, "The Undying — original studies", layers, canvas))


def read_master():
    with zipfile.ZipFile(MASTER) as archive:
        items = {layer.attrib["name"]: layer.attrib["src"]
                 for layer in ET.fromstring(archive.read("stack.xml")).findall(".//layer")}
        plates = {key: clean_edges(decoded(archive.read(items[label]))) for key, label in PLATES.items()}
        patches = {}
        for name, (bounds, center, _) in PORTS.items():
            layer = decoded(archive.read(items[f"Open {name}"]))
            patches[name] = (layer, (center[0] - bounds[0], center[1] - bounds[1]))
    return plates, patches


def cell_box(plate, cell, columns, rows):
    w, h = plate.size
    col, row = cell % columns, cell // columns
    return (col * w // columns, row * h // rows, (col + 1) * w // columns, (row + 1) * h // rows)


def registered_pose(plate, pose, size, foot):
    if "cell" in pose:
        halves = pose["plate"] in ("opposites", "passings")
        box = cell_box(plate, pose["cell"], 2, 1 if halves else 2)
    else:
        box = (0, 0, *plate.size)
    cutout = plate.crop(box)
    bounds = ink_bounds(cutout)
    if bounds is None:
        raise ValueError(pose)
    # Leave the soft edge intact while dropping isolated near-zero-alpha pixels outside it.
    bounds = (max(0, bounds[0] - 4), max(0, bounds[1] - 4),
              min(cutout.width, bounds[2] + 4), min(cutout.height, bounds[3] + 4))
    cutout = cutout.crop(bounds)
    ratio = pose["ratio"]

    def pixel(xy):
        return tuple(int(round(at + (coordinate - original) * ratio))
                     for at, coordinate, original in zip(foot, xy, pose["ground"]))

    def scaled(image, ratio):
        return image.resize(tuple(round(value * ratio) for value in image.size), Image.Resampling.LANCZOS)

    pose_layer = Image.new("RGBA", size)
    top_left = pixel((box[0] + bounds[0], box[1] + bounds[1]))
    cutout = scaled(cutout, ratio)
    if min(top_left) < 0 or any(a + b > c for a, b, c in zip(top_left, cutout.size, size)):
        raise ValueError(f"Frame clips the registered drawing: {pose}")
    pose_layer.alpha_composite(cutout, top_left)
    return pose_layer, pixel


def ability_patch(patch, authored_center, ratio, clockwise, position):
    # Rotate around the anatomical center on an otherwise empty square.
    side = 2 * max(patch.size)
    padded = Image.new("RGBA", (side, side))
    padded.alpha_composite(patch, (side // 2 - authored_center[0], side // 2 - authored_center[1]))
    padded = padded.rotate(-clockwise, resample=Image.Resampling.BICUBIC)
    side = round(side * ratio)
    placed = padded.resize((side, side), Image.Resampling.LANCZOS)
    return placed, (position[0] - side // 2, position[1] - side // 2)


def frames_resource(views, size, foot, pixels_per_unit, durations, sockets):
    w, h = size
    regions = []
    clips = []
    for row, view in enumerate(views):
        for col in range(5):
            regions.append(f'''[sub_resource type="AtlasTexture" id="{view}_{col}"]
atlas = ExtResource("2")
region = Rect2({col * w}, {row * h}, {w}, {h})
filter_clip = true
''')
        for clip, cells, timing in (("idle", (0,), (1000,)), ("walk", range(1, 5), durations)):
            references = ", ".join(f'{{"duration": {float(ms):.1f}, "texture": SubResource("{view}_{col}")}}'
                                   for col, ms in zip(cells, timing, strict=True))
            clips.append(f'{{"frames": [{references}], "loop": true, "name": &"{clip}_{view}", "speed": 1000.0}}')
    sock = ", ".join(f'&"{key}": Vector2({xy[0]}, {xy[1]})'
                     for key, xy in sockets.items() if key != "intakes")
    return f'''[gd_resource type="Resource" script_class="VisualAsset" format=3]

[ext_resource type="Script" path="res://src/presentation/visual_asset.gd" id="1"]
[ext_resource type="Texture2D" path="{RES}body.png" id="2"]

{chr(10).join(regions)}
[sub_resource type="SpriteFrames" id="Frames"]
animations = [{(',' + chr(10)).join(clips)}]

[resource]
script = ExtResource("1")
visual_id = &"H01.perfect_vessel"
frames = SubResource("Frames")
frame_size = Vector2i({w}, {h})
foot_pixel = Vector2({foot[0]}, {foot[1]})
pixels_per_unit = {float(pixels_per_unit)}
facing = 1
sockets = {{{sock}}}
layer = 1
'''.encode()


def build_runtime(plates, patches, registration):
    units = registration["units"]
    size, foot, density = tuple(units["frame"]), tuple(units["foot"]), units["pixels_per_unit"]
    views = registration["views"]
    sheet_size = (size[0] * 5, size[1] * len(views))
    body = Image.new("RGBA", sheet_size)
    harvest = Image.new("RGBA", sheet_size)
    frame_poses = {}

    def logical(point):
        return [round((coordinate - zero) / density, 3) for coordinate, zero in zip(point, foot)]

    for row, (view, poses) in enumerate(views.items()):
        frame_poses[view] = []
        for col, pose in enumerate(poses):
            figure, to_pixel = registered_pose(plates[pose["plate"]], pose, size, foot)
            offset = (col * size[0], row * size[1])
            body.alpha_composite(figure, offset)
            openings = Image.new("RGBA", size)
            intakes = []
            for name, x, y, angle in pose["ports"]:
                center = to_pixel((x, y))
                patch, anchor = patches[name]
                stamp, placement = ability_patch(patch, anchor, 0.179, angle, center)
                openings.alpha_composite(stamp, placement)
                intakes.append(logical(center))
            harvest.alpha_composite(openings, offset)
            sockets = {"weapon_near": logical(to_pixel(pose["grip"])), "intakes": intakes}
            if "offhand" in pose:
                sockets["weapon_far"] = logical(to_pixel(pose["offhand"]))
            frame_poses[view].append(sockets)
    durations = registration["walk_durations_ms"]
    pigment = plates["pigment"]
    finishes = {}
    for index, name in enumerate(("intake", "fragment")):
        ink = pigment.crop(cell_box(pigment, index, 2, 1))
        ink = ink.crop(ink_bounds(ink))
        ink.thumbnail((128, 76), Image.Resampling.LANCZOS)
        finishes[RUNTIME / f"{name}.png"] = png(ink)
    return {
        RUNTIME / "body.png": png(body),
        RUNTIME / "harvest.png": png(harvest),
        RUNTIME / "perfect_vessel.tres": frames_resource(views, size, foot, density, durations,
                                                       frame_poses["front"][0]),
        RUNTIME / "poses.json": (json.dumps(frame_poses, indent=2) + "\n").encode(),
        **finishes,
    }


def build_concept(plates):
    size = (2680, 1996)
    paper = Image.new("RGBA", size, PAPER)
    marks = Image.new("RGBA", size)
    draw = ImageDraw.Draw(marks)
    art = []
    font_home = Path(os.environ["WINDIR"]) / "Fonts"

    def label(x, y, text, size, font="segoeui", color=INK, anchor=None):
        face = ImageFont.truetype(font_home / f"{font}.ttf", size)
        draw.text((x, y), text, font=face, fill=color, anchor=anchor)

    def fitted(name, image, rect, at_bottom=False, trim=True):
        if trim:
            image = image.crop(ink_bounds(image))
        x, y, w, h = rect
        factor = min(w / image.width, h / image.height)
        shape = tuple(round(i * factor) for i in image.size)
        align = (x + (w - shape[0]) // 2, y + (h - shape[1]) // (1 if at_bottom else 2))
        art.append((name, image.resize(shape, Image.Resampling.LANCZOS), align, True))

    label(94, 55, "ART-01  /  CHARACTER DESIGN", 25, "segoeuib", GOLD)
    label(92, 95, "The Undying", 98, "georgia")
    label(2586, 143, "PERFECT VESSEL", 34, "segoeuib", INK, "ra")
    draw.line((94, 232, 2586, 232), RULE, 2)
    draw.line((660, 275, 660, 1196), RULE, 2)
    draw.line((1743, 275, 1743, 1196), RULE, 2)

    fitted("Oblique key art", plates["master"], (116, 286, 504, 862), at_bottom=True)
    label(370, 1164, "OBLIQUE GAMEPLAY VIEW", 24, "segoeuib", color=MUTED, anchor="ma")
    for i, (title, box) in enumerate((
        ("Front", (159, 0, 555, 1024)),
        ("Profile", (602, 0, 919, 1024)),
        ("Rear", (978, 0, 1388, 1024)),
    )):
        x = 684 + i * 350
        fitted(title, plates["turn"].crop(box), (x, 302, 346, 846), at_bottom=True)
        label(x + 173, 1163, title, 30, "georgia", anchor="ma")

    fitted("Portrait", plates["portrait"], (1770, 270, 802, 654))
    label(1782, 918, "Face, throat seam and structured collar", 26, color=MUTED)
    for i, (title, box) in enumerate((
        ("Woven ivory", (386, 480, 578, 637)),
        ("Graphite cuff lining", (278, 548, 360, 615)),
        ("Pale-gold clasps", (510, 499, 609, 581)),
    )):
        x = 1782 + i * 267
        fitted(title, plates["master"].crop(box), (x, 961, 230, 168), trim=False)
        label(x + 115, 1158, title, 24, color=MUTED, anchor="ma")

    draw.line((94, 1230, 2586, 1230), RULE, 2)
    draw.line((1018, 1262, 1018, 1912), RULE, 2)
    label(94, 1260, "Life Harvest", 59, "georgia")
    label(95, 1343, "Anatomical valves open and draw essence inward.", 29, color=MUTED)
    for i, (plate, title) in enumerate((("master", "Sealed"), ("open", "Intake open"))):
        x = 94 + i * 464
        fitted(title, plates[plate].crop((275, 169, 737, 828)), (x, 1400, 422, 463), trim=False)
        label(x + 211, 1880, title, 28, "segoeuib", color=MUTED, anchor="ma")

    label(1064, 1260, "Siphon Pulse", 59, "georgia")
    label(1066, 1343, "A second body closes around the original, then peels away.", 29, color=MUTED)
    fitted("Outer vessel storyboard", plates["vessel"], (1064, 1399, 1510, 472))
    for i, title in enumerate(("Formation", "Living sheath", "Shedding")):
        label(1435 + i * 382, 1880, title, 28, "segoeuib", color=MUTED, anchor="ma")
    draw.line((94, 1935, 2586, 1935), RULE, 2)
    label(94, 1947, "Graphite, restrained wash and pale-gold fittings", 23, color=MUTED)

    for _, image, xy, _ in art:
        paper.alpha_composite(image, xy)
    paper.alpha_composite(marks)
    layers = [("Type and rules", marks, (0, 0), True), *reversed(art),
              ("Light paper", Image.new("RGBA", size, PAPER), (0, 0), True)]
    return paper, layers


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--pack-sources", type=Path, help="Rebuild the editable master from a map of original PNGs.")
    args.add_argument("--check", action="store_true", help="Check the derived runtime assets byte for byte.")
    parses = args.parse_args()
    if parses.pack_sources:
        pack_master(json.loads(parses.pack_sources.read_text(encoding="utf-8-sig")))
    plates, patches = read_master()
    registration = json.loads((SOURCE / "pose-register.json").read_text(encoding="utf-8"))
    runtime = build_runtime(plates, patches, registration)
    if parses.check:
        for path, data in runtime.items():
            if not path.is_file() or path.read_bytes() != data:
                raise SystemExit(f"Derived asset differs: {path.name}")
        print(f"ART-01: {len(runtime)} reproducible runtime exports")
        return
    RUNTIME.mkdir(exist_ok=True)
    for path, data in runtime.items():
        path.write_bytes(data)
    sheet, layers = build_concept(plates)
    (SOURCE / "perfect-vessel-concept.png").write_bytes(png(sheet.convert("RGB")))
    (SOURCE / "concept-layout.ora").write_bytes(open_raster(sheet.size, "Perfect Vessel design", layers, sheet))
    master = plates["master"]
    a, b, c, d = ink_bounds(master)
    (SOURCE / "perfect-vessel-key-art.png").write_bytes(png(master.crop((a - 12, max(0, b - 12), c + 12, d + 12))))


if __name__ == "__main__":
    main()
