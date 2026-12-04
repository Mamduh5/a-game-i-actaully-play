# ART-04D artwork

The Ash Causeway is the Forgotten Lands reference. Primeval Wilds and Runic Expanse use the approved Root Vault and Counterweight Hall studies. The location is built from a metre-scale surface and individual assets in Godot. The reference image is a review target.

- [Ash Causeway reference](references/ash-causeway.png)
- [Original generation instructions and selected outputs](provenance.json)
- [Soil and surface pigments](soils.ora) · [Forest floor and canopy](ground.ora) · [Ancient buttresses](forest.ora)
- [Foundry materials](foundry.ora) · [Dry species and fragments](dry.ora)

The OpenRaster masters each hold a named, independently editable layer for every swatch or cutout. Keep the names and cell registration when repainting. With Pillow available, run `python -B dev/fixtures/art_04d/source/derive.py` to refresh the 26 game textures. Use `--check` to compare rebuilt bytes to the fixture. Opaque samples receive a cropped, wrapped overlap at the tile boundary. Transparent samples retain their alpha, the full fluted trunk top and an eight-pixel margin where available. Filters, coverage and the registered ground profile are set in the Godot fixture.

The original sheets live under [plates](plates). The masters and reference are development artwork outside the Godot import graph.
