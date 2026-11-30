# Temporary independent Codex review

## Assignment and starting state

On 2026-11-30 the owner assigned this separate, non-writing Codex session to cover independent review while Gemini/Antigravity is unavailable. Prior reviewer dispositions retain their original attribution. Normal reviewer assignment resumes when Gemini/Antigravity is available. Acceptance criteria, qualification gates and the branch policy in [AGENTS.md](../../AGENTS.md) apply throughout.

The clean starting `dev` and local `origin/dev` both resolved to `2e05c6f81cecc80e6276888747ede5cfca1c3c6f`. Local `main` resolved to `3adf0e3d9fb55b7f2275015e564a55199fdc816f`. The R13–R16 tables in the [implementation plan](../IMPLEMENTATION_PLAN.md#plan-workflow) list 35 distinct exact source assignments. The R12 approvals, including C08 Adaptive Prediction, are recorded separately as dispositions already made by Gemini/Antigravity. Branch-tip rehearsals and documentation descendants retain their own identities.

The verification order starts with the tool that qualifies discovery across the queue, then the candidates affecting offscreen equivalence, authenticated recovery and progression. Reviews are against named Git objects. Independent logs and disposable fixtures are under `.qa-evidence/temporary-codex-review-2026-11-30/`. This session owns this review record and its plan index. Production fixes and integration belong to the implementation writer.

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

## Reviewer evidence manifest

The first seven dispositions have selected logs, receipts, captures and reproduction scripts indexed by reviewer-owned `initial.sha256` under the evidence root (99 files, SHA-256 `3802e1f235eaba114833147368894cc20acda2e4a0c34928408420d5be83dcef`). Native archives used pinned Godot `4.7.stable.official.5b4e0cb0f`, isolated profiles and disabled MCP runtime. Windows Player audits were run before using the disposable fixture entry scene for Windows Dev. Native peer checks used separate local processes on private loopback. The reviewed source SHAs and the individual receipts above identify the acceptance scope.
