# WP23 guest reclaim proposal custody

**REVIEW REQUIRED.** Codex releases `46b7f3e2a3a8d496a74796e79cee124a0298aeed..8da5c5df281c1a47639efc488d9f800d4529e0de`, tree `3ee15d7c37d198a94fa7bbf9ed1637db40233103`, on `work/r47-wp23-reclaim-custody`. Antigravity/Gemini independently reviews the profile lease and durable write boundary.

Use current-user Windows protection to retain the original host certificate, run, guest signer and seat context with the most recent confirmed reclaim credential. The application may acknowledge a proposal only after exact durable readback. Failed writes and stale or crossed contexts must preserve the previously usable record. A cold reader needs the same local profile and original host binding. Live authority recovery and synchronization retain the WP24 gate. [Guest socket](WP23-guest-socket.md) · [Profile durability](../TDS.md#tds-save)

## Writer verification

The custody owner retains only the protected credential in a separate, receipt-verified profile record keyed by the local profile and signer, original host certificate, run and seat. The protection context also includes the retained native generation and receipt sequence. An identical retry retains its existing state. A failed rotation leaves the prior record selected, and an async write cannot continue across a closed or replaced profile lease. The next application consumer must check the live proposal again before sending ACK.

- Pinned cold import, **669/669 GUT** with 33,413 assertions and exact inventory, 329-file Windows Player exclusion audit and isolated boot passed. The real Windows test exercised a refused SQLite rotation, same-token retry, older-generation refusal, crossed host and seat, and original-token cold reopen. A controlled asynchronous provider confirmed that a pending write cannot cross a same-profile reopen.
- Four separate Windows Dev processes retained and reopened generation one, rotated to generation two, then cold-reopened generation two. Protected digests matched on each cold read and changed with the rotation. A crossed original run returned no credential. The ordinary opening still cold-reopened with six currency.

Challenge conflicting simultaneous retainers, a corrupted protected payload, an unresolved receipt and a proposal that expires while local protection runs. Use `.qa-evidence/R47/run_reclaim_native.py` under the managed Windows Dev dispatcher. [Native admission handoff](WP23-private-invitation.md)

| Evidence under `.qa-evidence/R47/verification/` | SHA-256 |
|---|---|
| `gut.xml` | `09c56538a41e1546afc6206d2431bba08ea9580c313bbfb58a130a296b1625e4` |
| `player-manifest.txt` | `55bdf5e7af9eaebb1e5a76463ceb1a4136edaf8044e76eb4feff4a9aa4d8bcda` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `545c38f1a80f0dd13911f6d34678670db669b069dc11ac0aaea0e72231e7094f` |
| `reclaim-custody.json` | `330fe45f839c4ae5cd49695a5aecd6e3ffa78e06f8c4026c1e5d40ae2b52c9b8` |
| `native/ordinary-opening.json` | `d032c09dfad05951818b96956c11393583cfc85b344d6281f5b55ffe7899d336` |

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `46b7f3e2a3a8d496a74796e79cee124a0298aeed..8da5c5df281c1a47639efc488d9f800d4529e0de` (tree `3ee15d7c37d198a94fa7bbf9ed1637db40233103`; all 7 files identical byte-for-byte in composed `9bad50e8`). Verified 6/6 writer SHA-256 hashes, independent adversarial conflicting-retainer/older-gen/unreadable-prior/lease-loss checks, 677/677 GUT and native 4-process `R47/run_reclaim_native.py`. [Combined stack disposition and reviewer hashes](WP23-native-entry-composition.md#independent-antigravity-disposition)
