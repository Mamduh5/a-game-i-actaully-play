"""Export the ART-04 composition, preserving raw painted plates and anchor registration."""

from hashlib import sha256
import json
from pathlib import Path
import shutil
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SOURCE = Path(__file__).resolve().parent
FIXTURE = SOURCE.parent
sys.path.insert(0, str(FIXTURE.parent / "art_03/source"))
from compose_review import ora

RAW = SOURCE / "originals"
ART = FIXTURE / "runtime"
PAPER = "#f7eee3"
FILTER = Image.Resampling.LANCZOS


def cutout(name):
    image = Image.open(RAW / f"{name}.png").convert("RGBA")
    # Remove only the near-zero generated matte fringe. Keep the original alpha master.
    image.putalpha(image.getchannel("A").point(lambda alpha: 0 if alpha < 12 else alpha))
    return image


def silhouette(image, alpha):
    layer = Image.new("RGBA", image.size, (74, 68, 58, 0))
    layer.putalpha(alpha)
    return layer


def workshop_shadow(workshop, footprint):
    shadow = Image.new("L", (workshop.width + 80, workshop.height + 84))
    draw = ImageDraw.Draw(shadow)
    draw.polygon([(x + 37, y + 48) for x, y in footprint], fill=74)
    draw.polygon(footprint, fill=96)
    return silhouette(shadow, shadow.filter(ImageFilter.GaussianBlur(20)))


def alder_shadow(tree, foot):
    # Project the actual crown silhouette toward the lower right across the ground plane.
    width = tree.width
    x, y = foot
    alpha = tree.getchannel("A").transform(
        (width + 550, 520), Image.Transform.AFFINE,
        (1, -1.57, 157, 0, -3.85, y + 385), Image.Resampling.BICUBIC,
    )
    alpha = alpha.filter(ImageFilter.GaussianBlur(13)).point(lambda value: value * 0.18)
    contact = Image.new("L", alpha.size)
    ImageDraw.Draw(contact).ellipse((x - 108, 70, x + 153, 151), fill=97)
    shadow = Image.new("RGBA", alpha.size, (75, 71, 55, 0))
    shadow.putalpha(ImageChops.lighter(alpha, contact.filter(ImageFilter.GaussianBlur(12))))
    return shadow


def bridge_detail():
    detail = Image.open(RAW / "bridge-bank-detail.png").convert("RGBA")
    width, height = detail.size

    def ramp(length, distance):
        values = []
        for index in range(length):
            t = min(index, length - index - 1, distance) / distance
            values.append(round(255 * t * t * (3 - 2 * t)))
        return values

    x_mask = Image.new("L", (width, 1))
    y_mask = Image.new("L", (1, height))
    x_mask.putdata(ramp(width, round(width * 0.14)))
    y_mask.putdata(ramp(height, round(height * 0.13)))
    detail.putalpha(ImageChops.multiply(x_mask.resize(detail.size), y_mask.resize(detail.size)))
    return detail


def assemble():
    ART.mkdir(exist_ok=True)
    layout = json.loads((FIXTURE / "layout.json").read_text(encoding="utf-8"))
    terrain_source = RAW / "terrain.png"
    terrain = Image.open(terrain_source).convert("RGBA")
    assert terrain.size == tuple(layout["terrain_size"])
    shutil.copyfile(terrain_source, ART / "terrain.png")

    workshop = cutout("workshop-cutaway")
    roof = cutout("workshop-roof")
    tree = cutout("alder")
    mill_layout = layout["workshop"]
    tree_layout = layout["alder"]
    mill_mask = Image.new("L", workshop.size)
    draw = ImageDraw.Draw(mill_mask)
    for polygon in mill_layout["front_mask"]:
        draw.polygon([tuple(point) for point in polygon], fill=255)
    foreground_wall = workshop.copy()
    foreground_wall.putalpha(ImageChops.multiply(workshop.getchannel("A"), mill_mask))

    # The foliage has a separate cover layer. The root contact never leaves the ground layer.
    root = tree.copy()
    root_alpha = tree.getchannel("A")
    split_at = tree_layout["root_split_y"]
    ImageDraw.Draw(root_alpha).rectangle((0, 0, tree.width, split_at - 1), fill=0)
    root.putalpha(root_alpha)
    canopy = tree.copy()
    canopy_alpha = tree.getchannel("A")
    ImageDraw.Draw(canopy_alpha).rectangle((0, split_at, tree.width, tree.height), fill=0)
    canopy.putalpha(canopy_alpha)

    placements = {}
    editor_layers = []

    def export(name, label, original, origin, scale, density):
        rect = original.getchannel("A").getbbox()
        if rect is None:
            raise ValueError(f"{name} has no art")
        cropped = original.crop(rect)
        exported = cropped.resize((round(cropped.width * density), round(cropped.height * density)), FILTER)
        exported.save(ART / f"{name}.png")
        position = [origin[i] + rect[i] * scale for i in range(2)]
        size = [cropped.width * scale, cropped.height * scale]
        placements[name] = {"position": position, "size": size, "crop_source_px": rect}
        editor = cropped.resize(tuple(round(dimension * 2) for dimension in size), FILTER)
        editor_layers.append((label, editor, tuple(round(coord * 2) for coord in position), True))

    origin = mill_layout["origin"]
    scale = mill_layout["scale"]
    shift = mill_layout["roof_shift"]
    roof_origin = [origin[i] + shift[i] * scale for i in range(2)]
    tree_scale = tree_layout["scale"]
    tree_origin = [foot - source * tree_scale for foot, source in zip(tree_layout["foot"], tree_layout["source_foot"])]

    export("workshop-roof", "Workshop roof · removable", roof, roof_origin, scale, 0.59)
    export("alder-canopy", "Alder crown and upper trunk · foreground", canopy, tree_origin, tree_scale, 0.60)
    export("alder-roots", "Alder roots and planted trunk", root, tree_origin, tree_scale, 0.60)
    export("workshop-front", "Workshop cutaway walls · foreground mask", foreground_wall, origin, scale, 0.59)
    export("workshop-cutaway", "Workshop walls and interior floor", workshop, origin, scale, 0.59)
    export("alder-shadow", "Alder cast shadow", alder_shadow(tree, tree_layout["source_foot"]),
           [tree_origin[0], tree_layout["foot"][1] - 100 * tree_scale], tree_scale, 0.53)
    export("workshop-shadow", "Workshop contact shadow", workshop_shadow(workshop, mill_layout["footprint"]),
           origin, scale, 0.53)
    crossing = bridge_detail()
    bridge_x, bridge_y, bridge_width, bridge_height = layout["bridge_detail_region"]
    assert crossing.width * bridge_height == crossing.height * bridge_width
    export("bridge-bank-detail", "Bridge, banks and arch graphite detail", crossing, (bridge_x, bridge_y),
           bridge_width / crossing.width, 1.0)

    size = (terrain.width * 2, terrain.height * 2)
    editor_terrain = terrain.resize(size, FILTER)
    editor_layers.append(("Continuous meadow, road, water and painted bank", editor_terrain, (0, 0), True))
    merged = Image.new("RGBA", size, PAPER)
    for _, image, anchor, _ in reversed(editor_layers):
        merged.alpha_composite(image, dest=anchor)
    ora(SOURCE / "mill-bend.ora", "Mill bend environment composition", size, editor_layers, merged)
    (ART / "placements.json").write_text(json.dumps(placements, indent=2) + "\n", encoding="utf-8")
    sources = {path.name: sha256(path.read_bytes()).hexdigest() for path in sorted(RAW.glob("*.png"))}
    (SOURCE / "originals.sha256").write_text(
        "".join(f"{digest}  originals/{name}\n" for name, digest in sources.items()), encoding="ascii"
    )


if __name__ == "__main__":
    assemble()
