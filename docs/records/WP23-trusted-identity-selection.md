# WP23 Trusted local identity selection

## Writer claim

**IN PROGRESS.** Codex owns the immutable profile selection in `src/profile/profile_identity_file.gd`, the bounded receipt read in `src/profile/profile_store.gd`, and the related identity tests, fixture and qualification driver from `dev` `298488a5365fc0fdaf87fa8e22813e9a9e3a4d25` on `work/r23-wp23-identity-selection`. Antigravity/Gemini independently reviews. The outstanding R22 guest grant route owns a separate connection-lifetime accessor.

Publish and verify the sealed ciphertext before recording its digest, profile and original signer/certificate in the existing one-time ledger operation. Cold reopen obtains the exact selection from the original profile and receives the wrapping key through local custody. Hold use after a missing or ambiguous commit, refuse a different candidate and preserve old grants. Verify a failed commit, a lost acknowledgement after COMMIT and a valid but unselected same-signer image. Exercise cold private loopback in both transport roles. Application wrapping-key custody, key rotation, player-facing connection setup, victory entitlements and WP24 recovery retain their gates. [Independent sealed image review](WP23-identity-publication.md#independent-disposition-2026-11-30) · [Pairing and durable authority](../TDS.md#tds-security)
