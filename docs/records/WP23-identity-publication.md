# WP23 sealed local identity publication

## Independent disposition (2026-11-30)

**APPROVED WITH NON-BLOCKING LIMITATIONS** · temporary Codex reviewer · base `8c690f79beed63ec735a208b1c2ce61250eb35fc`, tested head `d68a235565cc8b1744e0e1a61a3ce311151ca7ee`.

The [native pairing policy](../TDS.md#tds-security) requires a persistent original signer and an independently pinned certificate. `ProfileIdentityFile` authenticates the sealed image before staging, reads back the written bytes and uses the ciphertext digest as the selection. Reopen checks this exact digest and the external profile, signer and certificate. Its full exact archive passed 488/488 declared GUT cases, Windows Player exclusions and normal entry boot.

Two independent Windows Dev repetitions each launched two same-image publishers and a separate cold reader. Each pair produced one exact selected image. A changed selected file refused cold reopen and repeat publication with the existing bytes preserved. Both authenticated seat roles completed the established private-loopback exchange. Both receipts matched `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc`. The reviewer-owned probe separately refused wrong signer, certificate and wrapping key, and rejected an authenticated reseal of the same identity substituted at the earlier digest. Republication preserved the substituted bytes. See `wp23-identity/adversarial.log` and both native receipt directories. Run `native_review.py identity` for a fresh independent run.

This is a local selected-image checkpoint. The caller still owns trusted reference selection and wrapping-key custody. Production credential custody, power-loss durability, and whole cooperative entry and original-host recovery retain their existing gates.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp23-sealed-local-identity-publication)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

**Writer verification complete.** Codex wrote the selected-image checkpoint on `work/wp23-identity-publication` from approved R12. WP23 remains in progress. [R12 identity](WP23-local-identity.md) and [WP23](../IMPLEMENTATION_PLAN.md#wp23).

## Independent review handoff

The original review handoff to Antigravity/Gemini covered `8c690f79beed63ec735a208b1c2ce61250eb35fc..d68a235565cc8b1744e0e1a61a3ce311151ca7ee`. ProfileIdentityFile authenticates the existing sealed image against the caller's wrapping key, expected profile, signer and certificate before publication. It stages the verified ciphertext in the destination directory, flushes and reads back the bytes, then publishes under their SHA-256. Reading accepts only the exact lowercase digest, a bounded matching file and the independently supplied identity tuple. A retry with the same bytes must reopen the same file. Resealing the same identity creates a different selection and preserves the earlier image.

Cold-import a Git archive using Godot 4.7. Full GUT **488/488 with 21,333 assertions**. The publication tests cover retry, two selected sealed images for one identity, wrong profile, invalid selection, an abandoned stage and preservation of a damaged destination. The 283-file Windows Player pack passed audit and boot.

Export Windows Dev with `res://dev/fixtures/wp23_local_identity_probe.tscn`. Run `python tools/qualification/verify_wp23_local_identity.py <exe> <fresh-evidence-directory>` twice. The verifier launched two processes to publish the same selected image into one empty directory. Both succeeded, one file remained and its bytes matched the selection. A fresh process reopened it. After one byte was changed, cold reopen and republication both failed and the corrupted bytes remained. Each role then reopened its own intact identity and exchanged both native lanes as host and guest. Wrong-profile and wrong-pin controls passed. The host emitted only the scoped WP06 drain diagnostics. Both guest logs were clean.

The 51-file manifest at `.qa-evidence/WP23/published-d68a235-r14/evidence.sha256` has SHA-256 `0d6bea30a32a6ac1eb58d130785df12400edcbf2eb611b1870f9c0268dacc9aa`. Both native receipts matched the independent R12 identity receipt byte for byte, SHA-256 `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc`.

Challenge a changed signer or certificate, substituted same-identity ciphertext, interrupted staging and two concurrent publishers. The fixture stores its wrapping key and selection in disposable setup files. Application custody of the wrapping key, trusted reference selection, reclaim-token storage, power-loss durability and the player-facing cooperative entry remain open.

## Cold identity with the production guest socket

The isolated composition `2863c41672d4b8bdff02d013f192a7ac1aad41d8` on `work/r14-published-guest` uses the published identity for signing and the authenticated guest socket for both reversed roles. Run the same native identity verifier on this source. It also requires each guest to observe the proposal, leave through the host and fence subsequent sends. Both runs reproduced the independent R12 receipt. Both concurrent publication controls passed in each run. GUT passed 491/491 with 21,357 assertions and the 285-file Player pack passed audit and boot. The 51-file manifest at `.qa-evidence/R14/published-2863c41-r14/evidence.sha256` has SHA-256 `193e3538c6f0e6aa62b9afb0148309166afc42f832d4ce4e21ebb2fa37f2e16d`. The two R14 production sources retain their separate independent assignments.
