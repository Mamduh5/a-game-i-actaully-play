# C07 Cinder Transfer

## Writer claim

**RELEASED FOR REVIEW.** Codex owned RP08 on `work/c07-cinder-transfer` from `b244745126775a36461cc84ac8033a51de70f7b5`. Scope covered the owned Burn snapshot, bounded duration and potency, settled forced-contact consumer, and focused verification. RP09 keeps its separate review candidate. [RP08 and PR10](../GDS.md#gds-runes) · [Settled contact approval](C07.md#independent-r11-settled-forced-creature-contact-review-15290cb)

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `b244745126775a36461cc84ac8033a51de70f7b5..f8469d260d5f0f68d7819b0b0b159819929e4fb1` on `work/c07-cinder-transfer`. Production code is `0a07bfb1e0c3e666b737466283e7b185d84a06cc`. The isolated candidate depends on the R11 settled contact contract. The first certified contact can copy half of the force owner's pre-refresh Burn potency and remaining whole-tick duration to each distinct tied recipient. New Burn ticks use the received potency on the regular cadence. An existing same-owner Burn accepts only a stronger offer and retains its phase. A transfer preserves the donor schedule and delivers no direct damage.

- Pinned Godot `4.7.stable.official.5b4e0cb0f` passed cold import, **463/463 GUT** with 20,330 assertions, the 277-file Windows Player pack exclusion audit and isolated boot. The controlled tests cover the same-hit and same-instant restrictions, teammate Burn, Force alone, tangency, terrain cover, full resistance, a copy too short to tick, and weaker, equal and stronger receiver offers.
- All three Windows Dev arms matched in headless and 960×540 Compatibility. Ordinary Sword attacks landed at ticks 1, 61 and 121. The clear arm left the donor's Burn at 61, 121, 181 and 241 and gave the untouched receiver one 3.5 HP Burn tick and a Burn cue at 121. It retained 96.5 HP through 242. The tangent had no receiver tick or cue. Force alone produced no Burn on either creature. Both inspected frames showed the caster's committed strike and the cue placement at the relevant creatures.
- Reproduce with isolated profile directories, `GODOT_MCP_RUNTIME=off`, pinned cold import, full GUT and the ordinary Player export and audit. In a Windows Dev archive set the entry to `res://dev/fixtures/c07_cinder_transfer_probe.tscn`. Run `--headless --fixed-fps 60 -- <clear|tangent|force> <capture-directory>` and repeat rendered with `--resolution 960x540 --fixed-fps 60` in fresh directories. Challenge a valid collision at a timer edge, a stronger replacement on one owner beside another owner's Burn and tied compound members.
- The witness uses controlled rune ownership and local recipient-codec playback. Ordinary unlocks, separate native seats and dense qualification remain open. A source-only composition with RP09 `1177ee2` identified adjacent additions to `CombatKernel.Posting`. Retain both `cinder_offer` and `glacial_position` in the verified integration candidate. C07 stays **IN PROGRESS**.

| File under `.qa-evidence/R12-writer/c07-cinder-f8469d2/` | SHA-256 |
|---|---|
| `gut.xml` | `0b1ad2beee18c1ddce3a12ab0b5b527275be5499e68bb560de0e7fe4410cce5e` |
| `player-manifest.txt` | `fd799f479663e1d0fde528b4f38840c9db03a936f2a8294839faa9b7b95e70ee` |
| Clear `receipt.json` (both modes) | `6600446c41530cb632afdc294f47d3a90376162c1e0ba40fd69ace356dbca053` |
| Tangent `receipt.json` (both modes) | `2847fd5d2b10c4f0d4e74432d2e08110103e9353039adafac344159d9be83855` |
| Force `receipt.json` (both modes) | `b83a0c5a504074f0e679f0d23f5532e1145dab497a6bc0ebb7faf8a1d0babe68` |
| `clear-rendered/cinder-121.png` | `80839ad9306660398b795927fb664b00f0ba34af32c2fa82d88afdb162dd03b8` |
| `tangent-rendered/cinder-121.png` | `df5d001caf331db171a39b5f0f523cc0c7e38f077301e1fdeb89202c7e58a091` |

## Independent R12 Cinder Transfer review (f8469d2)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `work/c07-cinder-transfer` `b244745..f8469d2` (`f8469d260d5f0f68d7819b0b0b159819929e4fb1`).
- **Verdict:** **`CHECKPOINT APPROVED FOR INTEGRATION`** (no blocking findings).
- **Writer evidence verification:** All 4 tracked digests under `.qa-evidence/R12-writer/c07-cinder-f8469d2/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `f8469d2`: cold import passed; full GUT passed **463/463 (20,325 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `f8469d2:tests/unit/test_starter_combat.gd` onto base `b244745` failed (`rc=1`) before `equip_cinder_transfer()` and `CombatBurn.bounded_transfer()` existed.
  - Native `Windows Dev` fixture (`c07_cinder_transfer_probe.tscn`) executed across all 3 modes (`clear`, `tangent`, `force`) in both headless and `960x540` rendered runs: all 6 runs passed with byte-identical headless/rendered receipts (`clear` `1cf739a93f66...` transferring Burn at tick 121 for `receiver_hp_hundredths=9650` while preserving donor ticks `[61, 121, 181, 241]`; `tangent` and `force` transferring zero Burn). Visually inspected `clear-rendered/cinder-121.png` and `tangent-rendered/cinder-121.png`, confirming transferred Burn flames on the clear collision receiver and absence on the grazing enemy.
  - Independent adversarial probes (`adv_r12_c07_cinder.gd`, **5/5** checks, 0 script errors): confirmed multi-owner Burn isolation (displacing a donor carrying Hero A and Hero B Burns transfers only Hero A's Burn while preserving both donor Burns for all 3 ticks), zero transfer on a dead donor killed by the displacing hit, PR10 strictly-stronger-next-tick comparator (weaker transfer ignored, strictly stronger transfer replaces potency and remaining duration), clean skip when `offer.duration < period` on an unburned receiver without faulting, and no secondary force or self-replicating chain onto a third enemy.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `c07-cinder-f8469d2/gut-unit.xml` | `07687a24ecab591f136101d142afe3c962836cff3d414af40324b58812c7ca62` |
| `c07-cinder-f8469d2/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `c07-cinder-f8469d2/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `c07-cinder-transfer/clear-headless/receipt.json` | `1cf739a93f669be6e3723546319e9215f27eb99e31058a15cb38a4f690937932` |
| `c07-cinder-transfer/clear-rendered/receipt.json` | `1cf739a93f669be6e3723546319e9215f27eb99e31058a15cb38a4f690937932` |
| `c07-cinder-transfer/clear-rendered/cinder-121.png` | `80839ad9306660398b795927fb664b00f0ba34af32c2fa82d88afdb162dd03b8` |
| `c07-cinder-transfer/tangent-rendered/receipt.json` | `596f2f50005283b1fc195d225010e13375e3e52e8e77c8a12da445d927824dd7` |
| `c07-cinder-transfer/tangent-rendered/cinder-121.png` | `df5d001caf331db171a39b5f0f523cc0c7e38f077301e1fdeb89202c7e58a091` |
| `c07-cinder-transfer/force-rendered/receipt.json` | `19e99a34f61a9c5e73493aa89e55b74b74709442097c635c39d7b7e7c3702452` |
| `negative-counterexamples/c07-cinder-transfer.log` | `abe01e4aa58251307c50ee98d791f2dd56602d9a53b9b29080ed2c27f49bc694` |
| `adversarial-probes/c07-cinder.log` | `7096ad8a8cb7277c3f6ea002a8255c3bd10693d25f405d5d4b587e1d24fc5a66` |
