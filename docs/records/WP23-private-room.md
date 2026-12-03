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

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (WP23 normal private room)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `f4b19833003b655fa504759b5910550259fed419..5c59545d75b5dff0c7a60fe4798c1f3c4d24b921` (tree `de65bbf3abb186f2aec2edd4f1e4c5072ed5ada1`, branch `work/r54-wp23-private-room`). Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `WP23` remains **IN PROGRESS** pending cooperative run binding, live cooperative award/reconciliation flow and remaining M4 gates.

- **Writer evidence audit:** Verified all 8/8 writer SHA-256 hashes under `.qa-evidence/R54/verified/` verbatim on disk, and visually inspected rendered `alice-host-connected.png` and `alice-guest-connected.png`.
- **Independent clean-archive verification (`5c59545d`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):**
  - Passed cold import, **677/677 GUT (`0` failures, `0` errors)**, 339-file Windows Player export audit (`213658a6...`) and isolated boot (`150bd020...`), both matching writer hashes byte-for-byte.
  - Rebuilt the fixture-only Windows Dev dispatcher from the clean archive and re-ran `.qa-evidence/R54/run_private_room_native.py` across cold Windows pairing and both rendered `alice->bob` and `bob->alice` Host/Join/READY/Leave sessions: `private-room.json` (`dfedf750...`) matched writer receipts byte-for-byte (`3` scoped WP06 host-drain diagnostics per host arm, `0` guest errors), and reviewer rendered screenshots (`alice-host-connected.png` `804c8692...`, `alice-guest-connected.png` `c3e4fd34...`) were visually inspected and confirmed clean.
  - **Independent adversarial probe (`probe_r54_private_room.gd`, `43/43` checks, `0` failures):** Verified `Private co-op` remains hidden until local identity opens, hides preparation layout on entry, and masks `%RoomInvitation` (`secret = true`); verified unpaired fingerprint, public IP (`1.1.1.1`), empty invitation, and malformed invitation are rejected with zero transport leak; verified cancel-before-READY on both host and guest drains cleanly and returns to preparation; verified invitation expiry makes Copy a no-op and auto-drains/resets controls with expiry status; verified READY disables Copy and clears guest invitation text, guest departure resets host controls, and hosting room 2 generates fresh random `run` bytes and a distinct invitation; verified closed and replaced local profile stores (`open_connection_id()` change) fence a live room and refuse subsequent Host attempts; and verified `request_orderly_quit()` during an active room waits for full transport drain before emitting `returned`.
- **Non-blocking limitations retained:** Scope covers normal preparation Host/Join lifecycle and profile fencing only; cooperative run binding (`R55`), shared run assembly, live reward/reconciliation/fault coverage and M4 exit (`WP24`, `WP33`) retain their gates. Note: an unused failed-join masked string stays in the hidden `%RoomInvitation` field until panel reopen clears it via `_reset_controls()`, which does not expose text or weaken custody.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r54-private-room/` | SHA-256 |
|---|---|
| `probe_r54_private_room.gd` | `917b68fffa61f75aa88ddf880dded01c05c00a095d96ea285d0684ccca7c48c8` |
| `adversarial.log` | `3d0ccc3caf2a26c0510c9bc635df55bf7f639c0167b8916468585061955e259f` |
| `gut.xml` | `8cc54d17777f4dca24ea9e92a181ed3c4cdc3a69998421ae485f4216ff708bf6` |
| `player-manifest.txt` | `213658a6b13f470b0804790bea45a013ce6aa0c810a8864a0e08e1e32e4aea65` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `private-room.json` | `dfedf7503d0a51768d72503748bb2b38c1307108658e60f16147bb133b743f71` |
| `alice-host-connected.png` | `804c86925cc27eecd6f4949c606ddaafd93349f5b87af7b5c307611e7a77b997` |
| `alice-guest-connected.png` | `c3e4fd340c68d291b9c7d7e1463cf42d394ac72b0bb79f3d8d3fefe3350248d0` |

Three superseded reviewer probe/dispatcher-name runs (`69af3be6...`, `2fd7fe79...`, `d611b50e...`) stopped cleanly and were superseded by the clean auto-deleted passing run `4d8eaeeb31bb4fe1b6f79e90f5eaef93`.

Storage job closed 69af3be6b5ff40368c570aee7bdc15c4 complete

Storage job closed 2fd7fe79db674d9cb67b35664d608a4f complete

Storage job closed d611b50e1dd04f6fb0b7d551e02d8b8b complete

<a id="r60-private-room-landed"></a>

## R60 verified integration

**INTEGRATED.** Reviewed `5c59545d75b5dff0c7a60fe4798c1f3c4d24b921` landed at `494d9d07510abdd91b4bd332d413ff0a2bf97b6a`. All eight reviewed files match the exact tested composition `4829b998..090db017a7c589904355c8bc0514e62880921f80` (tree `1fdba208f9a42821f6a2cc1e813c8e0405feac88`). All files outside `docs/` match the landed head.

Cold import and the exact 685-test GUT inventory passed across 76 scripts with 34,122 assertions. The 339-file Windows Player audit and isolated boot passed. Two real Windows profiles cold-reopened their verified peer pairing. Both rendered Host and Join assignments reached Connected and returned to preparation. The room receipt matches the independently reviewed receipt byte for byte. In the new captures, the invitation field is cleared after connection, the connected profile is visible, and the return action is available. Shared combat and award delivery are separate WP23 consumers of this lobby.

| Evidence under `.qa-evidence/R60/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `db72ba0a4085b03815b5ccfcf565863c2bf12ee04f574f15b9cc59362ae25b74` |
| `player-manifest.txt` | `213658a6b13f470b0804790bea45a013ce6aa0c810a8864a0e08e1e32e4aea65` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `private-room.json` | `dfedf7503d0a51768d72503748bb2b38c1307108658e60f16147bb133b743f71` |
| `alice-host-connected.png` | `1d28aace7926e87768b16453adcc4b0682babf1fd7d319334dd2e9c1367b6147` |
| `alice-guest-connected.png` | `46917b73853d090fd508179ed183a4847cdcc1254efa3dd99e1744d56cd98a6f` |

The approved room and its verified composition remain reachable through their original branches. Evidence for each remains outside the linked checkouts. Inspection found clean source, only regenerable caches and no open jobs at either path. Later WP23 work has separate checkouts.

Storage worktree closed 5c59545d75b5dff0c7a60fe4798c1f3c4d24b921 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R54\private-room-worktree

Storage worktree closed 090db017a7c589904355c8bc0514e62880921f80 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R60\private-room-composition-worktree
