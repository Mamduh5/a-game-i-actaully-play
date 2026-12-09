# Undying silhouette exploration source

Open the folder for the concept and family you want to inspect. Each contains the following files.

- `original.png` is the original transparent ImageGen sheet, retained byte for byte.
- `study.ora` opens in Krita or another application that supports OpenRaster. It contains separately movable and paintable full-resolution layers for front, rear, gameplay oblique, combat, Life Harvest, and the two protections together. Each layer is a flattened painting of its view.
- `prompt.txt` is the exact text sent to ImageGen. `provenance.json` records the original and prompt SHA-256, tool, source image when used, and generation filename. The seed and model revision are unavailable from the built-in tool.

The Studio uses a region of each original PNG and measures the visible painted region for the size control. `build.py` registers the six alpha bounds and packages the views into OpenRaster without reshaping the drawings. Run the following from the checkout with Python and Pillow.

```powershell
python -B dev/art_studio/candidates/undying_silhouettes/build.py --check
```

For an authorized revision, rebuild the master with the same command without `--check`, import the sources with the pinned Godot project importer, and commit the art before binding it. Run `build.py --bind <full-source-commit>` to write the Studio registry and check source against Git and the LFS master OIDs. Preserve any earlier revision that received feedback when adding a later candidate.

[Art Studio operating guide](../../../../docs/ART_STUDIO.md)
