# C07 Glacial Impact creature contacts

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the RP09 creature consumer on `work/c07-glacial-creature` from `b244745126775a36461cc84ac8033a51de70f7b5`. The claim covered the settled contact receipt's cue position, Glacial Impact's combat descendant, focused tests and its Windows Dev fixture. Existing R12 candidate refs stay pinned. [RP09 and OWNER-T04 tuning](../GDS.md#gds-runes) · [Impact authority](../TDS.md#tds-space) · [QA23 and QA29–30](../QAS.md#qas-scenarios) · [Settled contact approval](C07.md#independent-r11-settled-forced-creature-contact-review-15290cb)

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `b244745126775a36461cc84ac8033a51de70f7b5..1177ee2cdac6902de25e2491e8c01caa03545fc1` on `work/c07-glacial-creature`. The candidate consumes the settled contact receipt independently approved at `15290cb`. That receipt certifies reach and normal approach against the receiver's fixed pose during the forced step. The approved reduced-mass formula and the resisted step's normal speed determine strength. The strongest qualified impact supplies one hit per displacement. A solid wins an equal tie, and tied creatures use the receipt order. The displaced enemy takes the direct physical hit through live defense. The receiver keeps its HP, statuses and pose.

- The exact cold archive passed **462/462 GUT** with 20,282 assertions, the 277-file Windows Player pack audit and isolated boot. Controls cover receiver mass and tied compound members, private yield, half and full resistance, overlap and tangency, and absence of preexisting owned Chill. The tested step with a creature contact before a solid stop retains the solid's one hit.
- Seven Windows Dev arms each produced matching headless and 960×540 Compatibility receipts. On the creature arm, three ordinary Sword strikes reached the displaced enemy at ticks 1, 61 and 121. Only tick 61 added a 3 HP physical hit, leaving 57 HP. The cue appeared at x=139, where the target's leading member reached the receiver before settling at x=140. The receiver retained 100 HP on every tick. The tangent arm had no impact. All five established solid and opposing receipts match the earlier RP09 logical JSON. The inspected creature and tangent frames showed the contact cue in the former and the latter's ordinary Chill cue.
- An initial test geometry placed receivers inside the Sword's damage reach and failed two controls on `b5d2e9e`. The correction moved the ordinary arm outside that reach and admitted one explicit primary hit in the ownership and resistance cases. The production implementation is the same on both commits.
- Reproduce with pinned Windows Godot `4.7.stable.official.5b4e0cb0f`, isolated profile directories, `GODOT_MCP_RUNTIME=off`, cold import, full GUT and the Windows Player export and audit. Export the Windows Dev entry `res://dev/fixtures/c07_glacial_probe.tscn`. Run `--headless --fixed-fps 60 -- <arm> <capture-directory>` and repeat rendered with `--resolution 960x540 --fixed-fps 60` in fresh directories. Use `creature`, `tangent`, `solid`, `half`, `force`, `first` and `open`. Challenge a closer receiver excluded by a solid tie, a heavier eligible receiver tied through another member and a later receiver with higher mass. Confirm the selected cue and terminal publication through wave budget one.
- Controlled rune ownership and local recipient-codec replay limit the native fixture's scope. Legal acquisition and rune-specific separate native peers remain open. Cinder Transfer is eligible on the independent R11 contact approval. C07 stays **IN PROGRESS**.

| File under `.qa-evidence/R12-writer/c07-1177ee2/` | SHA-256 |
|---|---|
| `gut.xml` | `3930c94f70f4e90722a84229c9e75899f639c2d39fcca440841776d80f7c8e18` |
| `player-manifest.txt` | `fd799f479663e1d0fde528b4f38840c9db03a936f2a8294839faa9b7b95e70ee` |
| Creature `receipt.json` (both modes) | `9a36b33f15700bd091adba6446827674605964d6ca0c1d16de8bec7df5ddb927` |
| Tangent `receipt.json` (both modes) | `2d01274af42f677509a2a596538b9eec487513d1a5bcea4e9477fb9d75a04396` |
| Solid `receipt.json` (both modes) | `bb507267be55b39a026d7df73a8428cc073e4f6118114e477c4cd69601052a63` |
| Half `receipt.json` (both modes) | `5e406c4d778aaf97a5816b048dd0761f44c59055789b13261c146bf3c48ac2b4` |
| Force `receipt.json` (both modes) | `9227f8dd5c709980432498b71fcfdefc90fa50989529fe109984528f8c430f04` |
| First `receipt.json` (both modes) | `a4294fce47816468b6874f00396a6a4a9ab0093dd0da15682c0dd1fcd90ea3bf` |
| Open `receipt.json` (both modes) | `83e309e6e68f93734ca0b283c521dfa1abf9cf9473997dd4c830dafbb3fec65e` |
| `creature-rendered/glacial-61.png` | `1be9fa18e600db947f1700e319b79e6ee7ee90b76f4ad543c868d78420713b49` |
| `tangent-rendered/glacial-61.png` | `5aec37207095efd191bd0ff48ae94211fba5c3de4ae92a7f7364f4487f3eae18` |

## Independent R12 Glacial Impact creature-contact review (1177ee2)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `work/c07-glacial-creature` `b244745..1177ee2` (`1177ee2cdac6902de25e2491e8c01caa03545fc1`).
- **Verdict:** **`CHECKPOINT APPROVED FOR INTEGRATION`** (no blocking findings).
- **Writer evidence verification:** All 4 tracked digests under `.qa-evidence/R12-writer/c07-1177ee2/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `1177ee2`: cold import passed; full GUT passed **462/462 (20,277 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `1177ee2:tests/unit/test_starter_combat.gd` onto base `b244745` failed (`rc=1`) before creature-contact Glacial Impact measurement existed.
  - Native `Windows Dev` fixture (`c07_glacial_probe.tscn`) executed across all 7 modes (`creature`, `tangent`, `solid` headless + `960x540` rendered; `half`, `force`, `first`, `open` headless): all 10 runs passed with byte-identical headless/rendered receipts (`creature` `4953f4bce628...`, `solid` `1b1a321f53ad...`, `tangent` zero reactions). Visually inspected `creature-rendered/glacial-61.png` and `tangent-rendered/glacial-61.png`, confirming Glacial shatter rays at creature contact and Chill-only cue on grazing tangent motion.
  - Code audit confirmed mathematical consistency between `CombatCreatureContact` (`certifies_circle_approach` requiring `>= 1/64` normal approach prior separation) and `RealmGeometry._solid_approach()`, and confirmed `_measure_glacial_impact()` uses full resisted one-tick normal speed with overflow-safe reduced mass `lighter / (1 + lighter/heavier)`.
  - Independent adversarial probes (`adv_r12_c07_glacial.gd`, **4/4** checks, 0 script errors): confirmed exact unequal-mass reduced-mass damage (`m1=2.0, m2=0.5 -> reduced=0.4 -> 2.4` dmg) with Chill preserved, zero damage on standing `t=0` contacts and dead corpses, zero damage on friendly `SEAT` actors in path, and single-strongest impact selection (solid `6.0` dmg, not double-hit) when a displacement strikes both a creature and a wall.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `c07-glacial-1177ee2/gut-unit.xml` | `3ce0c5e5d5b7b7c945622fa789423e3e8ebbb5b994a778f8aafd5e24f863864e` |
| `c07-glacial-1177ee2/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `c07-glacial-1177ee2/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c07-glacial-creature/creature-headless/receipt.json` | `4953f4bce628bd4f07c879ce488993a183a11bc7f37e2cabc6f5cfeb08116eb7` |
| `c07-glacial-creature/creature-rendered/receipt.json` | `4953f4bce628bd4f07c879ce488993a183a11bc7f37e2cabc6f5cfeb08116eb7` |
| `c07-glacial-creature/creature-rendered/glacial-61.png` | `1be9fa18e600db947f1700e319b79e6ee7ee90b76f4ad543c868d78420713b49` |
| `c07-glacial-creature/tangent-rendered/receipt.json` | `29df63b7c803ef9f8d95e7c28e12fbac8f45f82edd71c381905bb62fbab7e9c3` |
| `c07-glacial-creature/tangent-rendered/glacial-61.png` | `5aec37207095efd191bd0ff48ae94211fba5c3de4ae92a7f7364f4487f3eae18` |
| `c07-glacial-creature/solid-rendered/receipt.json` | `1b1a321f53ad377622c8db43254e2780759e49a21ba876d9692482b0882d2969` |
| `negative-counterexamples/c07-glacial-creature.log` | `e658a892cfbf9d00c5586ec9dde3819f24d568ac7fe0b12bf12cea13a796f8d4` |
| `adversarial-probes/c07-glacial.log` | `da930251914e3a5862aa08094126e733d78082e7f45f552a52619905a9fea0f7` |
