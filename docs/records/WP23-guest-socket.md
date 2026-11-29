# WP23 guest socket lifecycle

**REVIEW REQUIRED.** Codex wrote the guest socket checkpoint on `work/wp23-guest-socket` from approved R12. WP23 remains in progress. [Native transport](../TDS.md#tds-security) and [WP23](../IMPLEMENTATION_PLAN.md#wp23).

## Independent review handoff

Antigravity/Gemini reviews `8c690f79beed63ec735a208b1c2ce61250eb35fc..548eed76468c0b351ed44010b739be275589533c`. NativeSessionGuest owns one private pinned DTLS connection and delegates admission to NativeGuestAdmission. The application can read the proposed reclaim credential and decide when to acknowledge. Check that an expired proposal cannot be acknowledged, game traffic requires READY, and deadline, loss and protocol failure fence the connection. Invalidating a connection must clear frames returned earlier by the same pump. Voluntary departure sends authenticated LEAVE and waits for host disconnect.

Cold import with Godot 4.7. The full GUT suite passed **489/489 tests and 21,337 assertions**. The 283-file Windows Player pack passed its exclusion audit and booted. Unit cases include an unopened guest, loss following a valid frame in the same batch and a late READY at the deadline.

Export Windows Dev with the appropriate scene below. For each row run `python tools/qualification/verify_wp23_exchange.py <exe> <fresh-directory> --profile-pins` plus the listed flags. The verifier starts fresh, separate host and guest processes for the original and reversed roles. It uses distinct profiles and private loopback, drops an application acknowledgement and checks the durable state. Each owned guest proved that sends were fenced before ACK and after LEAVE and its link closed after host teardown.

| Evidence arm | Scene under dev/fixtures | Additional flags |
|---|---|---|
| manual | wp23_exchange_probe.tscn | `--host-bound --guest-owned` |
| scheduled | wp23_exchange_probe.tscn | `--host-bound --guest-owned --dispatch` |
| raw-control | wp23_exchange_probe.tscn | `--host-bound --dispatch` |
| earned-owned | wp23_earned_exchange_probe.tscn | `--earned --guest-owned --dispatch` |
| earned-manual | wp23_earned_exchange_probe.tscn | `--earned --guest-owned` |

All five arms passed. The original guest had 17 currency, the original issuer retained two unacknowledged envelopes, and the reversed host reached 40 with zero outstanding envelopes at the issuer. The manual, scheduled and earned scheduled receipts matched the R11 pins-manual, pins-all and earned-pins-dispatch receipts byte for byte. The scheduled owned and raw-control receipts also matched. The 106-file manifest at `.qa-evidence/WP23/direct-548eed7-r14/evidence.sha256` has SHA-256 `584eb0f03636a373d54e3936f82346fb5bb93439164a045e264f8f3ad21e40e3`.

Challenge a rejected proposal, post-ACK loss, wrong generation, an application frame followed by disconnect, and a second use of a closed guest. The fixture retains the credential in memory and exercises initial admission under both roles. Durable reclaim storage, live process recovery on this adapter, player-facing cooperative entry, LAN topology, victory entitlements and whole-world assembly remain open. WP24 and WP26 retain their WP23 dependency.
