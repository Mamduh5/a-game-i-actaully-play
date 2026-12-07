# C08 Original Spinning Blade Force

**R181 APPROVED FOR INTEGRATION.** The two original caster assignments and the separate Force and Echo scopes passed. [Independent disposition](REVIEW-2026-12-07.md#independent-blade-inheritance)

**R181 REVIEW REQUIRED.** Codex releases `f0ebb19408c96763180b004efac67de0a2888dd2..7d219b029bcc408145821b8f42a3f41be3a48b18` (tree `a2b0b30c1dbda25bb9dc002000e0dc4f1fd3a6ab`) to Antigravity/Gemini on `work/r181-c08-blade-force`. The managed checkout is `.qa-evidence/R181/blade-force-worktree`. The base applies the exact R175 runtime, tests and fixtures to `dev` at `e2f3ac6928e470606302db93aafd7bd5103ed54f`. R175 retains its independent disposition. [R175 handoff](C08-blade-lightning.md) · [GDS P01 and O08](../GDS.md#catalog-p01) · [GDS Force](../GDS.md#gds-runes)

The provisional inheritance applies equipped Force at an original Blade contact. Each blade uses the direction of its physical chord around the owner. Removing the owner's translation from the chord direction keeps the opposed blades' pushes distinct while the player moves. The existing committed Force strength, target resistance, solid clipping and actual-displacement rune pairs govern resolution. Twin Blades keep their shared target-life interval. The paid Sword bonus and copied Echo keep their existing damage and rune rules. Adjust direction in `SpinningBlade` and base displacement in the starter combat rules. Owner playtesting remains open.

The pre-change `980f256c5e690f3e22bc071b9fba23e82a092a15` GUT run executed 817 cases with one failure. Both original blades hit for 12 each but left their targets at zero on the test's displacement axis. The first Echo assertion also assumed a specific winning blade for a tied pair. The corrected control places a replacement at each original chord and checks that only one is hit. On the fix, the blades moved susceptible targets in opposite directions, the wall clipped one push at nine units, and resistant and unequipped targets took the original damage without moving. The paid Echo dealt six damage to one replacement, without a second push or another charge on the original revolution. The Force and Lightning test observed the additional Storm Relay from the actual settled position only when displacement occurred.

Pinned import and **818/818 GUT across 81 scripts with 49,899 assertions** passed on `d1fa6c9280502f4de1b558f5a943683fe5b2c148`. The final follow-up adds only the Dev peer fixture. The exact final **365-file Windows Player** exclusion audit and isolated boot passed. Four authenticated Force cases matched their headless and rendered receipts. Either original caster moved the eligible target from `(104, 128)` to `(102.953, 147.973)` at tick six. The tick-30 copy reached its controlled later occupant without displacement. Resistant targets stayed at `(104, 128)` after the real original hit, and the late screen blocked the copy's damage. Four original Lightning cases also repeated across both caster assignments, preserving the tick-one Sword arc, tick-six Blade arc and covered or clear Echo. The earlier Force driver stopped after assuming the blocked copy should also lose its windup cue. The retest claims the authored absence of damage while preserving the cue.

Reproduce with `.qa-evidence/R174/export_dispatch_pack.py`, `.qa-evidence/R181/verify_force.py` and `.qa-evidence/R175/verify_lightning.py` against the exact revision and separate managed reviewer output. Challenge opposed contact at matching instants, clipping and no movement, a caster moving against the ring direction and any second application on the copy. Both native roles use a controlled arena and retain the ordinary acquisition evidence from R174 and R176.

| Evidence under `.qa-evidence/R181/` | SHA-256 |
|---|---|
| `before-980f256/gut.xml` | `67c22045c2c43615f7b1e6f005b3b43ccc974c8ab14c5f653a3e80f1fff1e775` |
| `7d219b0/gut.xml` | `93b26de4e098ddebe679fd2ec9e468a80924b0177b4d6acb1be1d5c9f2056b00` |
| `7d219b0/dispatch-source.json` | `0bfcca1562101e9c85f4db684c432372977c386bf0d1300ace662d5fee308ef7` |
| `7d219b0/player-manifest.txt` | `1edc43cf355271b244d24e920981dde959f43a922ac9e016fbfee48bfe26aecf` |
| `7d219b0/peer-retest/blade-force/blade-force-matrix.json` | `df6a77eac53faa103c7a3522208d53b9c65c791bd4f2d3cf8139960ed6851b51` |
| `7d219b0/native/blade-lightning-matrix.json` | `3a151fc87ec5d4280ffc7fb806f93049f1a972232bdfc235f54cf7297d79610d` |
| `7d219b0/peer-retest/blade-force/guest-clear-rendered/echo-blade-6.png` | `1ca96cd3adc7a369c08b398ed17a9d5394aac53d0f92292af8e09d11d7e3e392` |
| `7d219b0/peer-retest/blade-force/guest-clear-rendered/echo-blade-30.png` | `4bc8bed25f2a0335030adc8e935ea2bd5b3d4bc4859f7945f48d180a5864644b` |
