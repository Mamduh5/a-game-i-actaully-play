# WP25 Registered trials at final gateway transfer

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `4f40b2c6903f96609b8cee3a9038b5e691de08da`, tested head `c1885d15b1f90696a389bfb0b22090e9f24e3cef`.

PR11 and [QA49](../QAS.md#qas-scenarios) require a closed transfer and retained declared activity outcomes. The exact archive passed 489/489 declared GUT cases, Windows Player audit and boot. Headless and rendered native gateway receipts matched. At tick 90,000 the registered active trial stayed in the old scope while the transfer waited, then reset once on commit. The authority component reopened the same outcome. The candidate's GUT tests also covered the old snapshot form and a refused SQLite write.

**WP25-GT1 (High, trial ownership and gateway availability).** The trial registration verifies run and epoch. Two independent fixture parties sharing the restored run and epoch satisfied that check. The exact candidate accepted the other party's trial into its registry, then rejected a valid local final-gateway interaction because the trial belonged to a different party instance. With the same route and interaction and no mismatched registration, the gateway entered and advanced the epoch. The accepted mismatch left the existing authority at epoch 1 with result REFUSED. There is no public way to remove the accepted mismatched trial from that roster. Reject the mismatched owner before it enters the registry, or otherwise ensure that a stale registry reference cannot strand the legitimate transfer.

See `wp25-trials/adversarial.log`, `trial_review.gd` and `wp25-trials/native-summary.json`. The registered trial checkpoint awaits correction and independent retest. WP25 remains in progress.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp25-registered-realm-trials-at-final-gateway)

## WP25-GT1 correction writer claim

**REVIEW REQUIRED.** Codex released the WP25-GT1 correction `c1885d15b1f90696a389bfb0b22090e9f24e3cef..0912981c74ec8bbf22bd10c4a573ed5d49836efb` on `work/wp25-gateway-trials` for independent review. Normal and early gateway assembly bind the exact live party. Trial registration rejects a different instance before reserving an ID. The original changes-required verdict remains at `c1885d1`.

The pinned exact archive passed cold import, 489/489 GUT and the 281-file Player audit and isolated boot. The full normal SQLite hold-and-retry test rejected a foreign trial with the same run and epoch and accepted the original party's trial under the same ID. The reviewer-owned opposing case now rejected that registration and entered at epoch 2, just as the clean control did. Both native render modes passed the ordinary gateway settlement and reopened the one reset for `garden/native-trial`. The GUT early gateway arm retained its matching registered outcome after a failed write and retry.

Repeat the original commands below on the corrected exact archive. Invoke `trial_review.gd` from the independent evidence root with `godot --headless --path <archive> --script <probe>`. Challenge a different same-run party, an attempted duplicate local registration and both held-write paths. Full authored activity and arena outcomes remain open.

The 25-file manifest under `.qa-evidence/WP25/gateway-owner-0912981/` hashes to `3afe8ca9501344a95192b4d991fcf43ecfe2c92d33f22a2b0efd62a734e2edab`. `wrong-party.log` hashes to `0469bc56351874bda5f1b9b3ce5db37c12793bce8218c04a720efea08de432e5`. The native receipt pair hashes to `0b46c7d512d653d0d83c250048719aa0f55c34a3502c2126d8f29f226d42072c`.

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the final-gateway treatment and retained outcome of registered PR11 realm trials on `work/wp25-gateway-trials`. Scope covers the existing RunAuthority and RunRealmTrial transition, gateway regression tests and the normal-gateway native witness. The separately queued two-peer Observatory candidate retains its exact source and review.

Both gateways use the same commit. Exercise an active resettable trial that still has a relevant occupant, retained completed and non-resettable activity, and an unstarted trial. A refused or stalled transfer must preserve old phases and issue no trial exit. On successful transfer the optional spaces are closed, the resettable activity resets once and no trial pays an award. The exact authority checkpoint retains the result across reopening. Rules for other event families, quests and terminal boss integration remain with their governing packages. [WP25](../IMPLEMENTATION_PLAN.md#wp25) · [GDS §11.5](../GDS.md#gds-world) · [PR11](../GDS.md#pr11) · [QA49](../QAS.md#qas-scenarios)

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `4f40b2c6903f96609b8cee3a9038b5e691de08da..c1885d15b1f90696a389bfb0b22090e9f24e3cef`. The original authority registers each authored trial by stable ID and closes its outcome only after the party transfer succeeds. Active resettable trials return to Dormant, active non-resettable trials keep their phase, and completed trials keep completion. Dormant trials emit no outcome. The authority records the resulting map in the gateway closure and its checkpoint.

Pinned Godot 4.7 stable `5b4e0cb0f` passed cold import, **489/489 GUT**, the **281-file Windows Player** exclusion audit and isolated boot. The two gateway cases in `test_run_final_gateway.gd` exercised an occupied Garden trial, a refused SQLite write, repeated retry, and acceptance through the normal and Observatory conditions. A normal-gateway retry with a stale spatial draft confirmed the older 17 common currency but preserved the old trial. The next accepted transfer reset it once. The tests also retained completed and non-resettable phases, handled a dormant trial, rejected an outcome forged into a pre-gateway checkpoint and reopened an older authority image.

Two authenticated Windows Dev peers repeated the normal gateway, once headless and once rendered. At tick 90,000 the waiting host retained its occupied trial and observed no exit. After settlement the host recorded one reset and reconstructed it in a new authority from the saved component. The guest received the established arena scope, with the trial outcome confined to the authority log. Both primary receipts match each other and the approved normal-gateway receipt. The host teardown emitted the existing scoped WP06 diagnostic.

Repeat with pinned clean import, GUT, isolated profiles and `GODOT_MCP_RUNTIME=off`. Export `res://dev/fixtures/wp25_native_gateway_probe.tscn` as a disposable Windows Dev entry and run `python -B tools/qualification/verify_wp25_native_passage.py <exe> <fresh-evidence-dir> --gateway`. For rendered mode call the same driver's `run_peers` with `gateway=True` and `rendered=True` following the existing key generation and enrollment. Check `WP25_GATEWAY_TRIALS` in the host log and compare both peers' ordinary gateway receipt. Challenge a second qualifying registered trial and a stale transfer after the first failed storage attempt.

This checkpoint covers the existing PR11 trial owner. Other event families and earlier disclosed quest-specific gateway outcomes remain open. The authority image is one component of recovery. Full original-host resumption, playable arena composition and boss activation stay at their existing gates.

Evidence is under `.qa-evidence/WP25/gateway-trials-c1885d1/`. The 26-file `evidence.sha256` manifest hashes to `dcde7e69cd73166e072c67d796f232e88677a7b8abe535c5b78f7e4912444672`.

| File | SHA-256 |
|---|---|
| `gut.xml` | `ad234a8137aa56a324ea543f046957ed0247afcec66993180911a366a0191faa` |
| `player-manifest.txt` | `84b2c3a206d7029ad6f3741fdefb02dbe40d8d00e10d070ee74221d777042a2e` |
| Both native `receipt.json` files | `0b46c7d512d653d0d83c250048719aa0f55c34a3502c2126d8f29f226d42072c` |
| Both `trial-receipt.json` files | `7069d04fa9ae8ea02ac1c3d31ea8cb18b247c5191eed577a99bb40bf8fcef1fb` |

## WP21 and WP25 composition rehearsal

Codex merged the exact starter reward and trial candidates in isolation at `43f367d01def4e11fca899e64113b42083151d82`. Cold import, **490/490 GUT** and the **281-file** Player exclusion audit and boot passed. A headless Windows Dev run earned, selected and landed Spectral Lance, then cold-reopened at six common currency. The two native gateway peers again matched the approved normal-gateway receipt and the host reconstructed the trial reset at tick 90,000. This is writer compatibility evidence. Both original independent assignments remain pending.

Use the same import, export and native steps from each record on that combined archive. The 15-file manifest under `.qa-evidence/R15-reward-gateway/rehearsal-43f367d/` hashes to `f68de1a1a413bc0f529376251eafdbe0b41deaed2fce0e9d7fd8e44d94582414`. `gut.xml` hashes to `06683e2f964291dec3d22a10bfb080353b89323fba018a7f6d4666b4b63a0f79`. [WP21 exact source](WP21-starter-rewards.md#independent-review-handoff)

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**CHANGES REQUIRED**, temporary independent Codex reviewer, 2026-11-30. Tested `c1885d15b1f90696a389bfb0b22090e9f24e3cef` → `0912981c74ec8bbf22bd10c4a573ed5d49836efb`. WP25-GT2. Rejected gateway assembly can retain a foreign party and block legitimate registration. [Independent evidence and scope](R17-R18-independent-review.md#trials)

## WP25-GT2 writer claim

**REVIEW REQUIRED.** Codex released `0912981c74ec8bbf22bd10c4a573ed5d49836efb..46442908233713b4b72af3fa381114cc8afd4349` on `work/wp25-gateway-trials` to the assigned non-writing reviewer. The authority accepts the exact party only after its gateway approaches are reserved. A refused assembly leaves the existing owner and reservations intact. The early adapter releases the new reservations from a partially failed batch. The exact-party trial check from GT1 remains in force.

Pinned cold import, **491/491 GUT with 21,431 assertions**, the 281-file Player audit and normal boot passed on the exact candidate. The saved reviewer probe now refused the foreign assembly and accepted both live adapters with the same party. One new regression fails on a late Observatory reservation, retains the earlier owner's reservation, and accepts a complete retry. The other makes the normal approach unreachable and then assembles the legitimate party through both routes. The original wrong-party trial and held-write unit cases passed. The exact branch's native normal-gateway run reopened a single reset.

The isolated composition `e3cac87c92a0542b2e454c60178824cfb72fc427` on `work/wp25-gt2-composition` combines the correction with verified `dev` runtime `faf1be4`. It retains the current gateway timing and scopes the trial reset checks to the actual entry tick in both modes. It passed **534/534 GUT**, the 295-file Player audit and normal boot. Four native countdown receipts matched the previously approved headless and rendered pairs. Native gateway fixtures additionally repeated normal and early rendered entry. All six host logs retained the trial across the refused write, then reopened the one reset at tick 8 or 90,000. The inspected early capture shows the transported corpse and living guest after the inclusive deadline.

Repeat pinned import, GUT and the Player audit. Run the reviewer-owned `gateway_binding.gd` and `trial_review.gd` against the new archive. On the composition, export `wp25_native_gateway_probe.tscn` and repeat `verify_wp25_native_passage.py` in both gateway modes. Export `wp25_native_countdown_probe.tscn` and run `verify_wp25_native_countdown.py` for the native countdown matrix. Check `WP25_GATEWAY_TRIALS` and the ordinary peer receipts. The correction and its composition remain isolated pending disposition. Authored event rules, playable entry and terminal integration retain their gates.

Evidence is under `.qa-evidence/R17-R18-integration/`. The 26-file `gt2/evidence.sha256` hashes to `1b7f44296f6a253a748b4b88d3ca5a4de73b52b03333f77e587031e70e44d7bc`. The 77-file `gt2-composition/evidence.sha256` hashes to `670c5f0d2814a6cca5ca416e3720139febf1749cc2d2479108b2d5cc9deb00ce`. `gt2/gateway_binding.log` hashes to `ec5b253677c47fc085d3615c1aca576ef4372cb9b375d6f9da15e895148e77dc`.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**APPROVED**, temporary independent Codex reviewer, 2026-11-30. Tested `0912981c74ec8bbf22bd10c4a573ed5d49836efb` → `46442908233713b4b72af3fa381114cc8afd4349`. The original wrong-party binding failure and the partial reservation case both passed independent retest.

Rehearsal `e3cac87c92a0542b2e454c60178824cfb72fc427` · **APPROVED WITH NON-BLOCKING LIMITATIONS**.

[Independent evidence and scope](R19-independent-review.md#gt2)

**INTEGRATED** on `dev` at `06d8333fbe14605b2f55937b81c215100f336f12`. [Integrated binding, deadline and durable trial retests](DEV-INTEGRATION-R19.md#wp25-gateway-composition)
