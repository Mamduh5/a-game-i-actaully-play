# WP23 normal private room

**REVIEW REQUIRED.** Codex releases `f4b19833003b655fa504759b5910550259fed419..5c59545d75b5dff0c7a60fe4798c1f3c4d24b921`, tree `de65bbf3abb186f2aec2edd4f1e4c5072ed5ada1`, on `work/r54-wp23-private-room`. Antigravity/Gemini independently reviews the application lifecycle and profile boundary. The accepted pairing, private admission and durable acknowledgement are in `9fd4b9c`. [Integrated entry](WP23-native-entry-composition.md#paired-entry-landed)

After opening the Windows identity, **Private co-op** opens the normal room screen. Select a verified peer fingerprint, then host on a specific private IP and port or paste a private invitation to join. The address starts at loopback and the port starts at 45831. Copy applies only to a still-usable host invitation. The guest input is masked and clears after use. The panel reports **Connected** only when the private entry has reached READY, and it retains ownership until orderly drain or detected departure. The ordinary quit path waits for a live room to drain. Shared run assembly and the live reward and recovery flow retain their own gates. [Private network scope](../TDS.md#tds-security) · [M4 exit](../IMPLEMENTATION_PLAN.md#m4)

## Writer verification

- Exact candidate passed 677/677 GUT across the expected 76 scripts, with 33,679 assertions. The 339-file Windows Player export passed the exclusion audit and isolated boot.
- Both roles used real pointer input on the rendered Windows Dev preparation screen. Each cold profile opened the same Windows identity, refused an invalid control, connected and returned to preparation after the guest used the normal Back button. Both host processes observed the guest leave. Controls refused a public bind address and malformed invitation. The three host-drain diagnostics per arm fall under the scoped WP06 disposition. Both guests emitted zero errors.
- The first native witness found that a valid Godot reference-counted profile connection ID can be negative. The panel now treats the ID as opaque and uses the store's zero sentinel. The original logs remain in `verification/`.

Reproduce with `.qa-evidence/R54/run_private_room_native.py` and the managed Windows Dev dispatcher. Independently exercise window close during admission, a disappeared or replaced local store, cancel before and after READY, and invitation expiry. Check that creating a new room after departure uses a fresh invitation and one current profile.

| Evidence under `.qa-evidence/R54/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `a397702fc2e41c2afd077daf0b118d95b0d9345974f988f063b4fd8e101a08d1` |
| `player-manifest.txt` | `213658a6b13f470b0804790bea45a013ce6aa0c810a8864a0e08e1e32e4aea65` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `41cdf0c7b78d9a345dcd9913b533557cb62cc1debeb26c0530635fd759788f2f` |
| `peer-pairing.json` | `337adda4867d244cbe9ae6e459522e719cde65f4bcc8a44c4ded6ec45a396ca8` |
| `private-room.json` | `dfedf7503d0a51768d72503748bb2b38c1307108658e60f16147bb133b743f71` |
| `alice-host-connected.png` | `7a2fccfbd9480d48e4d4d8bd6bdd0a610670a579462eed6b6be5e285990d896c` |
| `alice-guest-connected.png` | `f210948cc38b48ff3cbde62270ad0e02f7058315b90f9a09135283a029475fbe` |

Storage job closed 4896056b08c34284a73bcc807e74c1dc complete
