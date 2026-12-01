# C09 Recovery Surge

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `cf5cafd84569e5be88ab1e420b58aa665ac88426`.

Exact cold import, 488/488 declared GUT cases and Windows Player audit and boot passed. Five native pairs matched. A qualifying crossing reached 25 HP and the subsequent Sword hit restored the hero to 36.50, visible in the rendered capture. The rank-four and above-threshold controls ended at 33.05 and 34.05 respectively. The independent signed-error probe distinguished equal represented HP, refused rearm one eighth of a tick early, then accepted the exact cooldown boundary. It measured the extra recovery fraction as 3/20 before the exact duration end, with expiry at the boundary. See `combat-surge/native-summary.json` and `combat-surge/adversarial.log`. Run `combat_review.py surge`. Legal acquisition, peer proof and higher integration remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c09-recovery-surge)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

Codex owns the P07 rank-five crossing, cooldown and temporary conversion rate on `work/c09-recovery-surge` from R12 integration `8c690f79beed63ec735a208b1c2ce61250eb35fc`. Antigravity/Gemini independently reviews. This uses the reviewed Survival Instinct rate, actual HP posting and finite passive recovery limit. [P07](../GDS.md#catalog-p07) · [C09](../IMPLEMENTATION_PLAN.md#c09)

Compare the exact threshold, a near miss, re-crossing before and on the cooldown boundary, the last active tick, a lethal hit, and paid HP. Verify that the increased rate applies only to eligible HP damage. The GDS records the provisional values for later owner playtesting. Evolutions, ordinary encounter acquisition and separate native peer coverage remain open.

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..cf5cafd84569e5be88ab1e420b58aa665ac88426` on `work/c09-recovery-surge`. Challenge the exact HP crossing with equal displayed values on opposite sides, a paid HP crossing, the final active tick, re-entry on the first cooldown-eligible tick, and life reset. Confirm the temporary conversion still requires eligible actual damage and respects the existing finite per-hit maximum.

The exact archived source passed a cold Godot 4.7 import and all 488 GUT tests (21,359 assertions). The native Player export passed the 281-file pack audit and boot. All five Windows Development scenarios passed headless and rendered with matching receipts. In `surge`, incoming damage reached 25 HP at tick 7. HP remained there until the outgoing Sword hit at tick 61, when HP reached 36.50. The rank-four control recovered to 33.05. The above-threshold rank-five control started the hit at 26 and recovered to 34.05. The rendered frame shows 36.50 HP. The `four` and `critical` receipts also match the independently reviewed R12 controls.

Evidence is under `.qa-evidence/C09/survival-instinct-cf5cafd-r14/`. The 50-file SHA-256 manifest digest is `722b2b8de158c2b258d4b3f4d69af608e0842165397bce8cc2cdbd0028a231b0`. GUT XML digest is `c0ac699c9d0f6c34ad0d9be41030518c6a12dc2419cd599d3b51375544b5dcd7`. Re-run the repository import and GUT wrappers against the exact candidate and export the P07 development probe with arms `surge`, `above`, `no-surge`, `critical` and `four`. Values remain provisional for later playtesting. Ordinary acquisition, evolutions, and separate peer coverage remain open.

## Authenticated Recovery Surge writer claim

**RELEASED FOR REVIEW.** Codex owned the Development-only native P07 peer witness on `work/c09-recovery-surge-peers` from `94630ce44ba82efe5737db4fbc3a8c8a5068db60`.

## Authenticated Recovery Surge review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the assigned non-writing reviewer reviews `94630ce44ba82efe5737db4fbc3a8c8a5068db60..1763492485ce8d177bc2345fddbfebc84ebfeed1`. The witness uses the existing authenticated status fixture and controlled starting entitlements. It checks cast placement, owned damage, and the same closed HP on the authority's guest projection and the independent guest's decoded view. Challenge reversed roles, own versus teammate health, one unit above the activation threshold, and the rank-four control. The production rule keeps its earlier scoped approval.

Pinned cold import, **551/551 GUT** with 27,261 assertions, the 299-resource Windows Player audit and isolated boot passed. All six authentic host/guest case pairs agreed across headless and rendered modes. A duelist hit at tick 7 lowered the rank-five caster to 25.00 HP. Recovery began only with the owned Sword and Bleed damage at tick 61, reaching 36.50 HP. The 26.00 HP control reached 34.05 and the rank-four 25.00 HP control reached 33.05. The non-casting teammate stayed at 100.00 HP in all receipts. Each pair admitted one guest and drained with one departure. The guest caster acknowledged its additional movement action. Both prior rank-two Lingering Essence controls, Burn and Chill with a guest caster and Bleed with a host caster, passed in both render modes. The inspected guest-caster frame shows the recovered HP and the unaffected teammate.

The 152-file `.qa-evidence/R20/recovery-surge-verified/evidence.sha256` hashes to `7b3c69f31ff23557c5b5f917735b0f2166048043fd64ee9f056a9ba21187f1b0`. The six-case `native/matrix.json` hashes to `c6dcb4eadb2ee7c17a3ead5a63df6c4b4cb97ede0079734f4af7ad5055b78127`. Reproduce pinned import, GUT and Player checks. Export the Windows Dev entry `res://dev/fixtures/c09_recovery_surge_peer_probe.tscn`, then run `tools/qualification/verify_c09_recovery_surge_peers.py <game.exe> <empty-evidence-directory>` with the existing local enrollment fixture. The original single-process timing adversary retains its own scope. Ordinary acquisition and evolutions remain open.

<a id="independent-r20-antigravity-disposition"></a>

## Independent R20 disposition (Antigravity/Gemini, 2026-12-01)

**APPROVED WITH NON-BLOCKING LIMITATIONS**. Tested `94630ce44ba82efe5737db4fbc3a8c8a5068db60` → `1763492485ce8d177bc2345fddbfebc84ebfeed1` (zero `src/` edits; cold import, 551/551 GUT / 27,256 assertions, 299-file Player audit/boot). Full `verify_c09_recovery_surge_peers.py` matrix passed with byte-identical `matrix.json` digest `c6dcb4eadb2ee7c17a3ead5a63df6c4b4cb97ede0079734f4af7ad5055b78127`, 12 valid PNG captures, and visually inspected `rendered-guest-surge/recovery-surge-61.png`. Preserve `_reward_power` alongside `_power_for`/`_hero_for`/`_fill_caster_slots` when integrating `c10_lingering_peer_probe.gd`. Private loopback scope; ordinary acquisition and evolutions remain open. [R20 review record](R20-independent-review.md#c09-recovery-peers)

## R20 integration on dev

**INTEGRATED.** The approved Recovery Surge authenticated witness entered `dev` at `888810c6c0ea3d28b5c06a914d4fbb97589d948f` with the [recorded writer regressions](DEV-INTEGRATION-R20.md#writer-regression-evidence). The [integration map](DEV-INTEGRATION-R20.md#integration-on-dev) links the verified composition to the exact independent source disposition. The package retains its remaining acceptance conditions.
