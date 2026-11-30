# Temporary independent Codex review

## Assignment and starting state

On 2026-11-30 the owner assigned this separate, non-writing Codex session to cover independent review while Gemini/Antigravity is unavailable. Prior reviewer dispositions retain their original attribution. Normal reviewer assignment resumes when Gemini/Antigravity is available. Acceptance criteria, qualification gates and the branch policy in [AGENTS.md](../../AGENTS.md) apply throughout.

The clean starting `dev` and local `origin/dev` both resolved to `2e05c6f81cecc80e6276888747ede5cfca1c3c6f`. Local `main` resolved to `3adf0e3d9fb55b7f2275015e564a55199fdc816f`. The R13–R16 tables in the [implementation plan](../IMPLEMENTATION_PLAN.md#plan-workflow) list 35 distinct exact source assignments. The R12 approvals, including C08 Adaptive Prediction, are recorded separately as dispositions already made by Gemini/Antigravity. Branch-tip rehearsals and documentation descendants retain their own identities.

The verification order starts with the tool that qualifies discovery across the queue, then the candidates affecting offscreen equivalence, authenticated recovery and progression. Reviews are against named Git objects. Independent logs and disposable fixtures are under `.qa-evidence/temporary-codex-review-2026-11-30/`. This session owns this review record and its plan index. Production fixes and integration belong to the implementation writer.

## Review outcome

All 35 exact R13–R16 assignments have a disposition. Two checkpoints are **APPROVED**, 24 are **APPROVED WITH NON-BLOCKING LIMITATIONS**, and nine are **CHANGES REQUIRED**. The [writer correction queue](#writer-correction-queue) identifies the remaining re-reviews. [Eligible follow-on and package gates](#eligible-follow-on-and-remaining-package-gates) records where the writer can proceed.

## WP01 GUT script-load qualification

**APPROVED** · temporary Codex reviewer · base `fcae6776d5a70b318e517e6e014759a42fda48ef`, tested head `24053b6415249ac05e56a26bd8cf436ec42a8f1c`.

The [WP01 harness check](../IMPLEMENTATION_PLAN.md#wp01) requires a nonempty suite and propagated failure. The exact wrapper streams both engine outputs through one diagnostic check and preserves the separate intentional-failure probe. On pinned Godot 4.7, the historical broken source `6be7f1fd8bb90736a346e90a03e82ff942905029` reported 486 passing cases with a missing script. The base wrapper exited 0. The candidate exited 5 in both the log and console modes. An independent script with a typed assignment error inside a test reproduced the false pass on the base at 489 reported cases and was rejected at exit 5 by the candidate. A cold archive of the exact candidate completed all 489 cases, and the deliberate assertion probe recorded one failure and the expected probe success. See `wp01-gut/commands.txt` and the per-arm XML and logs.

This disposition covers the script-load correction already present on `dev`. Existing WP01 and downstream dispositions retain their original scope. Compare declared test methods with the JUnit inventory in subsequent candidate reviews.

## WP18 return trace verifier

**CHANGES REQUIRED** · temporary Codex reviewer · base `ef04b1eadcbc0851b8e69476d29ceb1ed864b92c`, tested head `84f681aec6e799b72971245a5de5543f4e5a32f2`.

WP18's acceptance and [QAS offscreen evidence](../QAS.md#qas-offscreen) require authoritative health and state at return. The fixture independently requires the re-entered guest to be living. The changed checker is shared by the live native driver and offline replay. All five candidate unit cases and 16 archived two-peer runs replayed successfully (four realms in headless and rendered modes, from both the original writer and R9 independent evidence sets). Independent copied-trace controls rejected a missing resident, a wrong entry position and a digest mismatch.

- **WP18-TR1 (High, evidence integrity).** The exact verifier returned exit 0 and `passed: true` after the authoritative guest row's HP was changed from `"20"` to `"0"` while preserving its arrival pose and updating the report's digest to the modified bytes. The verifier compares resident health but only the guest's realm and position. This contradicts the fixture's successful living return. Require the recorded guest state to corroborate the living return and add a rehashed-state negative control.
- **WP18-TR2 (Medium, rendered evidence).** A zero-byte `guest-scope/overworld-return.png` also returned exit 0 in rendered replay. Require a valid, decodable capture and exercise the corrupt-capture control. Visual inspection remains a separate evidence requirement.

Run the reviewer-owned `python -B .qa-evidence/temporary-codex-review-2026-11-30/wp18_return_review.py` in a fresh evidence directory. The review retained source file hashes for each original replay and never altered those inputs. See the reviewer evidence manifest below. This finding holds `84f681a` as a verifier checkpoint. The original R9 native dispositions stand. NF-04 and the WP18 package gate remain open.

## WP18 interrupted native rescue

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `d6793725d1837c7c7c02c1b779127d0ad47fc0c5`.

The fixture extends the approved ordinary guest-rescues-host path. [GDS §5.4](../GDS.md#gds-coop) and QA43 require a nearby living helper, retained channel progress after moving away and revival at the original body. The exact archive cold-imported, ran 460/460 declared GUT cases, and passed the Windows Player pack audit and normal entry boot. New headless and rendered Windows Dev runs used two authenticated local processes and separate profiles. The ordinary receipts matched each other at `6f154f0e80ffa1c4677efe904acabcebbdaee4ac009ba92ca4b71081dbe74da8`. The interrupted receipts matched each other at `144f46f879535137196564444f828e264ececdb6e250b3190bfcbc267fc51a20`. Both rendered guest captures were inspected at 960 × 540.

The authority started at tick 422, spent twelve paused steps with 120 units retained after the movement at tick 452, resumed at 464 and revived at 553. The ordinary control revived at 541. Body pose (197, 384), life two, six HP and host drain diagnostics matched the scoped expectations. Replaying copied native logs through the exact verifier rejected four independent controls covering lost pause progress, late resumption, disagreeing peers and premature revival. Run `native_review.py interrupt` and `rescue_review.py interrupt` from a fresh reviewer evidence directory for a new run.

The guest records the two transition ticks as the next tick after its decoded command-driving views. The authority records the actual interruption and resumed progress. The guest independently observes the 24-unit position after the pause and the final revival. This approves that evidence scope. Integrated verifier reconciliation, authored-world replay, additional rescuers and NF-04 remain open.

## WP18 host rescue of a native guest

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `3ccfa3c72e7775e657605de8ccf07e4ed69764bd`, tested head `7f31436866f8ee31a599314d68ce6fc5a56cdf2d`.

The candidate adds a Dev-only fixture that uses the existing admission, movement, authority, view and rescue owners. Its exact archive passed cold import, 489/489 declared GUT cases, Windows Player exclusions and boot. Two native processes repeated the reversed role and the ordinary control, both headless and rendered. The pairs matched byte-for-byte at `6d2e650be0309bf662daf8bf05cd3ff1bf52cd923036f11f4ae83143bdb5b951` and `6f154f0e80ffa1c4677efe904acabcebbdaee4ac009ba92ca4b71081dbe74da8`, respectively. The rendered guest captures show the guest body before rescue and revival at the same pose.

The authority confirmed guest movement acknowledgement 1 before the guardian's lethal hit at tick 70. The guest decoded the living host's party state while the host's actor was hidden in the other realm. The host entered at tick 371, failed the 69-unit click, then approached to 20 units and began at 422. Both roles reported revival at 541, six HP and the original body pose. Copied-log negative controls rejected a lost range refusal, a visible remote actor and a channel shortened by one step. The common driver treats both directions as a generic rescue. It accepted a copied receipt with the target label changed in both logs. The reviewer independently required both exact role labels and guest acknowledgement on the new native receipts. Preserve that check when integrating the role-reversed fixture. Run `native_review.py rescuer` and `rescue_review.py rescuer` for a fresh reproduction.

WP18 remains in progress. Neither rescue checkpoint establishes authored-world or dense host qualification, additional rescuers, or event advancement.

## WP23 sealed local identity publication

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `d68a235565cc8b1744e0e1a61a3ce311151ca7ee`.

The [native pairing policy](../TDS.md#tds-security) requires a persistent original signer and an independently pinned certificate. `ProfileIdentityFile` authenticates the sealed image before staging, reads back the written bytes and uses the ciphertext digest as the selection. Reopen checks this exact digest and the external profile, signer and certificate. Its full exact archive passed 488/488 declared GUT cases, Windows Player exclusions and normal entry boot.

Two independent Windows Dev repetitions each launched two same-image publishers and a separate cold reader. Each pair produced one exact selected image. A changed selected file refused cold reopen and repeat publication with the existing bytes preserved. Both authenticated seat roles completed the established private-loopback exchange. Both receipts matched `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc`. The reviewer-owned probe separately refused wrong signer, certificate and wrapping key, and rejected an authenticated reseal of the same identity substituted at the earlier digest. Republication preserved the substituted bytes. See `wp23-identity/adversarial.log` and both native receipt directories. Run `native_review.py identity` for a fresh independent run.

This is a local selected-image checkpoint. The caller still owns trusted reference selection and wrapping-key custody. Production credential custody, power-loss durability, and whole cooperative entry and original-host recovery retain their existing gates.

## WP23 pinned guest socket lifecycle

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `548eed76468c0b351ed44010b739be275589533c`.

The TDS requires timeout fencing for native admission. The candidate passed all 489 declared GUT cases, pinned import, Windows Player exclusions and normal entry boot. Fresh separate Windows Dev processes reproduced each of the manual, scheduled, raw, earned-automatic and earned-manual exchange arms with role reversal. Native award application, replay suppression and orderly departure passed those witnesses.

**WP23-GS1 (High, admission deadline).** `NativeSessionGuest.pump()` checks the deadline before polling the link. Its frame handling can then accept READY after the deadline and leaves the guest admitted. The included test checks a deadline already elapsed on entry. The review injected a local event source into the exact adapter, set a 60 ms deadline and returned a normal READY event from polling after 120 ms. The batch reported `admitted=true`, `ready=true`, and left the link open. Immediate READY passed, a deadline already elapsed before the pump failed closed, and the wrong-generation control failed closed. This was a defensive timing check on a local test double. The native runs used normal protocol messages on loopback.

Keep deadline fencing active until READY is accepted. Add a regression for a poll that spans the deadline and repeat the native controls. See `wp23-guest/adversarial.log` and `guest_review.gd`. Reclaim storage, cooperative assembly, WP24 recovery and cross-host verification remain open.

## WP18 exact integral damage posting

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `f441a783d56587246533a4fb37af4659a6c36866`, tested head `fa1513c4512e0723b065f7aea996c70c4839492c`.

The [numeric posting rules](../TDS.md#tds-quantities) require exact branch outcomes at the thresholds. The specialized mitigation ratio cancels only when the recorded operands make that exact. Exact zero-error whole pools compare their whole debit directly. The reviewer checked 196 formula vectors and 81 threshold vectors against a Python rational oracle on both Git trees. Cases straddled the int64 limit, used widened coefficients and 100-digit quantities, tested quarter-unit adjustments on either side of equality, and checked that exact debits preserve an existing signed error and its earlier snapshot. Both trees matched all expectations.

The exact head had 491/491 declared GUT passes, clean Windows Player exclusions and boot. The WP04 amount, ledger, workload and mixed-layer validators passed, including 2,223 headless and 360 rendered mixed-layer histories. The exported WP09 driver produced the same 99 postings at budgets 180, 1 and 11, with the established trace `e7817cb5bc1fbac22d27b8ca9f4b0ef7131e39ef795cc7d123c5d756bb003924`.

Four native base/head pairs and four interleaved same-binary pairs on this host preserved the 54-body, 120-tick trace `c862244bf06de589712aa71df3a93c89a85e0b933206c853c13cb7668cb23cce`. Median run p95 went from 22.643 ms to 17.578 ms. Median paired gain was 5.493 ms and the median absolute same-binary p95 difference was 0.479 ms. All candidate run p95s exceeded 16.667 ms. The largest candidate step was 23.432 ms. Headless, rendered full-view and switched-view traces matched, with both 960 × 540 rendered captures inspected. See `wp18-posting/oracle-summary.json` and `wp18-posting/dense-summary.json`. Run `numeric_review.py` for a fresh paired run.

Approval covers the arithmetic and measured controlled workload on this exact source. Recheck the relevant numeric and timing cases on the resulting integration. NF-04 full-load native qualification and event advancement retain their existing gates.

## C24 released container stock

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `f6849fdb7dff59d016589410c5c7861b59ab590c`.

Finite stock follows the place's owning realm and survives a revisit under [GDS world rules](../GDS.md#gds-world) and QA57. The exact archive cold-imported, passed 462/462 declared GUT cases, and passed the Windows Player audit and boot. Three separate Windows Dev processes per mode released, collected and reopened the spent Silent Garden cache. A wall blocked the live collector. Clearing it allowed one eight-unit collection, and the third process refused ID reuse and a second collection. Headless and rendered receipts agreed. The separate collapse control retained the tick-2 warning and tick-38 contact with the arriving body. The 960 × 540 capture showed the warning, covered body and entrant.

The independent probe reopened the released file in another realm instance. It rejected the absent collector, missing shape, stale live revision and stale checkpoint, accepted the exact collectible and rejected a competing second field. The source snapshot stayed detached from the spent copy. See `c24-stock/native-summary.json` and `c24-stock/adversarial.log`. Run `c24_review.py stock`.

Pre-change realm images remain readable. They contain only the facts saved by their original schema. The approval covers the physical stock component and one-time collection. Personal wallet settlement, full authored object reconstruction and joined ownership remain with their existing consumers.

## C24 fixed-step object contact ordering

**APPROVED** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `482f1316577a148d764c313282de831b6a97f089`.

The [spatial ordering and finite-claim rules](../TDS.md#tds-space) require certified contact order before posting. The candidate groups equal instants, copies the contact's cause and impact observations, and retains a refused group while due earlier work is serviced. Cold import, 464/464 declared GUT cases and Windows Player audit and boot passed. Four fresh native runs reproduced the headless and rendered impact and route cases. The compound tip selected mover shape 2, credited the host, dealt 48 damage, displaced the receiver by 16 units and emitted zero resting impacts. The route witness retained an open rescue approach. The two rendered end frames were inspected.

The independent probe refused a full interval ending in an uncertifiable contact, then settled reverse-supplied valid contacts as 2 followed by 3 after mutating the original later proof and amount. A second already-planned cursor could neither consume the posted first group nor advance through it. See `c24-contacts/native-summary.json` and `c24-contacts/adversarial.log`. Run `c24_review.py contacts`. The host motion owner, resampling after earlier causal changes, and creature HP/control consumers remain separate acceptance scopes.

## WP21 native starter rewards

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `fb8d4842c489066b2ca176ed0fdebd5221216b33`, tested head `37a92a6ee6acf07cdc6c0911254eb48b3d2e4bc6`.

QA01–QA04 and [GDS progression](../GDS.md#gds-xp) require a closed earning occurrence and one frozen personal choice. The source awards the shared experience from the original enemy placement at the closed frontier, draws into each initialized seat's existing queue, and feeds that same queue to combat. The exact archive cold-imported, passed 490/490 declared GUT cases and passed Windows Player exclusions and boot.

Seven fresh solo shell runs included headless, fixed-rate rendering and an additional real-time render at a 60 FPS cap. The initial unseeded offer froze at tick 1. Normal viewport input moved with the panel open, dismissed and reopened the same offer and selected at the next tick. The native evidence includes a delivered Sketch Familiar and Spectral Lance from actual offers. All seven cold processes read six common currency and a clear activity marker. The original WP23 solo control still entered a second run and reopened correctly. The rendered reward panel showed the frozen choices over the running encounter.

The independent compensation request while a legal option remained resolved to `STALE_OPTION`. Both frozen offers survived, no shard was granted, and a subsequent legitimate selection spent only offer two. See `wp21-rewards/native-summary.json`, `wp21-rewards/real-time-rendered/receipt.json` and `wp21-rewards/adversarial.log`. Run `progression_review.py starter` followed by the real-time reward arm in `progression_followup_review.py`.

The scope is XP earning, freeze and the solo choice adapter. Several starter-catalog powers still await their delivery checkpoints. Full eligible power delivery, cooperative selection, recovery of a running offer queue and ordinary career balance remain open.

## WP21 Piercing Mastery signed settlement

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `e6afc6a097b587a4d500606c469f17583018e783`, tested head `9d04a813f2b3742224c28936976f7e6b2b69ef87`.

The [durability contract](../TDS.md#tds-save) requires an original authority binding and exactly-once application. This candidate adds a Dev-only fixture and driver over the R12-approved W04 eligibility and signed grant interfaces. The cold exact archive passed 489/489 declared GUT cases, Windows Player exclusions and boot. Native runs repeated refusal, process interruption on both sides of COMMIT, and screened, off-axis and unlearned lanes. Before COMMIT the state remained at the original tick-zero frontier. After COMMIT replay produced a duplicate at generation 4. Original aligned hits at 6 and 9 closed the eligibility at tick 10, and each valid run purchased once for 24 from the controlled 30 and read six with W04 prepared in a cold process. The original four eligibility arms matched headless and rendered, including the aligned two-target frame.

The independent signer control provisioned two disposable runs with different generated signers. Replacing the first fixture's local signer reference with the second refused cold replay and preserved generation 3 with no claim. Restoring the original signer allowed exactly one signed claim and the controlled purchase. See `wp21-piercing/native/receipt.json`, `wp21-piercing/native-summary.json` and `wp21-piercing/different-signer/receipt.json`. Run `progression_review.py piercing` and the opposing signer arm in `progression_followup_review.py`.

The witness starts with a fixture-certified offer and controlled wallet. This disposition covers the local settlement and original-frontier replay. A lawful production route that acquires Lance and reaches two suitable targets, cooperative issuance and full original-host recovery retain their gates.

## WP25 registered realm trials at final gateway

**CHANGES REQUIRED** · temporary Codex reviewer · base `4f40b2c6903f96609b8cee3a9038b5e691de08da`, tested head `c1885d15b1f90696a389bfb0b22090e9f24e3cef`.

PR11 and [QA49](../QAS.md#qas-scenarios) require a closed transfer and retained declared activity outcomes. The exact archive passed 489/489 declared GUT cases, Windows Player audit and boot. Headless and rendered native gateway receipts matched. At tick 90,000 the registered active trial stayed in the old scope while the transfer waited, then reset once on commit. The authority component reopened the same outcome. The candidate's GUT tests also covered the old snapshot form and a refused SQLite write.

**WP25-GT1 (High, trial ownership and gateway availability).** The trial registration verifies run and epoch. Two independent fixture parties sharing the restored run and epoch satisfied that check. The exact candidate accepted the other party's trial into its registry, then rejected a valid local final-gateway interaction because the trial belonged to a different party instance. With the same route and interaction and no mismatched registration, the gateway entered and advanced the epoch. The accepted mismatch left the existing authority at epoch 1 with result REFUSED. There is no public way to remove the accepted mismatched trial from that roster. Reject the mismatched owner before it enters the registry, or otherwise ensure that a stale registry reference cannot strand the legitimate transfer.

See `wp25-trials/adversarial.log`, `trial_review.gd` and `wp25-trials/native-summary.json`. The registered trial checkpoint awaits correction and independent retest. WP25 remains in progress.

## WP25 early Observatory gateway across native peers

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `2128aad26ce73e84e02bdcc50c380740de162b3d`.

The exact archive passed 486/486 declared GUT cases, Windows Player exclusions and boot. Two separate native peers completed both the early and ordinary gateway arms in headless and rendered runs. The early guest received the aligned gate at tick 7 and used that reported point. Both receipts closed arrival at tick 8, with the downed host and its wait preserved, epoch 3, movement acknowledgement 2 and 17 currency settled once. Premature entry, duplicate conduit use, the blocked commit and the stale interaction took their intended paths. Both rendered early captures were inspected. The ordinary control retained arrival at tick 90,000.

Independent copied-log controls rejected a premature entry, a 34-unit double payment, lost body wait, stale world epoch and an early receipt submitted to the ordinary mode. See `wp25-early/independent.json`. Run `progression_review.py early` and `early_gateway_review.py`. The setup includes staged approach positions. This disposition covers the authenticated gateway checkpoint. The return-verifier finding, trial ownership correction, full cooperative assembly and boss activation retain separate gates.

## WP21 Relentless Rhythm

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `cffbfa02c1d0d17f5a6f1927a5a5b2fcb730fb97`.

The [W06 rule](../GDS.md#catalog-w06) requires four distinct personal automatic activations that commit and deal actual hostile damage in the provisional inclusive 90-tick window. The exact archive passed 463/463 declared GUT cases and Windows Player exclusions and boot. All three native pairs matched. Sword plus Familiar qualified on four distinct commitments, while Sword alone and the blocked control earned no fact. The paired rendering showed the Sword sector and independent dart. The adversarial engine probe counted several damage pulses of one committed Tether only once, accepted the fourth activation at exactly +90 ticks, and refused it one eighth of a tick later. See `wp21-rhythm/native-summary.json` and `wp21-rhythm/adversarial.log`. Run `discovery_review.py rhythm`.

At composition, preserve original weapon-slot identity when Echo Strike shares W01. The scoped personal discovery does not settle a signed award or purchase.

## WP21 Converging Force

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `9ed1755ce4291388370fabe08ad43db6c2b318d4`.

The [W08 ability route](../GDS.md#catalog-w08) requires two distinct hostile bodies actually moving toward one Singularity center. Exact cold import, 488/488 declared GUT cases and Windows Player exclusions and boot passed. Six headless/rendered pairs matched. The independent distance check confirmed both bodies moved toward (160, 128), with the rear body moving 20.8 units in the normal case and 10.4 with resistance. The four opposing arms emitted no fact. The native qualified capture showed both bodies alongside the anomaly. The added engine probe rejected overshoot, a changed center and a derived delivery, then accepted the distinct second body at the original center only once. See `wp21-converging/native-summary.json` and `wp21-converging/adversarial.log`. Run `discovery_review.py converging`.

This qualifies the controlled H05 eligibility producer. Environmental Gravity Wells, legal acquisition, signed settlement, independent peers and the C46 gate remain open.

## WP21 Beyond the Boundary

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `b4f4f7ba42e6d4899fe9867ab7514349b145c4e5`.

The [P15 discovery](../GDS.md#catalog-p15) requires one eligible owned area attack to debit three distinct hostile bodies. Exact cold import, all 489 declared GUT cases and Windows Player audit and boot passed. Six native pairs matched. The screened Sword control reduced the hit count and produced no fact. A lawfully placed Staff sigil could still pay the screened body's actual damage within its area. An out-of-area body and an unplaced sigil produced no fact. The screened rendered Staff capture showed the effect spanning the wall while the screened body stayed hidden. Independent interleaved barrier-only hits from two owners remained separate, excluded an Echo slot contribution and gave one fact to each owner after its actual third body. A replacement life did not provide a fourth distinct target. See `wp21-boundary/native-summary.json` and `wp21-boundary/adversarial.log`. Run `discovery_review.py boundary`.

This approval is limited to the controlled eligibility producers. Full legal acquisition, separate authenticated native seats and durable award settlement retain their own evidence requirements.

## C08 Echo Strike Sword delivery

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `feeaf5af9906757ba9820d8a868c8722a8162443`.

The [GDS committed-effect rule](../GDS.md#gds-combat) keeps a scheduled Echo Strike eligible after death under its committed rules. The provisional [Sword copy](../GDS.md#catalog-p10) repeats the release payment and discards a replaced life. The exact archive passed 489/489 declared GUT cases and Windows Player audit and boot. Seven headless/rendered native pairs matched for ordinary and paired Sword, unlearned and late-wall controls, fixed and adaptive aim, and Time Fracture compression.

**C08-ES1 (High, committed attack lost on death).** The reviewer used the exact Sword path, selected rank-one Echo and supplied no release resource cost. A successful attack at tick 1 queued a copy for tick 25. In the living control the target went from 80 to 70 HP. With only a lethal hit to the owner at tick 2 added, the owner remained at zero HP in the original life, and the same reachable target stayed at 80 HP. `StarterCombat._advance_sword_echoes()` discards the scheduled copy when `actor.is_alive()` is false, before any release checks. Preserve same-life committed eligibility and its release-payment contract. Recheck dead-owner delivery, an explicit payment refusal, and replacement-life retirement independently. Keep the original-weapon occurrence checks when composing with Tempo or discovery.

See `combat-echo/independent-gut.log` and the reviewer-owned `echo_review_probe.gd`. Run `combat_review.py echo` for a cold rerun. C08 remains in progress.

## C08 Sharpsight rank four

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `04462cacb0c3993578696e9fb75459f0580c180a`, tested head `1e7a10c199f87d6a8166778b18385becc7d0a13c`.

The [P06 rank-four rule](../GDS.md#catalog-p06) extends the bounded launch-time look-ahead without steering the arrow in flight. Exact cold import, 487/487 declared GUT cases, and Windows Player audit and boot passed. Five native pairs agreed. The long-window arrow launched at 61, hit at 73 and took the target to 52 HP. The shorter-window and reversal controls preserved the expected projectile behavior. The rendered capture showed the committed aim ahead of its target. The independent geometry calculation checked leads of 18 and 39 units for ranks three and four, a 7.5-unit reach-bound lead, the same 39 at 100 times the capped acceleration, and zero acceleration lead without a second sample. See `combat-sharpsight/native-summary.json` and `combat-sharpsight/adversarial.log`. Run `combat_review.py sharpsight`. Ordinary acquisition, rank five and separate native peers remain open.

## C08 Battle Tempo ranks one and two

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `55a0438b7b295e79d4656a424dcb464ab52c7fb1`.

The [P05 rule](../GDS.md#catalog-p05) raises the owner's automatic attack cadence from closed successful contacts. The exact archive passed 491/491 declared GUT cases and the Windows Player audit and boot. Eight fresh native pairs agreed. Rank-two Sword and Familiar issued at 1, 54, 101 and 148. The prepared-frequency control plus Tempo issued at 1, 45, 84, 123 and 162. Clear Familiar darts kept 12 units a step, and Lance kept 15. The covered case issued no damaging attacks or projectile cue. The rendered rank-two capture showed the separate Sword and Familiar attacks.

The independent cooldown oracle added exact step credit with three prepared rates and later expiration of the bonus. For 0, 1,375 and 3,333 prepared basis points it predicted first ready ticks 45, 39 and 34, exactly matching the production cooldown state. See `combat-tempo/adversarial.log` and `combat-tempo/native-summary.json`. Run `combat_review.py tempo`. Preserve the independently classified H06 rate owner and the original-weapon slot gate during composition, and rerun the published Echo/Tempo counterexample on the integrated source. Higher ranks, P01 compatibility, ordinary acquisition and peer play stay open.

## C08 Spinning Blade physical orbit

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb`.

The exact archive passed 489/489 declared GUT cases and Windows Player audit and boot. Nine headless/rendered native pairs matched. Controlled physical motion, cover, paid cycles, shared per-target contact interval and rank-five speed matched the P01 scope. The Twin render shows both blades and the independent Sword sector.

**C08-SB1 (High, recipient snapshot availability).** A synthetic but valid closed view with 18 visible enemies and 31 mandatory cues serialized and decoded at 4,093 bytes under the 4,094-byte encounter payload cap. Adding one optional Blade cue made `RecipientView.pack_encounter()` return an empty payload. The candidate limits optional cues by record count in `EncounterViewCodec.fields()` but does not shed them when the serialized byte cap is reached. Keep the valid scoped snapshot and its essential geometry available when a Blade cue crosses the byte limit. Repeat the optional-cue tolerance and byte-boundary controls as well as the native physical witnesses.

See `combat-orbit/adversarial.log` and `orbit_review.gd`. Run `combat_review.py orbit`. The packet finding holds this checkpoint. The Sword counter, other inheritance and full P01 qualification remain open.

## C09 Total Exposure

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `97790ea21b4475dfbf9f5b751be6e60d4ebeb5af`, tested head `87387e7a38b3e0d986b715264709e4394afa08b5`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. Three native pairs agreed. Rank-five Fracture matched rank four through the first three hits, then dealt the fourth hit against the strongest active Exposure, ending at 355.06491 HP against 356.829616. The rendered rank-five capture identified the Fracture application on the target. The independent two-owner probe staggered fractional expirations and confirmed Exposure remained 1,500 basis points until the last active full stack expired. Mitigation stayed capped at 3,000 while either full stack remained, then dropped to zero. See `combat-exposure/native-summary.json` and `combat-exposure/adversarial.log`. Run `combat_review.py exposure`. Preserve PR10 pre-state in integration with P16. Ordinary acquisition, evolutions and separate native seats remain open.

## C09 Expanding Bloom

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `11880007491745cc279fdba7a7a82b912ef1a9fd`.

Exact cold import, 486/486 declared GUT cases and Windows Player audit and boot passed. Five native pairs verified the fixed-radius, expanding-rank, rank-four, rank-two and covered controls. The expanding cases reached all seven bodies. The rank-four render showed successive distinct rings out to radius 64. The independent branch calculation confirmed rank-four radius advanced from 40 to 64 in four steps, while damage reached its 28-point cap after the third increase and stayed there on deeper steps. See `combat-bloom/native-summary.json` and `combat-bloom/adversarial.log`. Run `combat_review.py bloom`. Keep fresh-root isolation and ordinary acquisition and peer gates.

## C09 Expanding Wrath

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `02b548e070c4418b10ea0b439f4814cf672e9a9e`.

Exact cold import, 487/487 declared GUT cases and Windows Player audit and boot passed. Five native pairs verified the cooldown hit, actual extended reach, rank-four and resting controls. Only ticks 19 and 79 released pulses, and the outer creature was reached only at the 64-unit radius at 79. The rendered frame showed the outer target on the expanded ring. The independent fractional test held the accumulated reach just before the inactivity boundary, decayed one stack at the exact boundary and retained the 72-unit cap. See `combat-wrath/native-summary.json` and `combat-wrath/adversarial.log`. Run `combat_review.py wrath`. Composition with the other C09 changes and ordinary acquisition and peer proof remain open.

## C09 Recovery Surge

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `cf5cafd84569e5be88ab1e420b58aa665ac88426`.

Exact cold import, 488/488 declared GUT cases and Windows Player audit and boot passed. Five native pairs matched. A qualifying crossing reached 25 HP and the subsequent Sword hit restored the hero to 36.50, visible in the rendered capture. The rank-four and above-threshold controls ended at 33.05 and 34.05 respectively. The independent signed-error probe distinguished equal represented HP, refused rearm one eighth of a tick early, then accepted the exact cooldown boundary. It measured the extra recovery fraction as 3/20 before the exact duration end, with expiry at the boundary. See `combat-surge/native-summary.json` and `combat-surge/adversarial.log`. Run `combat_review.py surge`. Legal acquisition, peer proof and higher integration remain open.

## C09 Collision Burst

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `887eac7ddf037b03d598819e55f131dae22c2058`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. Seven native pairs covered creature, solid, tangent, unobstructed, resisted and unearned contact plus the base-rank control. The render showed the solid impact ring and Sword cone. All seven headless Glacial regression receipts on this tree matched the earlier independently approved JSON values. An independent scalar check confirmed the 32-unit speed cap and separate rank-five solid multiplier.

**C09-CB1 (High, recipient snapshot availability).** The candidate adds P11 as an optional cue. On its own exact tree the decoded 4,093-byte control view fit under the 4,094-byte limit. Adding a single optional impact cue made packing return zero bytes. This reproduces the same serializer boundary as C08-SB1 through the new P11 presentation. Preserve essential state and collision cues according to the budget before clearing this checkpoint. See `combat-collision/byte-budget/adversarial.log`, `collision_packet_review.gd` and the matching native receipts.

## C04 Shared Essence

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `ce4c39971a615a0cbc65d53d8f4d44ea74d27c25`.

Exact cold import, 463/463 declared GUT cases, Windows Player exclusions and boot passed. Summoner, ordinary hero and covered headless/rendered pairs agreed. The Summoner's Familiar launched at 1, 59 and 114. The second dart retained its 8.4 damage snapshot across the owner's later Sword hit. The ordinary Familiar kept two eight-point hits and cover prevented both weapon and Familiar damage. The tick-62 render showed the committed dart between owner and target. The independent fractional-contact probe retained one original main-weapon stack through the last eligible integer sampling tick, excluded the copy slot and foreign ownership, and rejected an older group replay and a new life. See `combat-essence/native-summary.json` and `combat-essence/independent-gut.log`. Run `combat_review.py essence`. Compose the separate Familiar timing with Battle Tempo and repeat launch-damage snapshots. Guardian, Summoner manual, discovery and peer scopes remain open.

## C05 Living Formation

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `2965728439c22119dacc4ca2d1d0009262d3e6b6`.

The exact archive passed 488/488 declared GUT cases, Windows Player exclusions and boot. Six native pairs agreed on placement, blocked and protected placement controls, cooldown and recast. The rendered view showed only the two unobstructed discs from the original three physical members.

**C05-LF1 (Medium, formation checkpoint validation).** The reviewer placed a legitimate formation at tick 1 and changed only its saved expiry from 181 to 301. The exact realm reader accepted it and the formation persisted at the original expiry. A second copied checkpoint changed one member to `vaultable=true`. The reader accepted that copy and restored the physical member as a vaultable blocker instead of its authored sealed category. The unaltered checkpoint expired correctly at 181. Validate the saved duration and collider category against the supported formation rules when restoring. Retest retained durability, missing destroyed members and both opposing checkpoint cases. See `combat-formation/adversarial.log` and `formation_review.gd`.

## C10 Lingering Essence on hero abilities

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `5cc5e2e821948832fe2cefcb86928eae71357a7f`.

Exact cold import, 487/487 declared GUT cases and Windows Player exclusions and boot passed. All twelve headless/rendered pairs matched for the three ranks and both arrival times on Time Fracture and Crimson Empowerment. The late rank-two Staff sigil landed at 129 with the same 24 damage as the unextended 141-tick control. The late rank-two Empowerment strike dealt 27 instead of 22 with 75 owner HP and the original cooldown. The inspected late field capture showed the active field and pending sigil. An independent duration check verified floor rounding for a seven-tick lifetime and saturation near the supported maximum. See `combat-manual/native-summary.json` and `combat-manual/adversarial.log`. Run `combat_review.py manual`. Preserve the duration snapshot and ordinary cooldown while composing deployments. Separate seats, ordinary acquisition and later P16 ranks remain open.

## C10 Lingering Essence on mine and tether lifetimes

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `e9f6f4ed1dce50e5f988497bab90bef45d79cbdd`.

Exact cold import, 488/488 declared GUT cases and Windows Player audit and boot passed. All nine native pairs agreed. The original mine still triggered at the respective rank-zero, one and two closing ticks 151, 185 and 220. It produced zero damage on one-step-later entry. The inspected tick-219 render shows the original mine behind its moving owner as the enemy approaches. The rank-two tether retained its cadence through the last pulse at 136, then started an independent link at 137. The independent charge sampled either side of a fractional close and confirmed expiry only after the exact endpoint. See `combat-deployed/native-summary.json` and `combat-deployed/adversarial.log`. Run `combat_review.py deployed`. Preserve Battle Tempo's placement clock when integrating. Ordinary acquisition, separate seats and full P16 coverage remain open.

## C10 Lingering Essence on Fracture stock

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `35585ab9f1bfed24d7aa483eda7eef554e8fccce`.

Exact cold import, 488/488 declared GUT cases and Windows Player audit and boot passed. Six matching native pairs covered the last eligible contact and the first expired contact at each rank. The returning Sword hit at 181, 226 or 271 used the active defense reduction and left 379.74359 HP. One tick later it read the original armor, left 380 HP and started a new stack. The tick-271 render shows the returning hit and Fracture mark. An independent two-owner fractional test held both stocks at the ordinary owner's exact expiry, retained only the extended owner's 750 basis points immediately after, and removed that stock only after its own exact deadline. See `combat-fracture/native-summary.json` and `combat-fracture/adversarial.log`. Run `combat_review.py fracture`. When composing with Total Exposure retain both the settled damage pre-state and commitment-time duration.

## C05 Catalytic Reaction

**CHANGES REQUIRED** · temporary Codex reviewer · base `1d7476fddd4d6352c07f0766d80f39e6584b8b8b`, tested head `9cfd8f4ce026c120712cb2129d93e7e625470f13`.

Exact cold import, 462/462 declared GUT cases and Windows Player audit and boot passed. Three native pairs verified the personal Burn/Chill reaction, Flame-only and Thermal Shock controls. Catalytic hits closed at 61, 121 and 181. Thermal Shock remained separate at 61 and 181. The tick-121 capture showed the catalytic cue on the affected target. An independent test refused a zero-potency Burn action and observed one catalytic child after the legitimate application. See `combat-catalyst/independent-gut.log`.

**C05-CR1 (High, recipient snapshot availability).** The candidate adds the optional Catalytic Reaction cue. A valid view with 18 enemies and 30 mandatory cues decoded at 4,033 bytes. The exact packer returned zero bytes after one optional catalytic cue was included, although the total cue count remained below its count limit. This is the same serialized-byte issue found in C08-SB1 and C09-CB1. Preserve the valid essential snapshot in this case and repeat the ownership and separate cooldown witnesses. See `combat-catalyst/byte-budget/adversarial.log`, `catalyst_packet_review.gd` and `combat-catalyst/native-summary.json`.

## C07 Glacial Impact across native seats

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `04e1d2bc6c1674d5e991b6541cf31647c64b3be9`, tested head `f390ec4b50164e855699c818fba47b77fef26713`.

Exact cold import, 489/489 declared GUT cases, Windows Player exclusions and boot passed. All 16 fresh authenticated runs produced matching headless and rendered receipts for both caster roles. On creature contact at tick 61, the displaced target reached 57 HP with the shatter at (139, 128). The receiver remained at (155, 128) with 100 HP and no Chill. The solid arm reached 54 HP with the cue at (131, 128). Tangency and Force-only reached 60 HP without a Glacial cue. The rendered creature and tangent captures show distinct shatter and Chill cues. Seven solo controls repeated on this source. An independent replay accepted the unaltered guest-caster receipt and rejected the same receipt with its final sample removed or the caster changed. See `peer-glacial/native-summary.json` and the paired runtime logs. Run `peers_review.py glacial`. This is controlled private-loopback evidence on the existing RP09 production path. Career acquisition and other rune paths retain their own qualification.

## C07 Bloodfire across native seats

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `af52805a234888b0d3b97f5e1cb2ee1af52e68cd`, tested head `f81f3018d12ae08263ed24ea7a2fbe0baa96fcce`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. All eight fresh private-loopback runs agreed in headless and rendered mode. The elimination closed at 61 and the guest caster's retreat was acknowledged at 62. The paired field remained centered at (120, 128) with radius 28. Its pulses at 91, 121 and the inclusive 151 boundary left the witness at 95, 90 and 85 HP. The Flame-only control preserved the same elimination and no field or witness damage. Both rendered guest-caster frames were inspected. Independent copied-log controls rejected a missing final sample and mismatched caster. See `peer-bloodfire/native-summary.json` and the paired logs and captures. Run `peers_review.py bloodfire`. This verifies the scoped authenticated RP04 path. Career acquisition and full cooperative performance remain open.

## C10 Lingering Essence Burn and Chill across native seats

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `c6f0830cc4c91f823aebb0c6c5b4f1e195177c1c`, tested head `395698631dbbe24ad2441e4598e3c324fb02b150`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. All twelve fresh authenticated runs paired exactly across render modes. One owned Sword hit at tick 1 preceded the retreat. The guest-caster path acknowledged the retreat. Ranks zero, one and two kept Chill through ticks 121, 151 and 181, respectively. Burn kept its first three pulses at 61, 121 and 181. Rank two received the last legal pulse at 241 and left the target at 149 HP versus 157 HP in the lower-rank controls. The inspected frames show the rank contrast at tick 161 and the rank-two Burn cue at 241. Copied-log checks rejected a missing final sample and incorrect caster. See `peer-lingering/native-summary.json` and `peer-lingering/matrix/`. Run `peers_review.py lingering`. Native Bleed, the remaining duration scopes and ordinary career acquisition remain open.

## C07 Cinder Transfer across native seats

**CHANGES REQUIRED** · temporary Codex reviewer · base `f489e807ba0e70531427f83b026c18a789f80c06`, tested head `e432e46d22f5a112a1ef7305c6ca18244a9e57a6`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. The six successful headless/rendered pairs matched after retries. In both caster roles, the clear arm reduced the receiver to 96.5 HP at tick 121 with the Burn cue. Tangency and Force-only kept the receiver at 100 HP. The reviewed guest-caster captures show the difference in receiver placement. Independent copied-log controls refused a missing final sample and changed caster.

**C07-CT1 (Medium, native witness timeout).** The first clear and tangent guest-caster rendered attempts failed the host verdict after both processes recorded the correct samples through tick 242 and the host recorded one orderly departure. The guest passed in both attempts. Each repeated arm passed. The Cinder fixture uses the base session probe's seven-second wall-clock deadline for both admission and the full rendered observation through host drain. The exact export reproduced the same host-only failure with a 250 ms delay after host readiness, a 2.222-second launch gap. Both peers agreed at tick 242 and the host recorded one departure, no seat loss and only scoped drain diagnostics. The no-delay control completed and drained. Delays of 2.45 and 2.65 seconds stopped after the tick-61 sample and before departure. Give the Dev observation and drain their own bounded time after admission, and repeat the full matrix and delayed-start controls on the correction. The existing solo RP08 production approval stands. This native witness awaits a reliable pass.

See `peer-cinder/native-summary.json`, `deadline-near-boundary.json`, `guest-clear-rendered/receipt.json` and `retry/guest-tangent-rendered-1/receipt.json` in that directory. Run the original matrix and `cinder_resume_review.py` for the retries, then `cinder_deadline_review.py` for the near-boundary control.

## Reviewer evidence manifest

The first seven dispositions have selected logs, receipts, captures and reproduction scripts indexed by reviewer-owned `initial.sha256` under the evidence root (99 files, SHA-256 `3802e1f235eaba114833147368894cc20acda2e4a0c34928408420d5be83dcef`). Native archives used pinned Godot `4.7.stable.official.5b4e0cb0f`, isolated profiles and disabled MCP runtime. Windows Player audits were run before using the disposable fixture entry scene for Windows Dev. Native peer checks used separate local processes on private loopback. The reviewed source SHAs and the individual receipts above identify the acceptance scope.

The first 25 dispositions include 19 scoped approvals and six candidates requiring corrections. Their selected independent receipts and captures are indexed by `through-25.sha256` (330 files, SHA-256 `9db15bf4a9fb22fe2ce9792fc17aea0802f09c06997116db4badf9c04ef56e3c`).

The review also verified 1,357 original file digests across 20 writer manifests. See `writer-manifests.json` and `writer-manifests-peers.json`. Three weapon-status regression runs passed under the hero-duration source. Seven weapon-status and Fracture regression runs passed under the Fracture-duration source. The reviewer-owned `evidence.sha256` indexes these receipts with the native and adversarial results above (589 files, SHA-256 `d835c9a425980ae818b64eb04453cccc57c7e0d9f479fb4dd14242164aeb01fc`). The queue audit checked every recorded base is an ancestor of its exact head, matched all 35 plan dispositions to the review record, and reverified all three reviewer manifests.

## Writer correction queue

| Candidate | Required retest |
|---|---|
| WP18 return verifier `84f681a` | Reject a rehashed trace with a dead returned guest and reject an invalid rendered capture. Repeat the four realm replays. |
| WP23 guest socket `548eed7` | Reject READY when polling spans its admission deadline. Repeat the timely and expired controls plus native departure and settlement. |
| WP25 registered gateway trials `c1885d1` | Reject a trial belonging to another party instance before it can strand a valid gateway transfer. Repeat the refused-write and reopened-outcome witnesses. |
| C08 Sword Echo `feeaf5a` | Preserve the scheduled same-life copy on death under its authorized payment rules. Retest same-life death, payment refusal and replacement-life discard. |
| C08 Spinning Blade `9c7a1ff`, C09 Collision Burst `887eac7`, C05 Catalytic Reaction `9cfd8f4` | Preserve a valid essential recipient snapshot when each optional cue crosses the byte cap. Use one shared serializer correction where applicable and repeat each effect's contact, privacy and cue witnesses. |
| C05 Living Formation `2965728` | Reject unsupported restored lifespan and vaultability. Retest legitimate expiry, member damage and missing broken members. |
| C07 Cinder Transfer native witness `e432e46` | Separate the bounded rendered observation and drain from the admission deadline. Repeat both caster roles and the delayed-start control. |

## Eligible follow-on and remaining package gates

Approved exact sources can enter their documented integration and retest sequence. The review identified the C24 stock and contact cursor as available for integration by the writer, along with scoped WP21 progression and discovery, WP18 rescue and arithmetic, the WP23 local identity image, the WP25 early Observatory fixture, and the approved combat checkpoints. On `dev` `8623417accbffb7629ae04e20e511e24b36c091d`, the read-only merge-tree check found that WP18 exact posting, WP21 starter rewards and the Piercing settlement fixture merged textually. The isolated C24, WP23 identity, WP25 early, WP21 discovery and C08 Tempo cases in that check overlapped tracked handoff records. C04 Shared Essence had source conflicts in the starter roster and encounter assembly as well. Preserve the current records while resolving those histories and repeat affected tests on the merged source. See `merge-tree-review.json`.

The reviewed checkpoints do not complete a parent package. NF-04 still needs authored-world replay and fully active native host qualification. The dense posting sample remained above the 60 Hz p95 budget. WP23 cooperative entry and production credential ownership, WP25 authored activity and arena outcomes, WP21 ordinary and cooperative progression, C24 live motion and durable pickup settlement, and the remaining combat inheritance and acquisition scopes still require evidence. The blocked downstream cards retain the prerequisites recorded in the plan.

Recommend a later cross-model audit of WP18 exact posting and the rescue evidence used by NF-04, WP23 sealed identity publication as it enters production custody, WP21 signed Piercing settlement, and C24 contact ordering on its integrated motion owner. Review the deadline and snapshot corrections with the same independent standard. Separate no-skip runtime qualification, native topology and saved-state compatibility from the checkpoint-level evidence when repeating these cases.
