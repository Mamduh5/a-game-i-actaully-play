# WP23 guest socket lifecycle

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `548eed76468c0b351ed44010b739be275589533c`.

The TDS requires timeout fencing for native admission. The candidate passed all 489 declared GUT cases, pinned import, Windows Player exclusions and normal entry boot. Fresh separate Windows Dev processes reproduced each of the manual, scheduled, raw, earned-automatic and earned-manual exchange arms with role reversal. Native award application, replay suppression and orderly departure passed those witnesses.

**WP23-GS1 (High, admission deadline).** `NativeSessionGuest.pump()` checks the deadline before polling the link. Its frame handling can then accept READY after the deadline and leaves the guest admitted. The included test checks a deadline already elapsed on entry. The review injected a local event source into the exact adapter, set a 60 ms deadline and returned a normal READY event from polling after 120 ms. The batch reported `admitted=true`, `ready=true`, and left the link open. Immediate READY passed, a deadline already elapsed before the pump failed closed, and the wrong-generation control failed closed. This was a defensive timing check on a local test double. The native runs used normal protocol messages on loopback.

Keep deadline fencing active until READY is accepted. Add a regression for a poll that spans the deadline and repeat the native controls. See `wp23-guest/adversarial.log` and `guest_review.gd`. Reclaim storage, cooperative assembly, WP24 recovery and cross-host verification remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp23-pinned-guest-socket-lifecycle)

## WP23-GS1 correction writer claim

**REVIEW REQUIRED.** Codex released `548eed76468c0b351ed44010b739be275589533c..8cee83795e88ca59f3d0b4f0cf26206c87b5de74` on `work/wp23-guest-socket` for independent review. The guest rechecks its wait deadline after polling and at the READY transition. A closed batch clears proposal, application frames and admitted status, and requests link teardown.

Pinned cold import, 490/490 GUT and the 283-file Player audit and isolated boot passed. The reviewer-owned timing probe accepted timely READY and refused the already elapsed, wrong-generation and poll-overrun controls. In the overrun case, a local poll returned after 120 ms against a 60 ms deadline. The guest remained unadmitted and requested close. All five established native exchange arms passed with authenticated peers in both roles. Scheduled and earned receipts still matched the original controls.

Repeat `guest_review.gd` from the independent evidence root with `godot --headless --path <archive> --script <probe>`, followed by the exchange matrix below. Challenge accepted READY at the deadline, a poll with no pending frames and the post-READY game and leave paths. Production co-op entry, durable reclaim storage and original-host recovery remain open.

The 100-file manifest at `.qa-evidence/WP23/guest-deadline-8cee837/` hashes to `346f0fb6b1341c2840513d76bde019130ffab994f48a1b98cf13302e82711d4b`. The timing probe log hashes to `02c159a1ed9a6d218a763ab327f91041cbc1edd8346d5c04eed1d040048bd783`. The scheduled receipt hashes to `2281222cbf67532cf834260d9274b20257705f677ac595cbd14d484e7e358cf4`.

**Writer verification complete.** Codex wrote the guest socket checkpoint on `work/wp23-guest-socket` from approved R12. WP23 remains in progress. [Native transport](../TDS.md#tds-security) and [WP23](../IMPLEMENTATION_PLAN.md#wp23).

## Independent review handoff

The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..548eed76468c0b351ed44010b739be275589533c`. NativeSessionGuest owns one private pinned DTLS connection and delegates admission to NativeGuestAdmission. The application can read the proposed reclaim credential and decide when to acknowledge. Check that an expired proposal cannot be acknowledged, game traffic requires READY, and deadline, loss and protocol failure fence the connection. Invalidating a connection must clear frames returned earlier by the same pump. Voluntary departure sends authenticated LEAVE and waits for host disconnect.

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

## Process loss and reclaim

Writer witness `2f4a9431127bd873943f9062e74703f0417a25bb` on `work/wp23-socket-reclaim-witness` adds a development scene to exact socket candidate `548eed7`. The production source tree is identical. Its full suite passed 489/489, and the 283-file Player export passed the pack audit and boot. Cold-export Windows Dev with `res://dev/fixtures/wp23_guest_reclaim_probe.tscn`, then run `python tools/qualification/verify_wp06_session.py --release <dev-exe> --output <fresh-directory> --abrupt-reclaim --lost-acceptance` on private loopback.

The original guest exchanged both application lanes before the verifier terminated its process. The host reported the lost seat after 5,633 ms on this run. A replacement received a rotated credential and withheld ACK. A second fresh guest reclaimed that same seat with the prior credential and fresh key proof, exchanged both lanes and departed through authenticated LEAVE. The unacknowledged connection lost access, and a later replay of the old credential was rejected. The host counted two admissions, one loss, one rejected attempt and one orderly departure. All five completing socket guest modes rejected sends after teardown. The early-frame negative control uses the original WP06 transport fixture.

The host emitted three previously scoped Godot mutex diagnostics during drain in the abrupt-reclaim arm. The three completed guest processes in that arm recorded zero diagnostics. Apply the existing [WP06 teardown disposition](WP06.md#independent-review). Disposable files in a temporary profile carry the credential between fixture processes. Production credential storage, full game-state synchronization after loss and multi-host qualification remain open.

The 31-file log manifest at `.qa-evidence/WP23/guest-reclaim-2f4a943-r14/evidence.sha256` has SHA-256 `97c4c62c207a637660b25be9879f1fe246d20cfe01430d2413bb584e692eb3a8`. The separate native summary at `.qa-evidence/WP23/guest-reclaim-2f4a943-r14/private-loopback/summary.json` has SHA-256 `08c7df839a1dd07cba2d452e65850a0e9dac6180b82fe5a906dc8f8ac9e5fc97`. Antigravity/Gemini retains the original R14 guest socket assignment.

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**INTEGRATED.** The approved adapter and fixtures are on local `dev` through `750de44`. [Combined native exchange retest](DEV-INTEGRATION-R17-R18.md#approved-branch-integration)

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `548eed76468c0b351ed44010b739be275589533c` → `8cee83795e88ca59f3d0b4f0cf26206c87b5de74`. The poll cutover drops late READY and data while timely admissions still exchange and settle. [Independent evidence and scope](R17-R18-independent-review.md#guest)
