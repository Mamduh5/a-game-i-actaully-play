# WP23 Application custody of the original identity

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the profile-bound custody lifecycle on `work/r26-wp23-application-custody`. Scope covers the current profile connection, protected wrapping-key and sealed-image publication order, exact retry through the approved identity selection, and fault and restart witnesses.

The custody owner accepts a local protection provider. The Windows DPAPI provider remains isolated in the Dev witness while its independent disposition is pending. No production default provider, new dependency, player-facing connection setup or automatic key replacement is part of this claim. [WP23 acceptance](WP23.md#wp23-current-acceptance) · [Approved sealed selection](WP23-trusted-identity-selection.md#substitute-codex-disposition) · [Windows witness](WP23-windows-custody.md#wp23-windows-custody-retest)

<a id="wp23-application-custody-review"></a>

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the owner-assigned non-writing reviewer checks `4cdd3509bd93cb692c2836dcde924e03ab75ffe0..f189714e7634f782ef30cfb1468367485f8a78fc`. The candidate tree is `77f18dcaf18873c9426d73e1a36a32878a4ae49c`. The Dev-only witness composition is `9ba8231c212da61d719d4c2489bbac49745cc243`, tree `cddf5cbc82fbfe9c003a4b5b21c4b5f75b6ff158`. The composition adds the Windows pipe witness and fault driver above the exact production head.

- An explicit first setup publishes the validated sealed image and its protected wrapping-key ticket before committing the existing SQLite identity selection. The protection context derives from the profile label, image digest, signer and certificate. A retry reads the original ticket and image. A signer becomes available only once the exact selection is known to be committed and is reopened from its receipt. The bound owner checks its original store connection again after provider waits. A failure before a ticket exists may leave an unselected sealed image.
- The four focused tests cover a refused commit, an unobserved commit acknowledgement, missing or damaged committed custody, and a late provider callback after the connection closes and a same-name profile opens elsewhere. The exact production checkout passed pinned Godot `4.7.stable.official.5b4e0cb0f` import, **620/620 GUT with 31,929 assertions**, and the Windows Player 323-file exclusion audit and isolated boot. The existing backup lock test emitted its expected SQLite lock diagnostic.
- Ten isolated Windows Dev process runs exercised actual same-user protection and real signature verification. The refused write left generation zero. A reopen-only call left the same pending bytes unselected, and a cold authorized retry came up at generation one and kept the same signer and certificate on the following reopen. An unobserved acknowledgement released no signer in that process. Cold reopen observed generation one with the original ticket. The changed and missing ticket cases held the committed identity, restoring the exact ticket recovered its signer, and unavailable protection left the new profile at generation zero.
- Reproduce the exact production import, suite and Player export with `GODOT_MCP_RUNTIME=off`. Export the witness composition with `.qa-evidence/R24/export_dispatch.py <checkout> <reviewer-output>`. Run `.qa-evidence/R26/run_application_custody.py <reviewer-output> <exact-Player-exe>` under the managed `native-peers` workload. It uses `.qa-evidence/R23/native_writer.py` and the pinned dispatcher overlay. Challenge concurrent bootstrap owners, replacement of a ticket while unprotection is pending, and a cold open across the uncertain receipt boundary. Attach separate reviewer captures.
- The production app has yet to select and call a platform provider or use the signer for live cooperative entry and durable personal awards. The Dev witness covers process restarts and explicit SQLite fault cases. R25 still owns the Windows protection feasibility disposition.

| File under `.qa-evidence/R26/` | SHA-256 |
|---|---|
| `candidate/import/import.log` | `5b4b3839eefe814e1cd7b751ea7ee998708be64a2739909ec39afd1242b05f82` |
| `candidate/gut.xml` | `813005a37c4c78fcaf38d92369a3cf2b8dbfaaa5f92946dc85cb42a8560c3336` |
| `candidate/player-manifest.txt` | `f0c6a7a99692f8aee1536f75c7b8d2d7bc6f54acb7a0fee3ccc3eb103fd91d66` |
| `candidate/player/AGIP.pck` | `9ca5a72723039edafca4a47b828ba90772d065d0b93817b38eaee252ea2f4b8c` |
| `witness/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `witness/dispatch-source.json` | `47db1d6e7e459ad0b8b86f3e3a4a0619e7ed3639ac87528b05b1748cfbb133b7` |
| `witness/summary.json` | `dbaee8dba188404ea81983a069abb3b85bc8a752a00527a460728e599ff40fb5` |
| `run_application_custody.py` | `c8a597f7553206fc84e41d9d5043c4602458c0e3734ea2595dc421fcb63e244e` |
| `initial/gut.log` | `b65f61a06c260d344116fcaeb2cd44fbdacf92064c2426c3dafa982d5c396f3e` |

The initial suite reported an unsupported hash API on a packed array. The corrected exact-head suite and native run passed. The four temporary databases from that failed suite are disposable fixture accounts created before the owner could load. Diagnostic logs and JUnit remain in `.qa-evidence/R26/initial/`.

Storage job closed 068402b3af5f4a3484a6dd2ef3867e2b complete

<a id="independent-antigravity-disposition"></a>

## Independent disposition (Antigravity/Gemini, 2026-12-03)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS.** Antigravity/Gemini independently reviewed the production candidate `4cdd3509bd93cb692c2836dcde924e03ab75ffe0..f189714e7634f782ef30cfb1468367485f8a78fc` (tree `77f18dcaf18873c9426d73e1a36a32878a4ae49c`) and its Dev-only witness composition `9ba8231c212da61d719d4c2489bbac49745cc243` (tree `cddf5cbc82fbfe9c003a4b5b21c4b5f75b6ff158`).

- **Exact production clean-archive verification (`f189714e`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):** All writer SHA-256 digests under `.qa-evidence/R26/` verified verbatim. Cold import passed; **620/620 GUT tests (0 failures, 0 errors)** passed; the 323-resource `Windows Player` export passed `inspect_pack.ps1` (manifest byte-identical to writer) and isolated headless boot. Verified conflict-free composition with WP21 replay `fbd9619d` (`git merge-tree` tree `8913177ce0cdc922ad2975b56996b9c242410ef4`).
- **Independent adversarial probe (28/28 passed, 0 failed, 0 script/engine errors):** Challenged concurrent bootstrap owners racing on the same open SQLite store (second owner fails closed cleanly leaving generation 1 intact), tampering of the protected ticket file while async unprotection is pending (fails closed and recovers exact original signer once restored), lost-acknowledgement commit (releases no signer in the failing call, then both same-process retry and cold reopen resolve the exact original signer at generation 1), busy re-entry refusal, and directory-at-ticket-path refusal.
- **Native restart and fault verification (`9ba8231c`):** Fresh `Windows Dev` dispatcher export passed `.qa-evidence/R25/windows_custody.py` and all **10 isolated native Windows arms** of `.qa-evidence/R26/run_application_custody.py` (refused commit at gen 0, uncommitted reopen, cold authorized retry at gen 1, resumed cold reopen, lost-acknowledgement with cold recovery, altered/missing ticket holding committed identity, restored ticket recovery, unavailable provider holding gen 0, and Player boot).
- **Non-blocking limitations:** Production platform provider selection/wiring, live cooperative entry, signed discovery issuance, and terminal/important grant closure retain their WP23/WP21/WP24 gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/wp23-custody/` | SHA-256 |
|---|---|
| `gut.xml` | `366bf65bda155387d5a94bb8c943a2587b668a3ceff192c4a0d054c2df658729` |
| `player-manifest.txt` | `f0c6a7a99692f8aee1536f75c7b8d2d7bc6f54acb7a0fee3ccc3eb103fd91d66` |
| `r26-app-custody/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `probe_wp23_custody.gd` | `bc03015028999107895bc3449eda2dd5d38c28a3a4e238f23a5b36e7012f3add` |
| `adversarial.log` | `23e88776d88e7c8629333ff1d69be0301bb9f576c39171b49b3faf6cec9dddd7` |
| `r26-app-custody/summary.json` | `cdfd3ec19f1258f2a9bd1a699633efb2966cb14e8c81803aee21f8df342a8c9a` |

One earlier reviewer probe iteration masked the pre-commit lookup in its fault store and was superseded by the passing run above; its disposable scratch directory holds no unique evidence.

```text
Storage job closed 9549a6c8978548b1b25db68db9904a42 complete
```
