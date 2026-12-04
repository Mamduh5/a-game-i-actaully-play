# Kite Weir artwork masters

Open the five OpenRaster files in Krita. The originals in `plates/` retain the full-resolution PNGs returned by the built-in image generator. `provenance.json` carries the text-only prompts. Bank props, rock forms, pigment samples and the weir sail have independent registered layers. Individual generated drawings are raster layers with baked pencil and pigment.

`build_art.py` packages the initial crop, registration and matte decisions from the original plates. It uses the installed Python and Pillow. Edit the OpenRaster master in Krita and export matching PNGs to `../art/` when changing the final drawing. Preserve the published dimensions and foot pivots in `../site.gd` when replacing a crop.

The bridge slabs, watercourse, elevation field, construction marks and footprints are defined in metres in `../site.gd`. The evidence glTF includes the scene's base terrain, paving and channel geometry for direct DCC editing. The Godot materials and shot-specific cutout assembly remain in the fixture source.
