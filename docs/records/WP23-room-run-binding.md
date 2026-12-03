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
