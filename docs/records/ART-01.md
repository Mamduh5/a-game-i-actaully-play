# ART-01 — Awaiting Owner Artistic Review

The Undying, **Perfect Vessel**, is the first character-art review on `art/v.01`. Codex is the writer. The artwork and preview candidate is `bf015e107139b95a9329c4cdcbd3c7ab4ffab6a5`, based on `d585ad2ab0b2bd5ca01d9537ce14430dfb463bc7`.

## Review materials

- [Concept sheet](../../dev/fixtures/art_01/source/perfect-vessel-concept.png) with the oblique figure, orthographic turnaround, portrait, costume details and both transformations.
- [Transparent key art](../../dev/fixtures/art_01/source/perfect-vessel-key-art.png) and [editable character master](../../dev/fixtures/art_01/source/perfect-vessel.ora). The master has eleven original PNG plates and three independently editable intake openings. The [editable concept layout](../../dev/fixtures/art_01/source/concept-layout.ora) retains the placed studies, type, rules and paper as layers. The two OpenRaster documents use Git LFS.
- [Native recording](../../.qa-evidence/ART-01/writer/perfect-vessel-preview.mp4) and [Godot preview scene](../../dev/fixtures/art_01/art_preview.tscn). The recording shows the encounter-scale actor and a synchronized close view.
- [Pose registration](../../dev/fixtures/art_01/source/pose-register.json), [VisualAsset and SpriteFrames](../../dev/fixtures/art_01/runtime/perfect_vessel.tres), [body atlas](../../dev/fixtures/art_01/runtime/body.png), [intake opening atlas](../../dev/fixtures/art_01/runtime/harvest.png), [intake pigment](../../dev/fixtures/art_01/runtime/intake.png), [discarded-vessel fragment](../../dev/fixtures/art_01/runtime/fragment.png) and [per-frame sockets](../../dev/fixtures/art_01/runtime/poses.json). The appearance timelines live in [the preview actor](../../dev/fixtures/art_01/preview_actor.gd) and [surface shader](../../dev/fixtures/art_01/vessel_surface.gdshader).
- [Generation prompts and references](../../dev/fixtures/art_01/source/PROMPTS.md). Source plates came from the built-in ChatGPT Images tool for the owner's original character brief. Pillow 12.3.0 handled offline registration, compositing and export. OpenRaster verification covered layer and archive integrity. The checked workstation locations yielded no executable for Krita, Aseprite or ImageMagick.

## Artistic choices

The ivory tailoring, graphite lining and dark high waist use small pale-gold tabs and narrow split tails. Long ink-dark locks frame the cheek and collar, with a heavy fall down the back. The muted skin seams branch like stylus marks at the sternum and forearms. During intake, the marks open over charcoal cartilage shutters while small olive-gold pigment strokes converge inward. The resealed body and the quiet gold traces near the feet convey the persistent Harvest layer.

Siphon's second body uses a nacre and sage wash over the same painted figure. Its separate face and hair remain visible during emergence, then double contours settle over the coat and jaw. The outer material peels in two curved pieces with ivory flakes. The original body is visible throughout shedding. The temporary-protection cue follows the living sheath, and the release animation represents residue after the temporary layer has ended.

The preview uses front-oblique, profile and rear-oblique sources with reflected left facings. Each view has four distinct stride drawings over 490 ms with delayed motion through hair and cloth. Idle uses a registered standing drawing, breathing and subtle motion at the hair and coat edges. The pose and effect atlases share 272 × 336 texel cells, foot pixel (136, 294) and 8 texels per logical unit. At the production solo encounter's 1.9× stage scale the front crown-to-sole height is about 65 pixels. The marker uses a 12-unit footprint reference and a separate near-hand socket. [Solo encounter reference](../../src/app/solo_starter_run.gd#L228) · [WP15 asset contract](WP15.md)

## Ability boundary

Life Harvest follows the existing qualifying personal elimination rule. Siphon Pulse uses eligible hostile HP damage to grant a separate temporary layer. Strongest replacement, absorption order and decay belong to combat authority. The art fixture samples a qualifying kill, repeated credited kills, an empty pulse outcome and a pulse outcome with a synthetic 24-point award. It can show natural expiration or an early release at the owner's command. The applied and expired states are fixture observations. [H01 and C01 tuning](../GDS.md#catalog-h01) · [Barrier rules](../GDS.md#43-barrier-absorption-priority)

The present encounter projection sums the barrier pools into one quantity. A normal-play integration needs authoritative source-level award and lifecycle events to distinguish these two visuals reliably. ART-01 is isolated under the development fixture path. The Windows Player export preset excludes `dev/*`. [Current barrier projection](../../src/run/starter_encounter.gd#L868) · [Export presets](../../export_presets.cfg)

## Open the preview

Run `dev/fixtures/art_01/art_preview.tscn` as the current scene in the Godot editor, or launch it from the repository with the pinned console executable.

```powershell
$Engine = 'D:\Tools\Godot\4.7-stable\Godot_v4.7-stable_win64_console.exe'
& $Engine --path $PWD.Path 'res://dev/fixtures/art_01/art_preview.tscn'
```

Use WASD or the arrow keys to move. Press H for a credited Life Harvest sample, J for a successful Siphon sample, M for a miss, K to end the temporary layer, F to inspect the socket, L to toggle the paper value and Space to replay the demonstration.

## Native and asset verification

The exact committed candidate was extracted into managed scratch. The two OpenRaster objects matched their Git LFS identities. The repository's two-step cold import succeeded with Godot `4.7.stable.official.5b4e0cb0f`. Six derived files reproduced byte for byte. All fifteen RGBA body cells and fifteen intake cells had content and clear margins. Every near-hand socket landed on visible artwork. Inspection confirmed both OpenRaster layouts and hash matches for all eleven original plates.

The Windows Compatibility render ran on Intel UHD Graphics 620. It advanced through all four stride frames, kept movement available during intake, coalesced the repeated Harvest event, displayed both fixture barriers together and kept the shell absent after a miss. The expiration sample left only the shedding animation and the persistent Harvest display. The socket matched at encounter and detail scales. All thirteen native frames matched the refined review captures byte for byte. FFmpeg fully decoded the 18.23-second H.264 recording at 1280 × 720 and 30 fps.

Run `python -B dev/fixtures/art_01/source/derive.py --check` for the asset check. Once the project is imported, the storage-managed recorder writes the reel and labeled stills to a fresh evidence directory.

```powershell
$Evidence = '.qa-evidence/ART-01/review'
python -B tools/storage.py run capture --task 'ART-01 review' --output $Evidence --bytes '.=268435456' --bytes "$env:APPDATA=67108864" -- powershell -NoProfile -File dev/fixtures/art_01/source/record.ps1 -Godot $Engine -Destination $Evidence
```

## Evidence index

Paths are relative to `.qa-evidence/ART-01/`. The native recording and captures use the same fixture timeline and both viewing scales, with the paper-value and socket overlays labeled where active.

| File | SHA-256 |
| --- | --- |
| [writer/01-gameplay-idle.png](../../.qa-evidence/ART-01/writer/01-gameplay-idle.png) | `90037b32770922747c7dcfcfd8a7593b0ea700cd94cc0009a3c308c16f39f95d` |
| [writer/02-gameplay-walk.png](../../.qa-evidence/ART-01/writer/02-gameplay-walk.png) | `46b2f00936f880d8c2c7ad8ee5602a6a58e006de7fb5ec0115c3cb1a701b404c` |
| [writer/03-rear-walk.png](../../.qa-evidence/ART-01/writer/03-rear-walk.png) | `0ec76cda1652d04dff1b827848d9dc0be791494043494d02333a0fc0d76a593e` |
| [writer/04-life-harvest.png](../../.qa-evidence/ART-01/writer/04-life-harvest.png) | `2e8e8d3c5b332c2f1886227779bc1df562a3ebae47cc2db578f256d5100ced58` |
| [writer/04b-life-harvest-motion.png](../../.qa-evidence/ART-01/writer/04b-life-harvest-motion.png) | `de8f9c053fac6621145eea34b8fb34ec6b9126a5d11b5eeece02928b7b26c190` |
| [writer/05-life-harvest-persistent.png](../../.qa-evidence/ART-01/writer/05-life-harvest-persistent.png) | `fc0d3eb3c4460b0301bd0bea815a6bf66c4a7634dac2b27592c55c08ec9abf44` |
| [writer/06-siphon-miss.png](../../.qa-evidence/ART-01/writer/06-siphon-miss.png) | `09e67936a8239a1f36b219185fdb972a8fb529fe95185a0ffa57c49a53a7892d` |
| [writer/07-siphon-formation.png](../../.qa-evidence/ART-01/writer/07-siphon-formation.png) | `1e3b029d9bcea86f8bf72fed2eed458e7cda957ec9e1df600bc94beb41abefc2` |
| [writer/08-living-sheath.png](../../.qa-evidence/ART-01/writer/08-living-sheath.png) | `66b26579869a219adc15945821c7b7fbada54733397b4ecfcbdabebd8d50e56d` |
| [writer/09-shedding.png](../../.qa-evidence/ART-01/writer/09-shedding.png) | `971752d657583a01eba58b2519e338810b6417b6a5b235ac9b743e6719682405` |
| [writer/10-restoration.png](../../.qa-evidence/ART-01/writer/10-restoration.png) | `beb8363715a04c3a51d192161d9af2a8ad30839a778dcd3ef3b36546ef8e972d` |
| [writer/11-weapon-socket.png](../../.qa-evidence/ART-01/writer/11-weapon-socket.png) | `e0aa532068faa4be281d46ebf1252c5c9fdd06714c479469335a29b1ffd7c276` |
| [writer/12-dark-paper.png](../../.qa-evidence/ART-01/writer/12-dark-paper.png) | `0ea94da741ab5ab76ce84be139681bcf9c0758a39674130809ce9d503a52197b` |
| [writer/asset-checks.log](../../.qa-evidence/ART-01/writer/asset-checks.log) | `a32e9c032a9234f0af9b576da1952c4a63fde4d7f9361a44534993086217e9f7` |
| [writer/clip-probe.json](../../.qa-evidence/ART-01/writer/clip-probe.json) | `a01f9363a7e05b35ac6b91bba8a3fe34990a49c8a2687923a7866e41a50b60f4` |
| [writer/native.log](../../.qa-evidence/ART-01/writer/native.log) | `c100ab8b8549da86e11312e5d2dfd72f1e6803292b53d44918256decbe2cee8f` |
| [writer/perfect-vessel-preview.mp4](../../.qa-evidence/ART-01/writer/perfect-vessel-preview.mp4) | `c4ddea948f29a3ca37f27e910a3fb42e58950944b9dab736d44d92c56aedec95` |
| [clean-import/bootstrap.log](../../.qa-evidence/ART-01/clean-import/bootstrap.log) | `b56b476d3ed93112d9d87ddb81fb4209208221b7d7e17852c651dd1551ba8602` |
| [clean-import/import.log](../../.qa-evidence/ART-01/clean-import/import.log) | `1f409554ec075f19ce5c8378cde158d04bd8d9077d5c8a867594e6754c91e507` |
| [candidate-and-derivation.log](../../.qa-evidence/ART-01/candidate-and-derivation.log) | `563c38e2f0b1e9419af21e5ab6b062e87b95d21451346ef58ee9be06f771ccd6` |

## Storage reconciliation

The first atlas derivation caught the rear stride's heel exceeding the proposed cell. Increasing the cell height from 328 to 336 texels kept the ground anchor and left clear padding. The first clean-archive wrapper expected LFS pointers in the archive even when Git supplied hydrated objects. The final wrapper compared the expanded bytes against the committed object identities. The final import and reel supersede those attempts. The two holds contain job scratch, and the authoring sources and final captures remain in their recorded locations.

Storage job closed a6a0880aae3a455c9686a148d50a99cb complete

Storage job closed cd31a663b689402686f78a735a46f73a complete

## Owner review considerations

The torso openings read best in the close view. At encounter scale the inward strokes carry most of the Life Harvest read. Fast turns and low-frame-count stride contacts are more apparent at close zoom. The forearm placement and hair silhouette vary slightly across illustrated poses. The held sheath is primarily a second contour and a shift in material value, and the two pieces peel more evenly than in the painted storyboard. The next art pass can test a slightly broader pigment core against actual encounter clutter, hand-align the forearm and coat across the turn, and give the shoulder and face one asymmetrical release pose. Review the current silhouette and horror intensity before adding those details.
