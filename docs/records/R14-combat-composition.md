# R14 combat composition

Codex prepared an isolated compatibility build for Antigravity/Gemini. The independent assignments remain on their exact sources in the [review queue](../IMPLEMENTATION_PLAN.md#plan-workflow). The review decisions govern any later integration on `dev`.

## Collision Burst and Recovery Surge

Writer composition `6471c6533f2386b4191c2160c9c227c606825a3a` on `work/r14-writer-composition` combines local `dev` at `ff226ae32a4d69d73a1accc90f56a25a11d1b550` with the documentation tips of [Collision Burst](C09-collision-burst.md) and [Recovery Surge](C09-recovery-surge.md). The respective production candidates are `887eac7ddf037b03d598819e55f131dae22c2058` and `cf5cafd84569e5be88ab1e420b58aa665ac88426`. Both merges applied cleanly.

The cold archive passed Godot 4.7 import, **494/494 GUT tests with 21,577 assertions**, Windows Player pack inspection (283 files), and Player boot. The seven Collision Burst and five Recovery Surge scenarios in their linked handoffs passed in both headless and rendered Windows Development exports. Each full receipt matched its corresponding individual candidate. These trials exercised the existing controlled encounters with one power at a time.

| Evidence directory under `.qa-evidence/C09/` | Manifest SHA-256 |
|---|---|
| `collision-6471c65-combined/` (64 files, including GUT and Player audit) | `600da5bc0ad183fdf911ba86c4d691248b3ea200ff562ae5b3bf332e26ac6483` |
| `survival-instinct-6471c65-combined/` (36 files) | `2bda65ab0149ef72dc87d2880c474acbc49999c85256841e3c3c6b3c10bb7b3e` |

## R13 overlap

Pairwise Git merge checks against R13 Total Exposure, Expanding Bloom and Sharpsight rank four applied cleanly for either R14 candidate. R13 Expanding Wrath applied cleanly with Collision Burst. It conflicted with Recovery Surge in the combatant's stored fields, snapshot copy and revival. Preserve the independent timestamp for each power, the Wrath hit count, and both powers' revival resets when incorporating approved revisions. The controlled check below exercises this overlap.

The rehearsal at `f82a32d5d0beb1bd9662a2daf6b0372f37823f18` on `work/r14-wrath-surge-rehearsal` combined `6471c65` with the handoff tip for [Expanding Wrath](C09-expanding-wrath.md), production candidate `02b548e070c4418b10ea0b439f4814cf672e9a9e`. It retains all three independent fields in the actor snapshot and clears all three on revival. The new GUT case pays 75 actual HP, exercises the Wrath retaliation, observes both timestamps at tick 1, then checks the increased recovery on the next offensive hit and both clocks after revival.

The exact rehearsal passed cold import, **496/496 GUT tests with 21,626 assertions**, the 283-file Windows Player audit and Player boot. All 17 native scenarios passed headless and rendered. All 17 rendered receipts matched the respective individual candidate byte for byte. Reproduce using the fixtures and arms in the three individual handoffs.

| Evidence directory under `.qa-evidence/C09/` | Manifest SHA-256 |
|---|---|
| `proportional-wrath-f82a32d-rehearsal/` (50 files, including GUT and Player audit) | `bb45a8aaec551f996f3a046b0d02b87cdb3e5ff59050e4aca3e6d21fc5babde4` |
| `collision-f82a32d-rehearsal/` (50 files) | `2d25dd386d3d588682c3bbba7b8db27db1a625fc74ecb3ddea75e8d0dcc6045e` |
| `survival-instinct-f82a32d-rehearsal/` (36 files) | `a8e243971ffd043230bdb28c75106cb43b5897f9e448660b28930bb039b13622` |

## One owner with both powers

At `f6fb5940bdc4d5810ba941c369900f6e434f6f32`, run `wrath-surge` in the Recovery Surge fixture. The controlled preparation issues real offers to a single player until its one reward queue contains only P07 and P12 at rank five. An earlier fixture at `64433a0` selected other offers while waiting and failed the target HP check. The corrected fixture leaves unrelated offers unselected and checks every earned power ID.

At tick 7, the duelist inflicted 75 HP damage. Its own HP fell from 380 to 359 on the 21-damage retaliation. Recovery Surge converted that actual damage at 50%, leaving the player at 35.50. Both HP values held until tick 61. The next Sword hit and Bleed took the duelist to 336 and the player to 47.00. The same frame and values reached the recipient view. The six headless/rendered pairs passed, and the five single-power receipts matched the original P07 source. The exact loadout revision passed 496/496 GUT with 21,626 assertions, a 283-file Player audit and Player boot. The 57-file manifest under `.qa-evidence/C09/survival-instinct-f6fb594-loadout/` has SHA-256 `5cdd0d804a64e96846040ce4ea7928429ddad357ce8854cfedf930f0f1badae8`.

## All five C09 candidates

The isolated writer build at `5229cb3f29bba57b208da070e7a714ddab84731b` on `work/r14-c09-compatibility` contains P07, P08, P09, P11 and P12. Total Exposure `87387e7` is already an ancestor. Expanding Bloom `1188000` composed cleanly with the three-source rehearsal. Each original review range stays fixed.

Cold import and **496/496 GUT tests with 21,924 assertions** passed. The Windows Player passed the 283-file pack audit and boot. The 26 cases below passed in both headless and rendered Windows Development exports. All 26 full receipt pairs matched their individual references, including the paired P07/P12 control. Use the fixture scenarios and command-line flags above and in the original handoffs. This is writer-side compatibility evidence. Independent review, separate native peer coverage and ordinary acquisition remain open.

| Directory under `.qa-evidence/C09/` | Cases | Manifest entries | SHA-256 of `evidence.sha256` |
|---|---:|---:|---|
| `expanding-5229cb3-all/` | 5 | 50 | `c93c38ff2ea475e1c4938226eb2f61ce33f0c9358f1e43dc643d84fda773976d` |
| `deepening-cracks-5229cb3-all/` | 3 | 22 | `9531158c4a4b54f1cfdc01add893456a7a5e8d52b79f83a7a58e48e47195f186` |
| `collision-5229cb3-all/` | 7 | 50 | `41d9431671409d41a140e23f088ac0a50b612f42614682c522ab27c8c49d6941` |
| `proportional-wrath-5229cb3-all/` | 5 | 36 | `eb0bb3211163983ca8ff5457178e4ec7e7d1827b2c51570652c4b01e51901a84` |
| `survival-instinct-5229cb3-all/` | 6 | 43 | `28e139a6059ce2a53c8ccab2c1ca902e833c4a1cce0177d72339d45cf246f4a6` |

## Combat and discovery on the same displacement

Writer rehearsal `c8312caefe942ddf27a8b78daaf4db566e2dbe0a` on `work/r14-cross-package` combines the [three-discovery encounter](WP21-converging-force.md#three-personal-discoveries-in-one-encounter), the five C09 sources above, and `dev` at `b4329d83697fc1dc74d71d305ad3c6b3e4a61c2b`. The combat kernel merge retains both the certified Collision Burst contact and the actual inward-displacement center. Future integration should retain both only for their qualifying motion, before Glacial Impact and the remaining downstream displacement consumers. The gate on each source still applies.

Run the Converging Force fixture with `impact`, `impact-open` and `impact-unearned`. The first arm gave its H05 caster one P11 through an ordinary reward offer. The tick-2 pull moved both targets, earned one W08 eligibility fact, and struck a resistant third body. Collision Burst damaged the brace and both pulled bodies. The open lane and unearned P11 controls each earned W08 and produced zero tick-2 burst hits. These are personal eligibility observations in a native controlled encounter.

The cold archive passed pinned Godot import, **509/509 GUT tests with 22,514 assertions**, the 291-file Windows Player pack exclusion audit and normal Player boot. All **63 native scenarios** passed in both headless and rendered modes, for 126 runs. Eleven fixtures covered Converging Force, Relentless Rhythm, Piercing Mastery, Battle Tempo, Shared Essence, Collision Burst, Glacial Impact, Expanding Wrath, Recovery Surge, Expanding Bloom and Total Exposure. All paired receipts matched byte for byte. Established cases reproduced the preceding batch or individual receipts, with the independent Glacial JSON compared by value. The three cross-package controls were new. The manifest index at `.qa-evidence/R14/cross-c8312ca.sha256` names and hashes all eleven evidence manifests. Its SHA-256 is `9e76437c4c1234662c5741637a3da42260248258e698471a6981b5521c0da4a4`.

The ordinary local `dev` revision `b4329d8` independently passed writer cold import, **489/489 GUT tests with 21,370 assertions**, the 281-file Player audit and boot using the corrected GUT wrapper. Its 14-file manifest under `.qa-evidence/WP01/dev-entry-b4329d8-r14/` has SHA-256 `d7f9a8c16c7697ae012656bf19687001a910f34ebcea8ce89aa1bdc81b12f2af`. The broader 509-test result belongs to the isolated branch.

## Summoner, Alchemist and Architect in one roster

Writer rehearsal `cddd7ab0bb3b593dd672807afd88f97d5c749ba8` on `work/r14-hero-composition` combines H06 `ce4c39971a615a0cbc65d53d8f4d44ea74d27c25`, H08 `9cfd8f4ce026c120712cb2129d93e7e625470f13` and H09 `2965728439c22119dacc4ca2d1d0009262d3e6b6`. Each hero retains its own catalog identity, eligibility and encounter setup. The rehearsal preserves the Cinder Transfer and Catalytic Reaction registrations, Death Bloom and Catalytic recipient cues, world object routing, and Shared Essence on the Familiar. The source candidates remain assigned separately for independent review.

The clean archive passed Godot 4.7 import, **493/493 GUT and 21,494 assertions**, the 285-file Windows Player pack audit and boot. Export the three Windows Dev scenes named in the individual handoffs and run the six [Architect](C05-living-formation.md), three [Summoner](C04-shared-essence.md) and three [Alchemist](C05-catalytic-reaction.md) arms at fixed 60 FPS with fresh headless and rendered profiles. All twelve pairs reproduced the corresponding original JSON values.

One additional `party` arm in `c05_formation_probe.tscn` assembled four seats with two Architects, a Summoner and an Alchemist. The two manual commands placed three members each at ticks 1 and 2. The first owner failed its cooldown recast at tick 3. A controlled 40-damage hit at tick 4 destroyed one of the second owner's members. At tick 8 the first seat saw four discs and the second saw five, with five members physically standing. At tick 181 the first formation expired and the second retained two members. At tick 182 both views and the floor agreed that zero remained. Both recipient views went through the same generation's serialized frame path in one process. Multi-device play and hostile AI damage remain open.

The 120-file manifest in `.qa-evidence/R14/hero-cddd7ab-r14/evidence.sha256` has SHA-256 `76d00f58d1124746b59d33ed564e709057c966e1d54032c99ba145f58c4a78ea`. The paired party receipt has SHA-256 `a95aeee4a1d720c3500dd91c7087388d3600405673ef6b77224c8e1f9072d4a2`. The tick-8 rendered capture has SHA-256 `ad2dd226713cee4c648e629e3db7dbf87854564920cb3151fd5ab4dd660d5ec8`.
