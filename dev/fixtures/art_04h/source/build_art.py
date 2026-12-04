"""Register original raster plates and save crop products and OpenRaster masters."""
from io import BytesIO
from pathlib import Path
from xml.etree import ElementTree as XML
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile

from PIL import Image, ImageChops, ImageDraw

SOURCE = Path(__file__).resolve().parent
ART = SOURCE.parent / "art"
PLATES = SOURCE / "plates"
ART.mkdir(exist_ok=True)


def png(image):
    with BytesIO() as stream:
        image.save(stream, format="PNG", optimize=True)
        return stream.getvalue()


def load(name):
    return Image.open(PLATES / f"{name}.png").convert("RGBA")


def cutout(image):
    # Remove the low-opacity halo in the original matte. Keep subpixel edge coverage.
    image = image.copy()
    image.putalpha(image.getchannel("A").point(
        [max(0, min(255, round((alpha - 82) * 255 / 143))) for alpha in range(256)]
    ))
    return image


def packed(image, max_side=768):
    box = image.getbbox(alpha_only=True)
    piece = image.crop(box)
    piece.thumbnail((max_side, max_side), Image.Resampling.LANCZOS)
    return piece, box[:2]


def save(name, image):
    (ART / f"{name}.png").write_bytes(png(image))


def master(name, size, layers):
    # OpenRaster lists topmost layers first. Coordinates retain sheet registration.
    root = XML.Element("image", version="0.0.3", w=str(size[0]), h=str(size[1]), name=name)
    stack = XML.SubElement(root, "stack")
    merged = Image.new("RGBA", size)
    with ZipFile(SOURCE / f"{name}.ora", "w", compression=ZIP_DEFLATED) as document:
        document.writestr("mimetype", "image/openraster", compress_type=ZIP_STORED)
        for index, (label, layer, xy) in enumerate(layers):
            location = f"data/layer{index:02}.png"
            document.writestr(location, png(layer))
            XML.SubElement(stack, "layer", {"name": label, "src": location, "opacity": "1.0",
                "visibility": "visible", "composite-op": "svg:src-over", "x": str(xy[0]), "y": str(xy[1])})
        for label, layer, xy in reversed(layers):
            merged.alpha_composite(layer, xy)
        document.writestr("stack.xml", XML.tostring(root, encoding="utf-8"))
        document.writestr("mergedimage.png", png(merged))
        merged.thumbnail((256, 256), Image.Resampling.LANCZOS)
        document.writestr("Thumbnails/thumbnail.png", png(merged))


def sheet(name, boxes):
    original = cutout(load(name))
    layers = []
    for label, box in boxes.items():
        full = original.crop(box)
        piece, xy = packed(full, 2048)
        layers.append((label, piece, (xy[0] + box[0], xy[1] + box[1])))
        save(label, packed(full)[0])
    master(name, original.size, layers)


def weir():
    original = cutout(load("weir"))
    sail_mask = Image.new("L", original.size)
    ImageDraw.Draw(sail_mask).polygon(
        [(255, 384), (392, 320), (1126, 575), (1160, 598), (500, 686), (520, 566)], fill=255
    )
    sail = original.copy()
    sail.putalpha(ImageChops.multiply(original.getchannel("A"), sail_mask))
    rib = original.copy()
    rib.putalpha(ImageChops.multiply(original.getchannel("A"), ImageChops.invert(sail_mask)))
    save("weir_frame", rib)
    save("weir_sail", sail)
    master("weir", original.size, [("Prussian blue sail", sail, (0, 0)), ("Piers, cords and ribs", rib, (0, 0))])


def pigments():
    original = load("pigment")
    layers = []
    for index, label in enumerate(("paper", "silt", "slate", "watercolor")):
        x = (index % 2) * 627 + 3
        y = (index // 2) * 627 + 3
        piece = original.crop((x, y, x + 621, y + 621))
        layers.append((label, piece, (x, y)))
        # Wrap mirrored quadrants as samples used on geometry. No baked spatial perspective.
        tiled = Image.new("RGB", (1024, 1024))
        tile = piece.resize((512, 512), Image.Resampling.LANCZOS).convert("RGB")
        tiled.paste(tile, (0, 0))
        tiled.paste(tile.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (512, 0))
        tiled.paste(tile.transpose(Image.Transpose.FLIP_TOP_BOTTOM), (0, 512))
        tiled.paste(tile.transpose(Image.Transpose.ROTATE_180), (512, 512))
        save(label, tiled)
    master("pigment", original.size, layers)


if __name__ == "__main__":
    weir()
    pigments()
    sheet("bank", {
        "bank_slate": (0, 0, 543, 509),
        "wind_post": (600, 0, 1003, 510),
        "reed": (1036, 0, 1475, 516),
        "salt_tree": (0, 520, 512, 1024),
        "gauge": (511, 539, 1007, 990),
        "straw": (1010, 531, 1536, 1024),
    })
    sheet("rock", {
        "shelf": (0, 0, 887, 724),
        "fork": (897, 0, 1295, 724),
        "fins": (1295, 0, 2172, 724),
    })
    watcher = cutout(load("watcher"))
    save("watcher", packed(watcher)[0])
    master("watcher", watcher.size, [("Ink and pigment", watcher, (0, 0))])
