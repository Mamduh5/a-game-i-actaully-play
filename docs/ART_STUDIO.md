# Art Studio operating guide

From the `art/production` checkout, launch the local source tool from PowerShell.

```powershell
.\Art-Studio.ps1
```

On the owner workstation the complete command is:

```powershell
powershell.exe -NoProfile -File "D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\AWP-00\checkout\Art-Studio.ps1"
```

The launcher selects Godot `4.7.stable.official.5b4e0cb0f` and Compatibility rendering. Use `-Godot <console-editor.exe>` or `AGIP_GODOT` for another installation of the same pin. The first launch imports the project and its SQLite extension. A fresh capture directory, temporary game profile and shared workstation storage reservation are created for each session. The ordinary Player continues to launch the production main scene.

### Comparing candidates

1. Open **All assets → The Undying**. The first three H01 slots show Graft Regent, The Second Guest and Nacre Anchorite as whole-figure design studies. Close-up fits the painting to the pane. The 60, 75 and 90 px settings use a common height. Revision history records the three owner-rejected cuts. Earlier foundation references remain in the slot menus. The dropdown over each column selects an exact candidate revision of that asset. The IDs, source SHA and feedback are available under **Revision history**. The same comparison is available for the Acrobat, Conductor and Watcher.
2. Choose **Attack** to see preparation and recovery or **Defeat** to compare the behavior at a strike-to-fall transition. Use **All slots · sync**, select a playback speed, pause, and step by one 60 Hz presentation frame in either direction. **Replay** starts the 120-frame inspection loop. Choose a single slot to change only its timeline, direction, equipment, scale or light. Re-select **All slots** to align playback and settings to A.
3. In **Walk**, choose a travel direction, or use **Travel circle** and **Reverse travel circle** to inspect successive turns. **Cross-step attack** lets you set travel east and aim west. **Transitions** leads from rest into travel, stop and delivery. **Repeat attack** exposes both releases. **Painting** returns to the original whole figure. Use Sword, Bow or Staff at nominal 60/75/90 px or close-up. **Neutral** is a studio background. Day/night comparison uses the illustrated artist's lighting parameter. The live court includes terrain, occlusion, local effects, warnings and actual gameplay framing. The inspection pose loop is a controlled animation input.
4. Enter feedback and choose **Select A/B/C**, **Reject all**, or **Refine**. Refinement requires feedback. Every event preserves the asset, compared candidates and revisions, preview settings, chosen slot when applicable, UTC time and feedback. Reopen **Revision history** after a restart. Decisions persist under `%LOCALAPPDATA%\AGIP-ArtStudio\decisions`. The app claims an ordered journal position and appends the event with a temporary file and rename. Selection grants no production status.
5. Under **Environment**, inspect the actual illustrated gate, sail or alder. Under **Production library**, inspect the landed R209 run clock. Its record identifies functional acceptance and the future AWP-09 art gate. Historical character studies and environment references remain development resources.

### Undying silhouette exploration

Open **Explorations → The Undying · Silhouette exploration**. **Same proportion** displays all three concepts for one family. **Same concept** displays S1–S5 for one concept, in order. **Gameplay oblique** is the resting comparison view. The view menu also offers front, rear, a combat pose, Life Harvest, and Siphon Pulse with Life Harvest still visible.

Compare the paintings in **Close-up**, then choose **60 px**, **75 px**, or **90 px** with **Plain** or **Kite Weir**. The Kite Weir preview uses the illustrated court as a backdrop for the still paintings. Choose **All slots · sync** to align the view, height and lighting. Choose a single slot to inspect a different view or record a revision-specific refinement.

**Select A–E**, **Reject shown**, and **Refine** use the existing local review journal. The saved comparison lists the exact visible candidates and revisions. **Revision history** reopens these decisions. The earlier H01 studies and their review history are available under **Heroes → The Undying**. [Exploration record](records/AWP-01.1H01-S.md)

### Combat and effects

**Open combat court** starts the selected STYLE-01B runtime on the landed gameplay authority. The three historical pose revisions stay available in comparison. For a registered candidate with a combat adapter, the court loads the chosen slot’s exact runtime resource. Select A, B or C in the target control before opening the court. The title identifies the mounted revision. Choose the hero, weapon, runes and Watcher count from the court controls. **WASD** or **right-click** moves, **Q** selects, **left-click** aims/requests the hero ability and the equipped weapon attacks automatically. Approach a real opponent to exercise Sword/Bow/Staff deliveries. Try Undying/Sword with Bleed + Lightning, Acrobat/Bow with Force, or Conductor/Staff with Lightning + Force. Eligibility and contact come from gameplay. Six Watchers provide an overlap case.

**N** switches light, **K** changes Full/Reduced, **1–3** change gameplay framing, **F4** toggles diagnostics, **H** hides court controls, **F1–F3** restart with 1/3/6 Watchers and **Esc** exits. **Return to Studio** resumes the comparison. The separate `-Mode combat` entry opens the original clean court without the Studio return button.

### Evidence

**Capture PNG** writes the current comparison and its JSON settings into the session evidence directory printed by the launcher. Use a fresh destination for each run. From a saved comparison JSON, reproduce a still or record a four-second 30 FPS comparison. Captured paused slots stay paused, and separate slot settings and revisions are retained. A changed or missing registered candidate rejects the replay configuration. Check the source stamp when comparing across builds.

```powershell
.\Art-Studio.ps1 -Mode verify
.\Art-Studio.ps1 -Mode still -Configuration "D:\evidence\saved-frame.json"
.\Art-Studio.ps1 -Mode movie -Configuration "D:\evidence\saved-frame.json"
.\Art-Studio.ps1 -Mode combat-verify
.\Art-Studio.ps1 -Mode combat-stills
.\Art-Studio.ps1 -Mode combat-movie
.\Art-Studio.ps1 -Mode direction-review -Hero H01
.\Art-Studio.ps1 -Mode silhouette-review
.\Art-Studio.ps1 -Mode performance -Hero H01
```

The optional `-Destination` accepts a fresh directory. The default is `.qa-evidence/AWP-00/local/<mode>-<timestamp>` within this checkout. Movie mode uses the installed FFmpeg/FFprobe, encodes H.264, decodes the whole result and records media metadata. Both combat capture modes use the deterministic seed, loadouts and input schedule of the illustrated benchmark. Technical verification directs fixture choices to a fresh local journal under that run's evidence.

### Registering assets and revisions

Add a reviewed JSON manifest in `dev/art_studio/registry/` with a stable `asset` ID, human `title`, `category`, `stage` and ordered `candidates`. Each candidate has a stable `id`, immutable full source `revision`, `label`, `resource` and `adapter`. Its `inputs` map pins the primary resource and its authored preview dependencies by path and SHA-256. Changed bytes require a new revision and matching manifest. Preserve old candidate revisions on immutable paths when adding a replacement. Each slot can browse the entire revision array. Use category names matching the roadmap. The Studio discovers the manifests at launch and reports invalid or ambiguous entries. [Working examples](../dev/art_studio/registry/)

| Adapter | Runtime contract |
|---|---|
| `figure` | The existing illustrated `reset(kind, weapon)` and `play(...)` contract, with a numeric `kind` for this four-figure reference set. Inspect the actual polygons, pose keys and equipped sockets. |
| `texture` | A Godot Texture2D loaded from its original path, scaled with its aspect ratio preserved. |
| `scene` | An authored PackedScene with a 2D/Control or 3D root. For animation supply a relative `animation_player` NodePath and `clips` in Idle/Walk/Attack/Ability/Hit/Defeat order. The Studio manually advances the existing AnimationPlayer. Frame the 3D asset at its actual metre scale and origin. Add a focused adapter for a different production presentation contract. |
| `clock` | The production RunClockDisplay presents a controlled closed-tick sample without opening a player profile. |

Candidates and references live under `res://dev/`. Approved production resources live in player-owned paths. A `landed` manifest identifies an already integrated functional resource and technical record. A `production` manifest also cites the artistic disposition and owner acceptance. The registry is a reviewed source change. A local decision supplies no files or approvals to an export. Re-run a clean import, inspect the Windows Player pack, exercise the ordinary main scene and require production review before introducing a player resource. [Review protocol](ART_REVIEW.md)
