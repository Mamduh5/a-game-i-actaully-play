# C07 Glacial Impact across native seats

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `04e1d2bc6c1674d5e991b6541cf31647c64b3be9`, tested head `f390ec4b50164e855699c818fba47b77fef26713`.

Exact cold import, 489/489 declared GUT cases, Windows Player exclusions and boot passed. All 16 fresh authenticated runs produced matching headless and rendered receipts for both caster roles. On creature contact at tick 61, the displaced target reached 57 HP with the shatter at (139, 128). The receiver remained at (155, 128) with 100 HP and no Chill. The solid arm reached 54 HP with the cue at (131, 128). Tangency and Force-only reached 60 HP without a Glacial cue. The rendered creature and tangent captures show distinct shatter and Chill cues. Seven solo controls repeated on this source. An independent replay accepted the unaltered guest-caster receipt and rejected the same receipt with its final sample removed or the caster changed. See `peer-glacial/native-summary.json` and the paired runtime logs. Run `peers_review.py glacial`. This is controlled private-loopback evidence on the existing RP09 production path. Career acquisition and other rune paths retain their own qualification.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c07-glacial-impact-across-native-seats)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

## Writer claim

**RELEASED FOR REVIEW.** Codex owned controlled RP09 native peer qualification on `work/c07-glacial-peers`. The approved Glacial Impact consumers and the integrated WP32 authority and recipient interfaces are the production baseline. The change shares the existing solo fixture lane with a separate host and guest development witness and its verifier. [C07](../IMPLEMENTATION_PLAN.md#c07) · [Approved Glacial creature contacts](C07-glacial-creature.md#independent-r12-glacial-impact-creature-contact-review-1177ee2)

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `04e1d2bc6c1674d5e991b6541cf31647c64b3be9..f390ec4b50164e855699c818fba47b77fef26713`. The fixed-step host uses the shared Glacial lane and verifies that every damaging hit belongs to the selected caster. The guest submits an authenticated stationary command and compares actual scoped HP, Chill, pose and cue data through the production recipient codec.

The clean archive passed pinned Godot 4.7 stable `5b4e0cb0f` import, **489/489 GUT** and the **281-file Windows Player** exclusion audit and isolated boot. All **16 native peer runs** passed. For either caster, creature contact at tick 61 dealt 3 extra damage to the displaced enemy, leaving it at 57 HP and emitting the cue at (139, 128). The receiver stayed at (155, 128) with 100 HP and no Chill. The solid stop left the displaced enemy at 54 HP with the cue at (131, 128). The tangent and Force-only arms left the displaced enemy at 60 HP and produced no Glacial cue. In all eight pairs the headless and rendered receipts matched byte for byte. The 960×540 creature and tangent captures showed the shatter and Chill effects respectively. All ten repeated solo runs matched the original receipts. Host teardown emitted the previously scoped WP06 diagnostic.

Reproduce from the exact archive with clean import, GUT, isolated profiles and `GODOT_MCP_RUNTIME=off`. Export Windows Dev with `res://dev/fixtures/c07_glacial_peer_probe.tscn` as the entry scene. Run `python -B tools/qualification/verify_c07_glacial_peers.py <exe> <new-dir> --caster guest --arm creature`. Repeat with each caster and arm (`creature`, `tangent`, `solid`, `force`) and add `--rendered` for the rendering arm. Use the solo commands and all seven lane cases from the original RP09 record. Challenge the cue at the contact point, the recipient's untouched body and the opposing Force-only arm on the same wall. This witness uses controlled rune ownership and private native loopback. Legal acquisition and other rune pairs retain their own qualification.

Evidence is under `.qa-evidence/C07/glacial-peers-f390ec4/`. The 173-file `evidence.sha256` manifest hashes to `d22fab64571407e3590d10293620fc3bd5a9bae199efc1cec97f8ff5fd58fcd3`.

| File | SHA-256 |
|---|---|
| `matrix.json` | `2e4c26d718643195e8fb107ad2de1316bb2db1c0834d135e0a0ba2459a0f252a` |
| `gut.xml` | `39cb5a0b515cc0653e0e006de264fa2a6e2c72bd774f39c44c602d26ee72c1ce` |
| `player-manifest.txt` | `03eb100831e79065a247e7a9d2614c6370a8836021a58c329a15ab37448bae70` |
| `rendered-guest-creature/glacial-61.png` | `5d0cf71adbcdad7866cc58b6553730dd5769157564db84da660f72356cf1509a` |
| `rendered-host-tangent/glacial-61.png` | `b1dcca37d81ca44d792ef6ee4159291f94ac763c1996e97ad3d0b361a37a8c29` |
