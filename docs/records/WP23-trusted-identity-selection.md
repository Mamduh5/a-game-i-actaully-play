# WP23 Trusted local identity selection

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the immutable profile selection in `src/profile/profile_identity_file.gd`, the exact receipt read in `src/profile/profile_store.gd`, and the related identity tests, fixture and qualification driver from `dev` `298488a5365fc0fdaf87fa8e22813e9a9e3a4d25` on `work/r23-wp23-identity-selection`. Antigravity/Gemini independently reviews. The outstanding R22 guest grant route owns a separate connection-lifetime accessor.

Publish and verify the sealed ciphertext before recording its digest, profile and original signer/certificate in the existing one-time ledger operation. Cold reopen obtains the exact selection from the original profile and receives the wrapping key through local custody. Hold use after a missing or ambiguous commit, refuse a different candidate and preserve old grants. Verify a failed commit, a lost acknowledgement after COMMIT and a valid but unselected same-signer image. Exercise cold private loopback in both transport roles. Application wrapping-key custody, key rotation, player-facing connection setup, victory entitlements and WP24 recovery retain their gates. [Independent sealed image review](WP23-identity-publication.md#independent-disposition-2026-11-30) · [Pairing and durable authority](../TDS.md#tds-security)

## Independent review handoff

**REVIEW REQUIRED.** Review `298488a5365fc0fdaf87fa8e22813e9a9e3a4d25..62b4656a8e931e0e0217c919fa0ccc6cb6f62ef1`. The selector records the sealed-image hash and both public identity fingerprints in one canonical claim on the existing SQLite receipt format. The trusted reopen checks that claim against its committed request digest and the open profile before authenticating the exact selected file with the caller's wrapping key. The first commit fixes the selection. An identical retry resolves to the same generation, and an alternate ciphertext conflicts even when the same key and certificate authenticate it.

Pinned cold import, **610/610 GUT with 31,589 assertions**, the 319-resource Windows Player audit and isolated boot passed. The native SQLite test kept the selection closed after a refused commit and after a withheld confirmation of the successful retry. Once the original receipt could be read, the matching request returned generation one and the alternate conflicted. Backup validation and a cold reopen preserved the claim. A different profile, a wrong wrapping key, and valid alternate ciphertext placed at the selected path all refused use. The attempt preserved the substituted bytes for diagnosis.

Two native ledger runs each staged a valid alternate image, pointed the fixture's separate selector at it, and reopened the original selection before and after an exact substitution control. They then paired the selected identities and exercised both host/guest role assignments on private loopback. The ledger receipts were byte identical across runs. Their handshake and departure results match the earlier independent receipt after removing the additional selection controls. The legacy path also matched the same independent receipt on its exact-binary retry. The first legacy run delivered both lanes and completed the host-owned departures, but the Bob host logged the unwaived `-30464` during the observed boundary. That failed run remains in the evidence alongside the clean retry.

Reproduce pinned cold import and GUT, including `test_profile_retains_one_exact_sealed_selection_across_unknown_commit_and_cold_reopen`. Export Windows Dev with `res://dev/fixtures/wp23_local_identity_probe.tscn` and run `python -B tools/qualification/verify_wp23_local_identity.py <exe> <fresh-evidence-dir>` once per mode with and without `--ledger-selection`. Challenge an intact alternate file when the selected file is damaged and the earlier commit acknowledgement is unavailable. Wrapping-key custody, rotation, interactive cooperative entry and original-host recovery retain their gates.

| Evidence under `.qa-evidence/R23/identity/` | SHA-256 |
|---|---|
| `writer-evidence.sha256` (86 files) | `a4c346b59aa1ef8296186f3c33f75c6129eb6a389fa84fa0c0cd66f229d74e7f` |
| `gut.xml` | `e28476839aa9fc89da19294394ffabb654dc8f99e67d42164ebb30c2703ddbed` |
| `ledger-first/receipt.json` and `ledger-repeat/receipt.json` | `3e36b3e1bd3ff3735171b06528cc0233bcf354d9c623aa5d7d9da86270b88f3f` |
| `legacy-retry/receipt.json` | `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc` |
| `legacy/receipt.json` (unwaived diagnostic) | `906abf6bc7a22ede00aaec30eb63492400652cbcbf8afcf0d1b7b4027d09fe41` |

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**APPROVED FOR INTEGRATION.** The owner-authorized substitute Codex reviewer examined `298488a5365fc0fdaf87fa8e22813e9a9e3a4d25..62b4656a8e931e0e0217c919fa0ccc6cb6f62ef1`. The writer publishes and authenticates the sealed image before committing the exact selection. Reopen checks the profile, committed request digest, selected image hash, signing identity and certificate before use. A retry of the first choice preserves its generation.

The exact Windows cold archive passed 610/610 tests, including the refused write, lost commit acknowledgement, wrong wrapping key, alternate ciphertext and cold reopen. An independent test damaged the selected file while the successful SQLite write's acknowledgement was withheld. The selector refused the intact alternate before and after cold reopen and preserved the damaged selected bytes. All eight focused cases passed. The independently rerun private-loopback ledger and legacy modes used the hash-verified source, pack, executable and SQLite build. The ledger mode refused an intact alternate and substituted bytes at the selected location, reopened the restored original and passed with each selected identity as host after cold provisioning. Both native receipts matched the recorded successful arms byte for byte. The archived Windows Player exclusion audit was reproduced.

Application wrapping-key custody, rotation, interactive cooperative entry and original-host recovery remain due. Compose the selected identity with both grant routes and test the normal entry path before package closure.

| Reviewer evidence under `.qa-evidence/substitute-codex-2026-12-03/` | SHA-256 |
|---|---|
| `wp23-selection-native/binary-native-dev.json` | `879a2113417cac17577ced9b9dad239120394b4d34849599044ba5dd330fcd5d` |
| `wp23-selection-native/ledger/receipt.json` | `3e36b3e1bd3ff3735171b06528cc0233bcf354d9c623aa5d7d9da86270b88f3f` |
| `wp23-selection-native/legacy/receipt.json` | `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc` |
| `wp23-selection-review.gdpart` | `a1ad8f4bad9af31f24b76238233af3d49bb7647db6311c19865aec45386f36be` |
| `wp23-selection-controls/gut.xml` | `27ac8f9560c8e6d9989603fca9321b535958d7e83a1a684738f4a3f6e0ade23e` |
