# WP23 Windows wrapping-key custody qualification

## Writer claim

**REVIEW REQUIRED.** Codex releases the disposable Windows protection probe on `work/r25-wp23-dpapi-probe` at `ea1daeb2ba27ccb2356835c3a6070853dd9869ce..921f8892e939cbec46bc9d5e5a6ab9a836a25f16` to Antigravity/Gemini or the owner-assigned non-writing reviewer. The probe composes the existing sealed profile selection with Windows current-user protection behind a private child pipe. Production provider adoption, profile lifecycle, private-key backup, recovery and ordinary cooperative entry retain their existing review gates. [WP23 acceptance](WP23.md#wp23-current-acceptance) · [Microsoft DPAPI](https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata) · [Pinned Godot pipe interface](https://github.com/godotengine/godot/blob/4.7-stable/doc/classes/OS.xml)

<a id="wp23-windows-custody-retest"></a>

## Native qualification and handoff

Godot 4.7 imports and two fresh Windows Dev exports of the exact tree `e3398edbf80e005929f4b7130a22eee08d30c348` passed. The three added files are a Dev-only fixture and its scene and UID. The Player and GUT inputs match the verified R24 tree.

The fixture uses Windows PowerShell from the system directory and the current-user DPAPI scope. The executable receives fixed provider source as a command argument. The wrapping bytes or encrypted data and the profile-bound context travel only through the redirected pipe. The provider is polled with a bounded response size and deadline. The disposable writer protects a generated 32-byte wrapping key, then commits the existing exact sealed selection. A separate application process gets the same signing and certificate fingerprints from the original selection in generation one. In both runs, wrong-profile context and changed ciphertext returned the provider's refusal code.

The retest changed the protected file on disk, then held it aside entirely. Both separate readers refused without overwriting or replacing the stored key and identity. Putting the original bytes back recovered the same original selection and generation. The native evidence records public fingerprints and verdicts. The managed scratch receiving the key and identity files was retired after all dependent processes exited.

This verifies same-user local operation on this workstation using a Dev fixture. Production acceptance still needs key publication and restart ordering, lost-commit recovery, a missing provider or denied OS context, and normal co-op and signed discovery flows. A different Windows user or machine and power loss were outside the test matrix. DPAPI generally ties unprotection to the original user and machine, with exceptions for roaming profiles. [Microsoft DPAPI remarks](https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata#remarks)

Repeat the pinned Windows Dev export with `wp23_windows_custody_probe.tscn` as the temporary entry scene, or use the R24 dispatcher and `.qa-evidence/R25/windows_custody.py`. Give `create` and `reopen` the same empty managed scratch directory in separate native processes. Compare their public fingerprints, verify generation one and exercise the two refused disk arms and restored original arm. Inspect the provider's command line and logs using the generated fixture key. Challenge a stuck child, wrong output shape and an unavailable provider before moving the technique into the application.

| File under `.qa-evidence/R25/` | SHA-256 |
|---|---|
| `custody/summary.json` | `896cf1ec0e8ade0e43036656cef11d5d5db6ce659ad0cae52643939bc1338141` |
| `custody-retest/summary.json` | `d8f689288a46acb4ea4b236c779f0ec5a9461fb92947d630d302d6774e2b5c63` |
| `custody-retest/dispatch-source.json` | `cd29c45f79c04fbb20844708955bd7408a8a5883df898d9f627504a9faafa4ff` |
| `custody-retest/missing-file.log` and `custody-retest/corrupt-file.log` | `31bc39571a9d9a430d5e6912460aa7cd01764869f234058775c286e18bc080ff` |
| `windows_custody.py` | `c53ec4939a4836f03e965a71c1aa3088fee50f43036de33f55cb64b41cb929df` |

<a id="independent-antigravity-disposition"></a>

## Independent disposition (Antigravity/Gemini, 2026-12-03)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS.** Antigravity/Gemini independently verified the Windows DPAPI pipe custody qualification `ea1daeb2ba27ccb2356835c3a6070853dd9869ce..921f8892e939cbec46bc9d5e5a6ab9a836a25f16` (tree `e3398edbf80e005929f4b7130a22eee08d30c348`) directly via its writer artifacts and natively inside the exact composed witness `9ba8231c212da61d719d4c2489bbac49745cc243`.

- **Independent native verification (pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):** All writer SHA-256 digests under `.qa-evidence/R25/` verified verbatim. A fresh clean-archive `Windows Dev` dispatcher export passed `.qa-evidence/R25/windows_custody.py` across all arms in separate native Windows processes: `create`, cold `reopen` (matching signing and certificate fingerprints at generation 1), wrong-profile context refusal, `corrupt-file` and `missing-file` refusal (both matching `31bc3957...` without overwriting committed identity), and `restored-file` recovery of the exact original selection and generation.
- **Non-blocking limitations:** Qualifies same-user local Windows DPAPI pipe operation in a Dev witness only. Production default provider wiring, stuck-child/unavailable-provider handling in production entry, cross-user/cross-machine portability, private-key backup/recovery, and normal cooperative entry remain gated in WP23/WP24.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/wp23-custody/` | SHA-256 |
|---|---|
| `r25-dpapi/summary.json` | `e7c370d3e3385260f3d131392da45b28d754e68ca14155d227094121ca7ad0bd` |
| `r25-dpapi/create.log` | `1f96f461daf0609921064351a3e2b5979e1041a6d84bb50848074aeb7d5c2808` |
| `r25-dpapi/cold.log` and `r25-dpapi/restored-file.log` | `703456ee6824dde262c631963a505c0154470a7eb28af351153e1a6c0eb8eac1` |
| `r25-dpapi/corrupt-file.log` and `r25-dpapi/missing-file.log` | `31bc39571a9d9a430d5e6912460aa7cd01764869f234058775c286e18bc080ff` |
