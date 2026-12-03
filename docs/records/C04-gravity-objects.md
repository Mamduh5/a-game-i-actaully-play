# C04 Singularity and movable objects

**INTEGRATED.** Antigravity/Gemini independently approved `02d831aea2d3f6dbf400b01c08889c921d9dd55d..9a5225f073c9bcdfb1b7d359a6c43fd92289ce3a`, tree `eec69d9a27a6318e178d79162ef54bc3e5ecba32`. The H05 movable-object scope landed through `cd39073507aab682ff39a8626d11096cd30d990a`. [Integration](#r56-h05-landed)

The existing inward action and scheduled reversal each certify the current movable footprints and path to a member. Each exposed placement takes one impulse per phase. Each impulse keeps its paid phase's source slot and uses the C24 movement, collision, mass and resistance rules. The inward impulse's free-travel bound stops that phase from pulling a member through the center. The existing 16/14 base distances, 1.30 multiplier and 24-tick interval supply the starting tuning for both phases. C46 retains legal career discovery. [H05](../GDS.md#catalog-h05) · [C04](../IMPLEMENTATION_PLAN.md#c04) · [C24](C24.md)

## Writer verification

- The baseline at `4c8e3e3` reproduced the defect through ordinary closed commands. The cast paid and both object impulse counts stayed at zero. Exact candidate verification passed all 671 GUT cases across 73 scripts with 33,672 assertions. The suite confirms covered-object exclusion, out-of-reach cast rejection, slower heavy-body movement, resampling an object newly in range at reversal, one effect per phase and a real inward collision whose receipt credits the casting seat. The resistant creature stayed in place, lost one HP to the collision and 22 to reversal.
- A managed Godot 4.7 Windows Dev export drove the standard manual action through the input router in headless and rendered modes. Both moved the loose crate from x158 to x155.31767 during the pull and then to x155.58030 after reversal. The creature ended at x175.4 with 78 HP in both arms. The rendered captures show the same crate cue inside the waiting and reversed Singularity.
- The existing creature-only event and both headless and rendered Warhammer covered-tip runs passed. The latter moved the exposed compound placement and matched both receipt streams. The exact 327-file Windows Player export passed the release audit and isolated boot.
- Rebuild the controlled Dev entry with `.qa-evidence/R51/build_gravity_dispatch.py` in a managed archive, and replay with `.qa-evidence/R51/run_gravity_objects.py`. The dispatcher adds a fixture-only entry over the recorded source. The exact Windows Player kept its ordinary main scene. The stock Windows Dev template refused a direct scene override, and the first boot attempt expected a console companion from the release exporter. Both diagnostics remain available. The final boot used the exported Player executable.
- The H05 scenario uses a prepared hero in one native process. H05-specific split-peer play, C46 legal discovery and owner playtest tuning retain their respective gates.

Independently challenge two compound members with cover, a fast body entering or leaving between the phases, a nearby wall, and two separate paid casts at the same contact boundary. Compare the motion receipt's owner against the actor that ultimately collides. Repeat the original Warhammer same-instant and competing-owner controls.

| Evidence under `.qa-evidence/R51/` | SHA-256 |
|---|---|
| `baseline/gut.xml` | `cae640b24d22d7ec35f1dfb858c666d729d3fb4e995febc39aa2b11e77e47331` |
| `candidate/gut.xml` | `d32578c577699dd3e97b39079cdcbbefeda884f824301b3a598df57699594f49` |
| `candidate/player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `candidate/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `candidate/witness-source.json` | `2755f12be90ac86ad35db8aba0259b82f8a74d50c21ac0c9c999f91d4405f398` |
| `candidate/verified-native/summary.json` | `1bedf1102ab28e299c88d5869e4b774a9cd03ac965ee9e59966ff7c70ab82b95` |
| `candidate/verified-native/gravity-objects/rendered/object-pulled.png` | `047561fd021ce348cfbcae9a29628d656dda31d420df6972ff1fbc28c25f1ff3` |
| `candidate/verified-native/gravity-objects/rendered/reversal.png` | `98002b2dcdb1482361d55c2d4de85b0038cf6cb0836642339a990a8ef44f4d2b` |

The diagnostic runs stopped and their logs remain in the recorded evidence folders. The corrected native harness and Player boot passed.

Storage job closed 0a19f27e975a40728ebbf69622341aae complete

Storage job closed 56f243ff29b349b39c4605680e762aef complete

Storage job closed bdcc3fbebbb545e8a56b72c434d30f4a complete

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (C04 Singularity and movable objects)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `02d831aea2d3f6dbf400b01c08889c921d9dd55d..9a5225f073c9bcdfb1b7d359a6c43fd92289ce3a` (tree `eec69d9a27a6318e178d79162ef54bc3e5ecba32`, branch `work/r51-c04-gravity-objects`). Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `C04` remains **IN PROGRESS** (H06 Guardian/Familiar ownership and shield controls and C46 career discovery remain open).

- **Writer evidence audit:** Verified all 8/8 writer SHA-256 hashes under `.qa-evidence/R51/` (`baseline/gut.xml`, `candidate/gut.xml`, `player-manifest.txt`, `player-boot.log`, `witness-source.json`, `verified-native/summary.json`, `object-pulled.png`, `reversal.png`) verbatim on disk.
- **Independent clean-archive verification (`9a5225f0`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):**
  - Passed cold import, **671/671 GUT (`0` failures, `0` errors)**, 327-file Windows Player export audit (`e67becb6...`) and isolated boot (`150bd020...`), both matching writer hashes byte-for-byte.
  - Rebuilt the fixture-only Windows Dev witness dispatcher from the clean archive and re-ran `.qa-evidence/R51/run_gravity_objects.py` across `gravity-objects` (headless & rendered), `gravity` (headless), and `pillar-tip-cover` (headless & rendered): `verified-native/summary.json` (`1bedf110...`) and rendered captures `object-pulled.png` (`047561fd...`) and `reversal.png` (`98002b2d...`, both visually inspected) matched writer receipts pixel-for-pixel and byte-for-byte.
  - **Independent adversarial probe (`probe_r51_gravity_objects.gd`, `197/197` checks, `0` failures):** Verified 3-circle compound `fallen_pillar` partial cover (center + end 1 screened, end 2 exposed -> exactly 1 inward impulse and 1 reversal impulse) and full cover (all 3 rays screened -> 0 impulses and zero motion); verified the inward free-travel bound `minf(distance, length * mass)` never pulls a close loose crate past the Singularity center (`x >= 144.0` across all 24 inward ticks, then reverses outward); verified an object leaving the Singularity radius before tick 25 receives no reversal impulse and a crate pushed into a nearby solid wall stops cleanly without tunneling or faulting; and verified two separate paid H05 casts on the same crate record both owners in momentum, canonically tie-break equal-strength impact ownership to `seat_a`, and award collision ownership to `seat_b` when staggered so `seat_b` has the stronger collision-normal velocity.
- **Non-blocking limitations retained:** Single-process native H05 witness; H05-specific split-peer cues, H06 Guardian/Familiar ownership and shield controls, C46 career discovery and OWNER-T04 owner playtest tuning retain their downstream gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r51-gravity-objects/` | SHA-256 |
|---|---|
| `probe_r51_gravity_objects.gd` | `f1b8943ea38ea84460afb283e078fb0d67f52a1962d711d4c48b98f700582a2d` |
| `adversarial.log` | `4c85a78d66822ba86684cb3b955aa134a92f9940d0859b176f75923c8def2467` |
| `gut.xml` | `9813233f802b7e6a3706a9c322c396b18c69a4648f38ca492e5d1ccc90953d4d` |
| `player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `verified-native/summary.json` | `1bedf1102ab28e299c88d5869e4b774a9cd03ac965ee9e59966ff7c70ab82b95` |
| `verified-native/gravity-objects/rendered/object-pulled.png` | `047561fd021ce348cfbcae9a29628d656dda31d420df6972ff1fbc28c25f1ff3` |
| `verified-native/gravity-objects/rendered/reversal.png` | `98002b2dcdb1482361d55c2d4de85b0038cf6cb0836642339a990a8ef44f4d2b` |

Seven superseded reviewer probe-iteration storage runs (fixing test-only fixture coordinates and screen overlap on `probe_r51_gravity_objects.gd`) stopped cleanly and were superseded by the clean passing run `e927cfd9e5d14303ae9ef61dfbf73ac1`.

Storage job closed ff8021f1b7a64fb6bab76689c493d3f0 complete

Storage job closed b5c344f726d244ee9d5d72ac119ddd73 complete

Storage job closed ed0b5e8d62a74ac2b557992612e672f2 complete

Storage job closed 94e251ec68114247a5a224a829c3c5e5 complete

Storage job closed 2fc8ced394ef42809adadcf0572a6952 complete

Storage job closed 148a660791514cfcb0511d5f977da1b7 complete

Storage job closed 495f9ca32b6b41f2a8bc6a578284e968 complete

<a id="r56-h05-landed"></a>

## H05 integration on dev

Integrated exact composition `cd39073507aab682ff39a8626d11096cd30d990a` from `5d65d844b5c44430833fbc942c358481cbffdf24`, tree `43293818c3c80b8e9fb9939dc988524f25bd2f19`. All four changed files match the independently approved candidate. The composition passed 679/679 GUT across 76 scripts, the 335-file Windows Player audit and isolated boot, and both native modes of the H05 object and Warhammer exposed-tip witnesses. Native receipt hashes matched the approved standalone candidate. H06 ownership and compatible shield coverage remain open in C04, and C46 owns legal H05 career acquisition.

| Evidence under `.qa-evidence/R56/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `c4acfa39b949624998dbbf6aa40d80fb962f4ebfe31d66d1522e76178011ff0b` |
| `player-manifest.txt` | `5f003394ed7bd3e88b6d25ab536ff4ad6cbe8877ff540f92ceda76dbae512e92` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `verified-native/summary.json` | `1bedf1102ab28e299c88d5869e4b774a9cd03ac965ee9e59966ff7c70ab82b95` |

### H05 worktree retirement

The reviewer accepted H05 and the composition landed. Both original branches retain their exact tips. Required writer and reviewer results are stored outside the linked checkouts. Inspection found clean source, no open jobs for those checkouts and only regenerable `.godot` caches. H06 continues in its own checkout.

Storage worktree closed 9a5225f073c9bcdfb1b7d359a6c43fd92289ce3a D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R51\gravity-objects-worktree

Storage worktree closed cd39073507aab682ff39a8626d11096cd30d990a D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R56\gravity-integration-worktree
