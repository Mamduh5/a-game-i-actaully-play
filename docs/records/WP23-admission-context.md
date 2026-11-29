# WP23 admission context ownership

## Writer claim

**RELEASED FOR REVIEW.** Codex owned `src/transport/native_admission.gd` and its focused unit test on `work/wp23-admission-context` from `b244745126775a36461cc84ac8033a51de70f7b5`. The R12 local identity candidate stays at `9fbc9de11c419768783ab7275cfff135e00c8757`. [R11 WP23-O1 observation](WP23.md#independent-r11-host-grant-dispatch-guest-admission-and-durable-public-pairing-review-6ca5a56--0be59dc--61a5ffa) · [Native admission contract](../TDS.md#tds-security)

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `b244745126775a36461cc84ac8033a51de70f7b5..0a2a0bf6344277adbe74ac8a7a17d0e22b6be436` on `work/wp23-admission-context`. This corrects the R11 buffer alias observation. The admission owner captures its own host and run IDs at construction. Later caller changes leave the admitted context and subsequent challenge proof unchanged. The existing signed transcript format and admission lifecycle are preserved.

- A base archive of `b244745` with only `tests/unit/test_native_admission.gd` overlaid ran the added focused case and failed. Both challenge IDs followed the caller's later buffer changes, and the original guest proof failed. The exact corrected archive passed **461/461 GUT** with 20,187 assertions, the 277-file Windows Player audit and isolated boot.
- Two runs of the existing Windows Dev cold identity role reversal matched the earlier local identity receipt byte for byte. Both seats authenticated, exchanged two frames in each role and departed. A different profile could not reopen the identity. Guest diagnostics were empty and hosts retained the scoped WP06 drain diagnostic.
- Reproduce with pinned Godot `4.7.stable.official.5b4e0cb0f`, cold import, isolated profiles, `GODOT_MCP_RUNTIME=off` and GUT. For the base control use the same test on the base archive and select `test_admission_keeps_its_original_host_and_run_context`. Export `res://dev/fixtures/wp23_local_identity_probe.tscn` as the Windows Dev entry and run `python -B tools/qualification/verify_wp23_local_identity.py <exe> <fresh-evidence-directory>`. The R11 observation awaits independent disposition. Application co-op entry and full WP23 remain open.

| File under `.qa-evidence/R12-writer/` | SHA-256 |
|---|---|
| `wp23-admit-base-control/targeted.xml` | `72f629c58e6f373197760e79de08e9f19304d5888b047e26c0b71b6aca903bbb` |
| `wp23-admit-0a2a0bf/gut.xml` | `c72abaf2523268361222ea7ed3347159b53a8a918f6ff97c65be4d631f0fd38b` |
| `wp23-admit-0a2a0bf/player-manifest.txt` | `fd799f479663e1d0fde528b4f38840c9db03a936f2a8294839faa9b7b95e70ee` |
| `wp23-admit-0a2a0bf/native/receipt.json` and `repeat/receipt.json` | `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc` |

## Independent R12 admission context review (0a2a0bf)

- **Reviewer:** Antigravity/Gemini (independent review under `AGENTS.md`).
- **Reviewed range:** `work/wp23-admission-context` `b244745..0a2a0bf` (`0a2a0bf6344277adbe74ac8a7a17d0e22b6be436`).
- **Verdict:** **`CHECKPOINT APPROVED FOR INTEGRATION`** (closes R11 observation **`WP23-O1`**; no new findings).
- **Writer evidence verification:** All 3 tracked digests under `.qa-evidence/R12-writer/wp23-admit-0a2a0bf/` matched on disk.
- **Independent verification performed:**
  - Clean archive of `0a2a0bf`: cold import passed; full GUT passed **461/461 (20,182 assertions, 0 failures)**; `Windows Player` export + exclusion audit passed (**277** files); isolated Player boot exited 0 cleanly.
  - Negative counterexample: overlaying `0a2a0bf:tests/unit/test_native_admission.gd` onto base `b244745` failed (`rc=1`, `test_admission_keeps_its_original_host_and_run_context` failed before `.duplicate()` defensive copies in `NativeAdmission._init`).
  - Native `Windows Dev` two-process loopback witness (`verify_wp23_local_identity.py`) passed both role reversals cleanly with receipt `c209f123f999...` byte-identical to `dev` `f31f4f0`.
  - Independent adversarial probes (`adv_r12_wp23_admit.gd`, **3/3** checks, 0 script errors): confirmed mutating and clearing caller `host_id`/`run_id` byte arrays after `NativeAdmission.new()` leaves initial offer/challenge verification, single-use attempt anti-replay, post-`drop_connection` reclaim verification, and wrong-epoch refusal bound strictly to the original context.

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `wp23-admit-0a2a0bf/gut-unit.xml` | `1fb1fb8f10831e41c35867c3dd3ae8e1d27cb651db2814d42fc0f9d42ef48b71` |
| `wp23-admit-0a2a0bf/player-manifest.txt` | `9fec81b83df8d70a58395880bcadfdda4a122f5865776efa22c1467a69b84683` |
| `wp23-admit-0a2a0bf/player-boot.log` | `92fdce1ddc786dde32807b2cb7b720e956b848b9f454e1a1c03cfd176a9b0952` |
| `wp23-admit/native-admit/receipt.json` | `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc` |
| `negative-counterexamples/wp23-admission-context.log` | `6a36c85249c9cad8bbffb5ac912c64c4cb0cd8498070ac7273df5a29a1278d69` |
| `adversarial-probes/wp23-admit.log` | `3c78a8f005abc4ca74a468f8c2cdf1ee5cef3b573e5942a0f2a550ab69806ecf` |
