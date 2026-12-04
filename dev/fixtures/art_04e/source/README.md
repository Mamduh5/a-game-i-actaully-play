# Root Vault artwork and geometry

[Authored sculpts and terrain](root-vault.json) · [Editable bark](wood.ora) · [Editable soil, paper, moss and schist](earth.ora) · [Editable understory](plants.ora) · [Original sheets and exact prompts](provenance.json)

The three OpenRaster files retain one named layer per source swatch or cutout. The bark and terrain use square sections from the plates so the pressure marks keep their proportions. The game textures keep directional grain and alpha where each material needs them. The approved [Root Vault illustration](../../art_03r_environments/root-vault.png) supplied the art direction for the built-in ImageGen plates. The branch and fungus artwork comes from the retained ART-04D masters.

Each sculpt has its own editable cross-sections. A section is `[x, y, z, lateral radius, depth radius]` in metres. X and Z are offsets from the anchor. Y follows the terrain at each section when `ground` is true, and otherwise uses the anchor elevation. `marks` controls fluting and `join` controls how far a root blends into its neighbors. `notches` subtract elliptical scars. `contacts` are independently authored planar disks `[x, z, radius]` for the existing swept player movement. Check them at the visible root face.

The bake records the same height samples for the sculpt datum, rendered ground and travel. Inspect the width of each root's attachment before changing pigment. Use growth direction on wood, grain and contact masks on the terrain, and transparent planes for thin fronds. Keep the close, middle and distant silhouettes distinct as the camera moves.

```powershell
python -B dev/fixtures/art_04e/source/sculpt.py
python -B dev/fixtures/art_04e/source/derive.py
```

The commands update the four [glTF sculpts and the relief table](../runtime) and the 12 [game textures](../art). Append `--check` to each command to compare rebuilt bytes. Asset derivation uses Pillow and the existing OpenRaster layer format.
