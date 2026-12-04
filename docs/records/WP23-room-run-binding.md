# WP23 original binding through the normal private room

**REVIEW REQUIRED.** Codex releases `7f651022ff07032c501fc2b2bff8275bc6fc0c34..5ad40f5105c9ddf09f3694376703e3abbb055f45` on `work/r64-wp23-normal-binding`, tree `5ef05d1775ed5cf9f0b60ea17839feeb58b7e779`. Antigravity/Gemini reviews the transition from admitted private transport to the durable run binding. The approved room and binding adapter are already integrated. [Room](WP23-private-room.md#r60-private-room-landed) · [Binding](WP23-private-run-binding.md#r62-run-binding-landed)

The ordinary room waits for the original binding after private admission. Use the local profile and the confirmed pairing, retry a refused write against the same offer, and expose the gameplay binding only within that connected room. Two independently opened native profiles must retain the same guest binding in both host assignments. Keep normal back and quit behavior. The host's durable encounter opening and actual shared gameplay retain their gates. [Host opening](WP23-host-opening.md) · [M4](../IMPLEMENTATION_PLAN.md#m4)

The ordinary preparation controls supply the compiled roster and rules identity. The host sends its original binding offer once after local retention. The guest validates and retains that offer before acknowledging it. A held write leaves the same offer pending for retry. The host reaches Connected after the guest acknowledges the matching binding. The guest exposes its route after retaining the binding and sending its acknowledgement. Departure closes the room and clears the live route.

Pinned import, the exact 685-test GUT inventory and 341-file Windows Player audit and boot passed. Both rendered Host and Join assignments used ordinary viewport buttons and real Windows profiles. Each pair read the same run and guest binding digest from its own open store, and both rooms returned to preparation. The earlier normal-room receipt is byte-identical. On the same build, the separate binding-adapter run again refused stale generation, crossed catalog and blocked writes, then reopened each profile in another process. The normal-room witness reads the original receipts while connected. The host opening, battle and awards remain separate.

Reproduce with `.qa-evidence/R54/run_private_room_native.py` and `.qa-evidence/R64/verify_binding_receipts.py`, then run the R55 adapter regression on the same dispatcher. Challenge early departure and repeated write refusals before the room reports Connected.

| Evidence under `.qa-evidence/R64/` | SHA-256 |
|---|---|
| `verified/gut.xml` | `5a54cfbfcf7ba1433ba06b9914ee7fe146a38f5e4c312efdf4f3c5eaff816aca` |
| `verified/player-manifest.txt` | `d465f050264a4c698f1810f86254ac4cc5d402d25dcf79321871c8807ca44156` |
| `verified/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `verified/normal-room-bindings.json` | `82cb5271d95fd2bc0d3db3f9b002fd11fd8677f7b65e20e92edf62f9af564277` |
| `verified/alice-guest-connected.png` | `291525fef5c77824b0da297c71ba9828c5fe6ef0d6bb1fbfd212add61a715e4d` |
| `adapter-regression/private-run-binding.json` | `634cdc162847ceb8a74ce39097eeee5400e771ed307635b90dd0920e70071988` |

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (WP23 normal room binding consumer)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `7f651022ff07032c501fc2b2bff8275bc6fc0c34..5ad40f5105c9ddf09f3694376703e3abbb055f45` (tree `5ef05d1775ed5cf9f0b60ea17839feeb58b7e779`, branch `work/r64-wp23-normal-binding`). Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `WP23` remains **IN PROGRESS** while the durable host opening, live cooperative gameplay, grant settlement and M4 recovery gates remain open.

- **Scope & writer evidence audit:** Audited all 4 changed files (`src/app/main.gd`, `src/app/private_room_panel.gd`, `src/app/private_run_binding.gd`, `dev/fixtures/wp23_private_room_probe.gd`) and verified all 6/6 writer SHA-256 hashes under `.qa-evidence/R64/` verbatim on disk.
- **Independent clean-archive verification (`5ad40f51`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`, auto-deleted storage job `36924bc7f150427cbce06fd0dd985cb2`):**
  - Cold import, **685/685 GUT (`0` failures)**, **341-file Windows Player** exclusion audit (`PACK PASS`) and isolated boot passed cleanly.
  - **Independent live two-panel adversarial probe (`probe_r64_room_binding.gd`, `69/69` checks, `0` failures):** Instantiated paired `PrivateRoomPanel` nodes over live DTLS loopback with DPAPI-wrapped `RefusableStore` profiles: verified `open_room` rejects null/closed profiles and invalid/empty/control-char rules or catalog; verified host SQLite write refusals hold offer issuance and `ready_binding() == null`, then retry cleanly; verified guest SQLite write refusals hold `_pending_offer` and keep both sides out of `Connected`, then recover on retry over the exact same offer to matching `run_id` and identical retained guest binding digests; verified external profile closure immediately revokes `host_grants()` (`null`) before `_process` and drains both rooms cleanly; verified early host departure while guest write is held clears `_binding`/`_pending_offer`, emits `returned`, and drains both rooms cleanly; verified forged guest frames fail `matches_offer()` and close fail-closed, and premature host commands before `_offer_sent` close fail-closed.
  - **Independent native Windows Dev suites:** Independently exported the Windows Dev dispatcher over the clean archive and ran `.qa-evidence/R54/run_private_room_native.py` (`private-room.json` `dfedf750...`, byte-for-byte identical to R54), `.qa-evidence/R64/verify_binding_receipts.py` (matching host/guest binding digests across both `alice->bob` and `bob->alice` rendered Host/Join sessions; visually inspected `alice-guest-connected.png`), and `.qa-evidence/R55/run_private_binding.py` (adapter fault & cold-reopen regression passed cleanly).
- **Non-blocking limitations retained:** Scope connects the normal private room to original binding retention and exposes `ready_binding()` within the connected room; durable tick-zero host opening (`R61`), shared gameplay assembly, active grant settlement, `WP24` recovery and `WP33` M4 exit retain their downstream gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r64-room-binding/` | SHA-256 |
|---|---|
| `probe_r64_room_binding.gd` | `a4d0ef01f442bbff6373390b8df8f1d570fc76c7202ddf8d6c87f2e64b57acb9` |
| `adversarial.log` | `e95091e89da6b2877897f94dbb22628d1c828e151f464398b33ae91e6922cef5` |
| `gut.xml` | `ca3513609493bbbf8d8de0f3d311071678684bb56d5edfc5fa75c6cccf6517e6` |
| `player-manifest.txt` | `ed5b90e4fe2dc54e4184718d906f5a6a5322d70c3a8e0471d5966b018bb3d39a` |
| `player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `native/private-room.json` | `dfedf7503d0a51768d72503748bb2b38c1307108658e60f16147bb133b743f71` |
| `native/normal-room-bindings.json` | `e410a91e8bd56f25704d02b2b1167e7a5406258589055e12e8323156ecee7852` |
| `adapter-regression/private-run-binding.json` | `589192f7635273e81fb0efc7f523c62c70fbf658799d4b7750dce9a5741566e3` |
| `native/alice-guest-connected.png` | `e5728419a8009f3c2cc82a7c3a7477cfd76f9d515b49a5c3bf98adcac6bf252c` |

Five superseded reviewer probe/scratch-setup runs (`181810bc...`, `c3781779...`, `9375f02e...`, `a445d1a1...`, `e778ff59...`) stopped cleanly before the auto-deleted passing run `36924bc7f150427cbce06fd0dd985cb2`.

Storage job closed 181810bcd70c47e9b61c09515dbbb4c1 complete

Storage job closed c3781779fd60415bbf63562880d67536 complete

Storage job closed 9375f02ecd974c73b3a913b20a00d171 complete

Storage job closed a445d1a1e99e4fa8b027e8b74d4ab3e0 complete

Storage job closed e778ff59504d47d6a7114709160b8c89 complete

The approved room consumer landed at `ff4bbfc`. The branch still identifies the exact reviewed tip and its evidence is retained outside the clean linked checkout. Inspection found only regenerable caches and no open jobs at that path. R67 has a separate checkout. [R66 integration](DEV-INTEGRATION-R66.md)

Storage worktree closed 5ad40f5105c9ddf09f3694376703e3abbb055f45 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R64\normal-binding-worktree
