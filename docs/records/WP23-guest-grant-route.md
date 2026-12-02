# WP23 Guest application grant route

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the guest application grant route from `dev` `20be9529843c8173bd743b54723dc6d100c6414a` on `work/r22-wp23-guest-grant-route`. The scope is `src/transport/native_session_guest.gd`, the guest grant adapter and open connection identity accessor in `src/profile/`, the related grant tests and the trusted-pin path in `dev/fixtures/wp23_exchange_probe.gd`. Antigravity/Gemini independently reviews.

Use the selected host certificate and paired signing identity from trusted local setup. The application grant route opens after native READY and stops on leaving or losing that socket or closing the original profile connection. Preserve the original signed binding when reversing roles and retry the durable outbox on the current reliable stream. Check the pre-ACK and departure fences, a different certificate, stale generation, same-label profile reopen, and cold role reversal with a withheld application acknowledgement. Trusted identity selection and wrapping-key custody, player-facing cooperative entry, victory settlement and WP24 recovery retain their separate gates. [Native transport contract](../TDS.md#tds-security) · [Scheduled grants](WP23.md) · [Guest socket disposition](WP23-guest-socket.md#temporary-codex-r17-disposition)

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `20be9529843c8173bd743b54723dc6d100c6414a..7524079beb8f0f965326d30a69a04a6c90f3e361`. `ProfileGrantGuest` takes the locally selected certificate digest and public signing identity, admits work only after the guest socket's READY, and matches each received frame's generation. It retains the original signed binding before first delivery and reuses the same durable outbox and shared reliable stream after role reversal. Closing the original SQLite connection fences the route even if the same store object reopens the same profile label. The trusted-pin Windows Dev fixture drives the application adapter.

Pinned cold import and **610/610 GUT with 31,593 assertions** passed. The focused case refuses a selected certificate mismatch, a pre-ACK grant, a stale generation and a departed socket. Exact delivery and duplicate deliver 17 once to the original store. Replacing the connection check with a profile-label comparison in the focused control allowed the stale route to retain a binding in the second store and hit four expected assertion failures. The first suite at `0b3a4182c36176b57fb674f094bddd41d5cb8e7c` attempted to reload initialized `CryptoKey` objects in its test. The pinned engine refused the reload. The corrected test retained the certificate buffer and profile lifetime controls.

The 321-resource Windows Player exclusion audit and isolated boot passed. The scheduled and earned-owned Windows Dev pairs reopened selected public pins, exercised both authenticated roles, and matched the independently reviewed R20 receipts byte for byte. The socket rejected grant work before acknowledgement and after leaving in all four guest processes. The reversed host withheld a grant acknowledgement before the durable exact retry. The earned arm preserved both actual starter eliminations and the cold guest total of 40. The verifier accepted only the scoped host drain diagnostic. This transport evidence uses private loopback.

Run the pinned import/GUT commands and `test_guest_grant_route_requires_selected_host_current_generation_and_open_profile`. Export Windows Dev with `wp23_exchange_probe.tscn` and `wp23_earned_exchange_probe.tscn` respectively. Use `python -B tools/qualification/verify_wp23_exchange.py <exe> <fresh-evidence-dir> --profile-pins --guest-owned --dispatch` and append `--host-bound` or `--earned` as appropriate. Challenge a reopened same-label store and an authenticated socket paired to a different certificate. Trusted app setup and player-facing cooperative assembly, victory entitlements and WP24/WP26 remain gated.

| Evidence under `.qa-evidence/` | SHA-256 |
|---|---|
| `R22-wp23-guest-grant-verified/writer-evidence.sha256` (54 files) | `fc9e80678ee63b49e77a996000840b80e1a011a70d33fd4e2569674d2f12572c` |
| `R22-wp23-guest-grant-verified/gut.xml` | `660b96c8f289e3db9f6f5572caf617b828434003a4899951a2e40680ebacac17` |
| `R22-wp23-guest-grant-verified/scheduled/receipt.json` | `2281222cbf67532cf834260d9274b20257705f677ac595cbd14d484e7e358cf4` |
| `R22-wp23-guest-grant-verified/earned-owned/receipt.json` | `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf` |
| `R22-wp23-guest-grant-closure-control/writer-evidence.sha256` | `968e107708c4a7abbd481e80ddb2e3729a7b4ee891edf17aed6d367246589435` |
| `R22-wp23-guest-grant/writer-evidence.sha256` (initial GUT failure) | `1f2fe5268163d88b3af19277a827ab0eec43f3da222c6d646bb616af91f33917` |

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**APPROVED FOR INTEGRATION.** The owner-authorized substitute Codex reviewer examined `20be9529843c8173bd743b54723dc6d100c6414a..7524079beb8f0f965326d30a69a04a6c90f3e361`. The route requires READY on the selected DTLS certificate and the original SQLite connection. The application passes frames yielded by that socket's pump and owns the reliable send callback. The exchange still resolves each entitlement using the signed original binding.

The exact cold archive passed 610/610 tests. The focused controls refused work before READY, with another certificate, after departure, at a stale generation and after same-label profile reopen. The old route cannot bind the reopened profile. An independent control let the first send callback start departure. It prevented the second send, preserved both pending grants, rejected the old route after reopening the same SQLite file and resent both envelopes through a fresh route. All 14 focused cases passed.

The candidate's exact scheduled and earned Windows Dev binaries were checked against the source, pack, executable and SQLite hashes. Independent private-loopback runs repeated the guest-only and combined host/guest dispatch paths plus the earned path. The cold role reversals preserved the original envelope, withheld acknowledgement and once-only delivery. Both scheduled receipts and the earned receipt matched the accepted bytes, including the earned balance of 40 in the cold guest profile. Only the previously scoped host-drain diagnostic occurred. The archived Windows Player exclusion audit was reproduced.

Compose the route with trusted local identity, the application's socket pump and key custody before ordinary cooperative entry. Important and terminal grants through that entry and WP24 original-host recovery remain package gates.

| Reviewer evidence under `.qa-evidence/substitute-codex-2026-12-03/` | SHA-256 |
|---|---|
| `wp23-route-native/binary-native-scheduled.json` | `ede4d6f9c68241c8d20803a489bfc691cd854a5a69843d9e455a0d2d205bbdb6` |
| `wp23-route-native/binary-native-earned-owned.json` | `6cefa03037f7b2ffbcf75bee5a79b0674fe631417b7016d16a8f271aa72a0278` |
| `wp23-route-native/scheduled/receipt.json` and `guest-only/receipt.json` | `2281222cbf67532cf834260d9274b20257705f677ac595cbd14d484e7e358cf4` |
| `wp23-route-native/earned/receipt.json` | `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf` |
| `wp23-route-review-fixed.gdpart` | `37db41944f565d119d6a4dc5b6193d96961a434742fa422f3ddb01291f216069` |
| `wp23-route-controls-retest/gut.xml` | `8dfdf339f8291b5a2f663d3706d8d7b96b25925b0d525443350f774520c0a7c7` |
| `wp23-route-controls/gut.log` (initial reviewer setup failure) | `f17a012f35663c2ef38a93f670d5ef53609c051b3373a1055e0075efa5624016` |

The initial reviewer test attempted to issue separate occurrences in one group and the grant issuer correctly refused it. The passing retest used separate lawful issuance transactions. The control, report and diagnostics are retained outside the disposable source and import staging.

```text
Storage job closed b6e8684d450a49b4bfb996f3aa8f60e3 complete
```
