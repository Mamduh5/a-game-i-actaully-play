# WP18 Host rescue of a native guest

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the reversed-role Silent Garden Dev witness and its exact-archive evidence on `work/wp18-host-rescue`. The approved guest-rescues-host fixture supplies the realm, guardian, session and view interfaces. The interrupted-rescue and return-trace candidates keep their independent assignments. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [Survival](../GDS.md#gds-survival) · [QA43](../QAS.md#qas-scenarios)

Use a native guest's admitted movement to reach the guardian, leave the host outside through the true body wait, then have the host enter and revive the guest at the original body. Verify range refusal, channel timing, distinct recipient views, restored health and the control case.

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `3ccfa3c72e7775e657605de8ccf07e4ed69764bd..7f31436866f8ee31a599314d68ce6fc5a56cdf2d`. The original guardian kills the guest at tick 70 after the first authenticated movement is acknowledged. The guest sees its downed body and the host's living party status across the split. The host's actor becomes visible when the host actually enters at tick 371, after the guest becomes ready at 370. The host's first click is refused at a 69-unit gap. A real move leaves a 20-unit gap, and a new interaction starts the channel at 422. Both peers see revival at tick 541 at (197, 384) with six HP. The authority confirms life two and the original body pose.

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
