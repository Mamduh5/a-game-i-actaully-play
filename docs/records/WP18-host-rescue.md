# WP18 Host rescue of a native guest

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `3ccfa3c72e7775e657605de8ccf07e4ed69764bd`, tested head `7f31436866f8ee31a599314d68ce6fc5a56cdf2d`.

The candidate adds a Dev-only fixture that uses the existing admission, movement, authority, view and rescue owners. Its exact archive passed cold import, 489/489 declared GUT cases, Windows Player exclusions and boot. Two native processes repeated the reversed role and the ordinary control, both headless and rendered. The pairs matched byte-for-byte at `6d2e650be0309bf662daf8bf05cd3ff1bf52cd923036f11f4ae83143bdb5b951` and `6f154f0e80ffa1c4677efe904acabcebbdaee4ac009ba92ca4b71081dbe74da8`, respectively. The rendered guest captures show the guest body before rescue and revival at the same pose.

The authority confirmed guest movement acknowledgement 1 before the guardian's lethal hit at tick 70. The guest decoded the living host's party state while the host's actor was hidden in the other realm. The host entered at tick 371, failed the 69-unit click, then approached to 20 units and began at 422. Both roles reported revival at 541, six HP and the original body pose. Copied-log negative controls rejected a lost range refusal, a visible remote actor and a channel shortened by one step. The common driver treats both directions as a generic rescue. It accepted a copied receipt with the target label changed in both logs. The reviewer independently required both exact role labels and guest acknowledgement on the new native receipts. Preserve that check when integrating the role-reversed fixture. Run `native_review.py rescuer` and `rescue_review.py rescuer` for a fresh reproduction.

WP18 remains in progress. Neither rescue checkpoint establishes authored-world or dense host qualification, additional rescuers, or event advancement.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp18-host-rescue-of-a-native-guest)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the reversed-role Silent Garden Dev witness and its exact-archive evidence on `work/wp18-host-rescue`. The approved guest-rescues-host fixture supplies the realm, guardian, session and view interfaces. The interrupted-rescue and return-trace candidates keep their independent assignments. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [Survival](../GDS.md#gds-survival) · [QA43](../QAS.md#qas-scenarios)

Use a native guest's admitted movement to reach the guardian, leave the host outside through the true body wait, then have the host enter and revive the guest at the original body. Verify range refusal, channel timing, distinct recipient views, restored health and the control case.

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `3ccfa3c72e7775e657605de8ccf07e4ed69764bd..7f31436866f8ee31a599314d68ce6fc5a56cdf2d`. The original guardian kills the guest at tick 70 after the first authenticated movement is acknowledged. The guest sees its downed body and the host's living party status across the split. The host's actor becomes visible when the host actually enters at tick 371, after the guest becomes ready at 370. The host's first click is refused at a 69-unit gap. A real move leaves a 20-unit gap, and a new interaction starts the channel at 422. Both peers see revival at tick 541 at (197, 384) with six HP. The authority confirms life two and the original body pose.

The exact archive passed pinned Godot 4.7 stable `5b4e0cb0f` cold import, **489/489 GUT** and the **281-file Windows Player** exclusion audit and isolated boot. Both rescue roles passed headless and rendered across four native runs. Each role's two receipts matched byte for byte. The 960×540 guest captures show the distant host on entry and the same body restored beside the host. Host teardown used the established WP06 drain disposition.

Repeat from the exact archive with the pinned import and GUT scripts, isolated profiles and `GODOT_MCP_RUNTIME=off`. Export `res://dev/fixtures/wp18_native_host_rescue_probe.tscn` as a disposable Windows Dev entry. Run `python -B tools/qualification/verify_wp25_native_passage.py <exe> <fresh-dir> --rescue` once headless and once with `--rendered`. Compare both roles' `WP18_RESCUE` facts, including `target=guest` and `rescuer=host`, and the host's `guest_move_ack=1`. Re-export `wp18_native_rescue_probe.tscn` and repeat both modes for the matched control. Challenge the far click, the hidden actor while the realms split and the inclusive first channel step.

This verifies a generated realm with two native peers. Authored-world replay, multiple rescuers and NF-04 dense-host qualification remain open. WP18 remains **IN PROGRESS**. WP27 and C27 remain gated.

Evidence is under `.qa-evidence/WP18/host-rescue-7f31436/`. The 47-file `evidence.sha256` manifest hashes to `711ada4038bf884ca3d1934fe7b5736bd9152d692868bf833762a5a6236f4599`.

| File | SHA-256 |
|---|---|
| `host-rendered/receipt.json` | `6d2e650be0309bf662daf8bf05cd3ff1bf52cd923036f11f4ae83143bdb5b951` |
| `guest-rendered/receipt.json` | `6f154f0e80ffa1c4677efe904acabcebbdaee4ac009ba92ca4b71081dbe74da8` |
| `gut.xml` | `464e574de80e3e7d22abf36befd8cdd5287e48b1640b3c677405711040924e6d` |
| `player-manifest.txt` | `3f830dda023cdab658f121d3f0039014615c0e6baf8cb018951d9893173a905f` |
| `host-rendered/guest-scope/downed.png` | `2500b8c73789313e7fae776dd58e93b869697b3476e4f8126403db16f698a730` |
| `host-rendered/guest-scope/revived.png` | `885e717a0613d65375066663c0061d1f7e665f20086f9ad9bce175e1188b5eba` |
