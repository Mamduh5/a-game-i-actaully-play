# Root Vault source artwork and geometry

[Oak paintovers](hero.ora) · [Terrain media](terrain.ora) · [Plants and litter](botany.ora) · [Editable terrain, root sections and contacts](root-vault.json) · [Original artwork and exact prompts](provenance.json)

OpenRaster contains separate named artwork layers. The built-in ImageGen originals are retained under [plates](plates). The oak layers occupy four numbered slots in reading order. Each sculpt component assigns one slot with `coat` and its influence with `paint`. The mesh keeps fine bark grain in its first UV set and the component's whole length in its second. Keep the fine engraving when repainting the larger splits, stains and moss channels.

The [rebuild script](sculpt.py) accepts the named cross-sections in metres. Each row is `[x, y, z, width radius, depth radius]`. X and Z are relative to the form anchor. With `ground` enabled, the section's Y follows the sampled surface. Use `blade` to make a tapered asymmetric ridge, `marks` for deeper flutes, `join` for the attachment and `notches` for internal hollows. Check the silhouette at the gameplay zoom before committing pigment. Use the baked [glTF meshes](../runtime) for a conventional sculpt or retopology handoff.

The editable terrain source includes the main profile, secondary route, banks, canopy cover and collision footprints. Two hero oaks use the distinct anatomy and paint slots. Supporting snags, ledges and reused ART-04E tree and schist forms share the ground datum. Small painted plants and litter give the soil an edge and close cover. Graphics presets use the same source geometry and contacts.

```powershell
python -B dev/fixtures/art_04f/source/sculpt.py
python -B dev/fixtures/art_04f/source/derive.py
```

Use `--check` to compare rebuilt assets byte for byte. The assembly uses the existing welded-surface and OpenRaster tools plus Pillow.
