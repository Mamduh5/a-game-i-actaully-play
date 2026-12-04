# C10 Spatial Reach for Sword and Staff

<a id="c10-spatial-melee"></a>

## Spear, Twin Daggers and Chain Whip scope

**IN PROGRESS.** Codex owns the next Spatial Reach melee consumers from R74 `782acacf7e4181589d9f19cedaa90c88564b36e9` on `work/r80-c10-spatial-melee`. The stack shares only the Sword/Staff geometry prerequisite, which retains its independent review. Cover certified range and width, adaptive multi-target coverage, rank-five contacts, shield/solid priority, hand alternation and retraction. Antigravity/Gemini or the assigned non-writer reviews. [P15](../GDS.md#catalog-p15)

<a id="c10-spatial-rank-claim"></a>

## Adaptive Coverage and Outer Edge

**REVIEW REQUIRED.** Codex releases `d7bb04d84eb0694865fbbbab7d7ed2ecf84512fb..782acacf7e4181589d9f19cedaa90c88564b36e9` (tree `f6c0547513750ed1af675c9d340a232214ebb148`) on `work/r74-c10-spatial-ranks` to Antigravity/Gemini or the assigned non-writer. The scope covers Sword and Staff Adaptive Coverage, rank-four radius scaling, Outer Edge and the captured Sword Echo geometry. [P15](../GDS.md#catalog-p15) · [C10](../IMPLEMENTATION_PLAN.md#c10)

Sword evaluates four bounded turns up to 30 degrees. Staff evaluates four center shifts of 12 units within placement range and line of effect. Both require the original known hostile priority and strictly more distinct known eligible lives. Rank four and five extend the radius by 30%. Outer Edge adds 25% direct damage when the same attack pose, time and cover place every eligible shape of that hostile life outside the unexpanded radius. Staff snapshots both radii at placement. A Sword Echo retains the original attack's radius and eligibility and tests its own settled contacts. The candidate GDS records these OWNER-T04 choices.

Pinned Godot 4.7 imported the exact candidate. **689/689 GUT across 77 scripts with 34,500 assertions** and the **341-file Windows Player** exclusion audit and isolated boot passed. Unit tests cover a screened adaptive target, a compound creature with both interior and edge shapes, rank-four scaling and a Staff rank gain during a placed sigil.

All 16 Windows Dev headless and rendered pairs matched. Five original Spatial Reach controls and all six Beyond the Boundary controls reproduced their earlier receipts. The rank-three Sword rotated 15 degrees and retained both direct hits. Staff shifted 12 units, then kept radius 78 and its original damage after reaching rank five. The rank-five Staff used radius 84.5 and dealt 30 to the edge and 24 to the priority. Rank-five Sword dealt 25 and 20 respectively. Decoded captures show both the directed Sword sector and the shifted Staff outline.

Repeat the managed import, suite, Windows Player audit and Dev dispatcher with `.qa-evidence/R74/verify_spatial_reach.py`. Challenge a selected non-nearest target, tied adaptive scores, current compound geometry and an independently aimed Echo. Other compatible P15 geometries, authenticated peer play, career acquisition, broad performance qualification and Evolutions retain their gates. Compose the contact-admission arguments with P13 at integration and recheck both families.

| Evidence under `.qa-evidence/R74/782acac/` | SHA-256 |
|---|---|
| `gut.xml` | `1b754d6fb3fe8d36cd3166e8cd80ca7fa5d3303adb31bd4f122512d61ff1f9ab` |
| `player-manifest.txt` | `00e735ed889c4a1cc3bfedd10aa8a916f585e84bfaf2218acbfe907a43df6c79` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `d91a97249881d7fb4a3879639efed03317659f100c52c23c7c72e2f7c875cfce` |
| `native/matrix.json` | `9965ce20801d26fc0e641d9ea12f445b7936e1252c7856e8e7bf6c876ed97119` |
| `native/fixture-sword-adaptive-rendered/spatial-reach.png` | `013bfc9a5d5e9b2f839217b963dd9985e6e5d9b0605db5033a970b31e2a2eea9` |
| `native/fixture-staff-edge-rendered/spatial-reach.png` | `df3451ff96449227ac95877a6f3519fa2ecb5e8ba5d9605354525275a513f0bc` |

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the P15 catalog entry, rank-one and rank-two Sword reach and Staff sigil radius and the focused geometry witnesses. [C10](../IMPLEMENTATION_PLAN.md#c10) · [P15](../GDS.md#catalog-p15) · [Beyond the Boundary](WP21-beyond-boundary.md#independent-disposition-2026-11-30)

<a id="independent-review-handoff"></a>

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the designated non-writing reviewer reviews `43e7a431546bdca4182a3d0477961bda6b88bec0..e1eb70174c6811d65c90101e35202a5e9ccd6045` on `work/c10-spatial-reach`. The unlockable P15 entry advances the roster revision to `V42.6-R1-starter-17-spatial-reach`. Permanent ownership starts its run rank at zero. The provisional OWNER-T04 additions of 10% and 20% apply to the two declared properties. Normal targeting, certified Sword contact and its rendered cue share the same 75/82.5/90 radius and original 55-degree half-angle. Staff preserves its 360-unit placement range and stores the 65/71.5/78 radius at placement.

The exact archive passed pinned Godot 4.7 cold import, **545/545 GUT** with 26,522 assertions, the 299-file Windows Player exclusion audit and isolated boot. GUT covers the ownership gate, three real hit sets, added coverage behind a wall, unchanged 20 Sword and 24 Staff damage, and a later rank selection before the Staff's original tick-25 impact. The first unit pass found that sorting interned `StringName` values did not reliably order the recorded set lexically. The final fixtures sort comparison identities as strings.

Export Windows Dev with `res://dev/fixtures/c10_spatial_reach_probe.tscn`. Use separate directories with `--headless --fixed-fps 60 -- sword-two <capture-dir>` and repeat rendered at 960×540. Run `sword-base`, `sword-one`, `sword-cover` and `staff-snapshot` the same way. All five pairs matched. The rank-two target command selected the outer body and all three settled at tick 1. A screen excluded that body. The Staff arm selected rank two while its first sigil was pending and kept radius 65 and the original one-body hit. Inspected captures show the aimed outer Sword target and the original Staff placement outline.

All six reviewed Beyond the Boundary combat receipts repeated exactly, including the distinct screened Sword and lawfully placed Staff cases. The 79-file `evidence.sha256` manifest under `.qa-evidence/R17-R18-integration/spatial-reach-final/` hashes to `1fcfbf8dd3e173f79308bd9cd7677a2df5e2c72b2337ba90c122f03eb7fcc85d`.

Challenge user target selection at the added edge, cover, placement snapshots across rank changes and the ordinary locked catalog. The native tests use controlled ownership and a prepared offer. Other P15 properties, upper ranks, evolutions, ordinary acquisition, signed career issuance and separate native peer verification remain open.

The isolated [Ricochet Shard rehearsal](C10-ricochet-shard.md#spatial-reach-compatibility) at `19a8e217b509df82b737e16ac5757b3add03d1c0` reproduced all five Spatial Reach native pairs with both catalog entries present. Each exact candidate retains its own review gate.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `43e7a431546bdca4182a3d0477961bda6b88bec0` → `e1eb70174c6811d65c90101e35202a5e9ccd6045`. The expanded Sword uses one geometry radius for targeting and damage. A pending Staff preserves its placed radius.

[Independent evidence and scope](R19-independent-review.md#reach)
