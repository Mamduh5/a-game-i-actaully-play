# WP23 Windows profile protection provider

**REVIEW REQUIRED.** Codex owns the production Windows protection adapter and its explicit connection to the opened profile on `work/r41-wp23-platform-custody`. Antigravity/Gemini independently reviews `48986a18aab00b95647091457d0ebc4a180535ee..a854ec83eb5ee128ee7bb042b274acc6d420cac9`, tree `8e512672e857bc05bca0e5097e334c0c518dc70c`.

Use the independently qualified Windows current-user DPAPI pipe and the landed custody owner. Exercise bounded child completion, refusal and unavailable-provider cases, explicit first setup in the normal application, and cold reopening of the exact selected identity. Verify ordinary solo behavior alongside the new entry. M4's peer connection, signed discovery issuance and full recovery retain their separate gates.

[Windows qualification](WP23-windows-custody.md#independent-antigravity-disposition) · [Application custody](WP23-application-custody.md#independent-antigravity-disposition) · [R40 integration](DEV-INTEGRATION-R40.md#r40-m4-landed)

## Normal profile preparation

After opening an exclusive local Windows profile, the player can choose **Set up local identity** once and **Open local identity** on later launches. Solo preparation continues to work when Windows protection is unavailable. The action binds the R40 custody owner to the inbox Windows PowerShell current-user DPAPI API. The executable resolves through the absolute Windows system root. A fixed script receives the key and 32-byte custody context over private standard I/O. Requests, replies and child time are bounded. Refusal, missing executable, unexpected response and a canceled child return no key. The loaded signing key and DTLS certificate are retained by the open application shell. Initial setup uses a one-year certificate and a 60-second clock allowance. Local identity renewal, portability, cooperative entry and signed grant integration remain open.

## Writer verification

- Pinned Godot `4.7.stable.official.5b4e0cb0f`, cold archive and exact discovery of **628/628 GUT tests**, 32,066 assertions. The provider test terminated an actual stuck child, reused the same adapter successfully, rejected a wrong context and rejected missing or oversized responses.
- Audited **327 Windows Player files**. The normal app and adapter were present. Dev, GUT, tests, tooling and MCP runtime were excluded. An isolated Player boot passed. The clean archive at `3da57dd3e9a620cd455a5a4a5095944c85044d9f` and final candidate have identical production, test, project and export files. The final commit types one Dev witness value explicitly and the corrected Windows Dev export used the final SHA.
- In the final Windows Dev build, both headless and rendered first setup committed selection at generation one. Separate cold processes reopened the same signer and certificate, signed and verified a test digest, and kept both ticket hash and checkpoint unchanged. A competing open was refused by the profile lease. The native verifier requires exactly one SQLite lock diagnostic with the competing-open fixture frame and rejects other script or engine errors. The unavailable provider case left selection and ticket absent, and entered a solo run through the same preparation screen.
- All ten established custody restart and fault cases passed against the final Dev build. The low-level DPAPI create, cold reopen, wrong-context/ciphertext, corrupt or missing file, and restored-original controls also passed with the production adapter. Test profiles stayed in managed scratch. The retained rendered PNG shows the identity ready state alongside the ordinary preparation controls.

Independent review should try to cross the exclusive profile boundary during a pending child, re-run the stuck-child and refusal controls, verify the fixed command and data path, and compare the actual cold signer, certificate, selected generation and ticket. Use `.qa-evidence/R41/verify_candidate.py`, `.qa-evidence/R24/export_dispatch.py` and the managed native runner `.qa-evidence/R41/run_profile_native.py <dispatcher-directory> <fresh-evidence-subdirectory>`. Full native faults use the existing R25 and R26 custody runners.

| Evidence under `.qa-evidence/R41/` | SHA-256 |
|---|---|
| `qualification-retry/source.json` | `49c4daef8bfd9c3dcf0cbdd696dd111dc9f3b54bc67994d2eb11bcd2571a32a1` |
| `qualification-retry/gut.xml` | `944070038afbfdb916608ded7a07222f5e036b08527ebe876b4d70f28f6df3c8` |
| `qualification-retry/player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `native-verification/dispatch-source.json` | `11e29052c286a4cabf0accec37e1faa5e810e90b023a95cbe3c0ada30c32d276` |
| `native-verification/normal-profile/platform-profile.json` | `7cceaad8293954ca94b4c278eb1d979cf7c4dbc0d740c479f28820ed2fd73abd` |
| `native-verification/normal-profile/rendered/reopen.png` | `51e618f5758835102f4c43ff00dbbca929dadcafc279378ec25d9bef5becec53` |
| `native-verification/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-verification/application-custody.json` | `365d394d110f0185906eabe4b0954d39043c7e489318319a83383ab61fc0435d` |
| `native-verification/summary.json` | `3c1ea2882ffc5daa7f28baf17b1dc50ebb7e4793b97ebce3932dff2705276196` |
| `run_profile_native.py` | `f76ffc64c1ca4897d3113e8bcfa777396150120cbfa18475548f026e5a7c4cf8` |

The successful cold retry supersedes the first managed cold wrapper failure caused by an isolated Windows shell folder. The corrected Dev export supersedes the earlier fixture script diagnostic. The final native runner distinguished the deliberate competing-open SQLite error from unexpected diagnostics. The three original failure logs remain outside those jobs' disposable scratch.

```text
Storage job closed 82ebdf85e6184b09ace08af6fdf8e2ee complete
Storage job closed 1cb1c985e0e9401b9c87eeb9c3d3d7cb complete
Storage job closed afd347737e064a36bd16f8db57fe123e complete
```

The managed cleanup receipt `cleanup-c1d6317c09e34814b0a10663f150b5cc.json` confirms deletion of those three exact scratch directories and 66,303 logical bytes. D: had 37,875,851,264 bytes free at the following probe. The review worktree and cited writer evidence remain available.

<a id="r43-provider-landed"></a>

## R43 provider integration on dev

The ten approved R41 files match the reviewed head byte for byte. Codex rehearsed them with landed C24 at `76882024176a855c6b556f8da3ef193b0515b705`, tree `5ee4e21aba844eb56d54174cef4abbc9cbfab57e`, then landed the identical build inputs at `46b7f3e2a3a8d496a74796e79cee124a0298aeed`, tree `aab5cde55f5196790f18b95a8fd6c7e9b50541ec`. Normal Windows profile preparation now creates and cold-reopens an identity through the explicit local action. A profile can still start solo when protection is unavailable. [Independent disposition](#independent-antigravity-disposition)

The composed build passed **667/667 GUT** with 33,381 assertions, the 327-file Windows Player audit and isolated boot, native headless and rendered identity setup with cold reopen, the unavailable-provider solo entry, all ten restart and custody controls, ordinary solo earnings and exact C24 stock replay.

| Evidence under `.qa-evidence/R43/verification/` | SHA-256 |
|---|---|
| `gut.xml` | `7969313711d8ab15182f0982aa42e3082ffae212343ba0e8a2981120eb9bab49` |
| `dispatch-source.json` | `12d594ef5a9696b99e81d4d5874ef6ce9f2ce518055d7e7e3f399228e1e8dd11` |
| `player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `normal-profile/platform-profile.json` | `2ff9461fda859e3c4f3dd27a2eefba57f202459adfbd9ce677225d7a80f91a1a` |
| `summary.json` | `4c1a3ddc4d5009df408b33080f96de660e794a51191532b4e021053fde7209b9` |
| `native/stock-replay.json` | `c115463deff9a87fa76020f732aa92ce20778140d01be86a5b4ef864f38a107c` |
| `native/ordinary-opening.json` | `d032c09dfad05951818b96956c11393583cfc85b344d6281f5b55ffe7899d336` |

The next normal application scope is [trusted peer setup](WP23-peer-pairing-entry.md). Host and guest entry, signed discovery issuance, important and terminal award settlement, identity renewal and WP24/WP33 recovery retain their gates.

### Landed provider worktree retirement

The independently reviewed R41 scope and verified R43 composition are on `dev`. The original branches retain the candidates. The writer and reviewer logs, rendered captures and associated artifacts remain at the cited paths outside these worktrees. Inspection found only regenerable Godot caches in the ignored directories. The peer setup worktree remains claimed.

Storage worktree closed a854ec83eb5ee128ee7bb042b274acc6d420cac9 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R41\platform-custody-worktree

Storage worktree closed 76882024176a855c6b556f8da3ef193b0515b705 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R43\platform-composition-worktree

Normal Git removal retired both cache-only worktrees. The measured free-space gain on D: was 44,359,680 bytes. The candidate refs and cited evidence remain available.

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (WP23 production Windows profile identity)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `48986a18aab00b95647091457d0ebc4a180535ee..a854ec83eb5ee128ee7bb042b274acc6d420cac9` (tree `8e512672e857bc05bca0e5097e334c0c518dc70c`, branch `work/r41-wp23-platform-custody`). Reviewed independently by Antigravity/Gemini on 2026-12-03.

- **Security, lifecycle & boundary audit:** Verified `src/profile/profile_windows_protection.gd` resolves `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe` via an absolute path, runs a fixed `-EncodedCommand` script with `DataProtectionScope::CurrentUser`, passes the 32-byte custody context and key material only over private standard I/O (never in arguments or temp files), clears sensitive byte arrays on both PowerShell (`finally`) and GDScript sides, bounds request/reply sizes (`1024`/`1400` bytes) and child runtime (`5000 ms`), validates canonical base64 round-trip and exact 32-byte `unprotect` output size, and fails closed on refusal, timeout, oversized reply, or `cancel()`. Verified `src/app/main.gd` binds the explicit **Set up local identity** / **Open local identity** action to `ProfileIdentityCustody` on the opened exclusive profile, locks preparation controls and blocks solo start while pending, cancels in-flight children on `request_orderly_quit()` and `_exit_tree()`, preserves `_local_identity` and disabled `"Local identity ready"` state across solo runs, and keeps solo preparation available when Windows protection is unavailable.
- **Independent clean-archive verification:** Verified all 10/10 writer SHA-256 hashes under `.qa-evidence/R41/` and inspected the rendered preparation UI (`reopen.png`). On a clean `git archive` checkout of `a854ec83` in managed scratch (evidence under `.qa-evidence/antigravity-review-2026-12-03/r41-wp23-platform/`):
  - **Independent adversarial probe (`probe_r41_wp23_platform.gd`):** **42/42 checks passed** (`0` failures; only the two deliberate expected error lines from non-canonical base64 decoding and the competing exclusive SQLite open): verified fixed executable path and hardened script invariants; pre-spawn input validation rejections; real Windows DPAPI round-trip and wrong-context `REFUSED` (`code == 5`); rejection of a real valid DPAPI ciphertext whose plaintext is 16 bytes instead of 32; fail-closed rejection of non-canonical base64 and noisy exit-5 replies; live mid-flight `cancel()` killing the running PowerShell PID and restoring adapter usability; mid-flight cancel and clean retry inside `src/app/main.tscn`; mid-flight preparation lock, blocked programmatic `StartSolo`, and `BUSY` refusal of a competing `ProfileStore.open()` while `_identity_pending == true`; retention of `_local_identity` across solo entry/return; and fail-closed `null` with zero commit/ticket on mid-flight connection close under `ProfileIdentityCustody`.
  - **Regression & Player boundary:** Cold import passed; **628/628 GUT** (`0` failures, `0` errors) passed; 327-file Windows Player export, exclusion audit (`player-manifest.txt` `e67becb6...`, exact match to writer; confirms `main.tscn` and `profile_windows_protection.gd` included while Dev/GUT/tests/tools/docs/MCP are excluded) and isolated Player boot (`player-boot.log` `150bd020...`, exact match) passed.
  - **Native Windows Dev witnesses:** Passed `R41/run_profile_native.py` (headless & rendered fresh create at generation `1`, cold process reopen matching exact 64-hex `signer`, `certificate`, `after_ticket` with signature verify and competing-open `BUSY`, plus unavailable-provider solo fallback; visually inspected reviewer `reopen.png` `51e618f5...`, exact match), `R26/run_application_custody.py` (all 10 process-restart and missing/damaged custody fault arms), and `R25/windows_custody.py` (low-level DPAPI create/cold/wrong-context/altered-ciphertext/corrupt/missing/restored controls through the production adapter).
- **Non-blocking observations and retained gates:**
  - *Minor non-blocking observations:* (1) `Marshalls.base64_to_raw()` logs a Godot `b64_decode` error if a rogue child writes invalid base64 (still fails closed with `{}`); (2) `_show_codex`/`_show_upgrades`/`_show_candidate_pool` rely on disabled UI buttons during `_identity_pending` rather than checking `_identity_pending` explicitly as `_start_solo` does. Neither violates security or normal UI operation.
  - *Retained WP23/M4 gates:* Normal cooperative entry using the qualified provider, certificate renewal/portability, live signed discovery issuance (WP21), important/terminal grant & fault closure (WP23), and full M4 recovery (WP24/WP33) retain their separate acceptance gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r41-wp23-platform/` | SHA-256 |
|---|---|
| `probe_r41_wp23_platform.gd` | `075d0eccf865e1ba0768a9dc75116e841e3db56c4cd25a000484ff62bfb342aa` |
| `adversarial.log` | `33de50e31ee21483d324e2cd09859a5ac6e3508f2f5b31378950f47f9dc81951` |
| `gut.xml` | `89604d31dd285dca5c91b3599e0bf40552daa22536a00537abb95341a9733fc5` |
| `player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `native/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native/normal-profile/platform-profile.json` | `56ec9786d247eaba7b102284901540c9ea8b63c7d32425d9731d12a090f65d7f` |
| `native/normal-profile/rendered/reopen.png` | `51e618f5758835102f4c43ff00dbbca929dadcafc279378ec25d9bef5becec53` |
| `native/summary.json` | `03eddc5ccf340eaeb1fb12d72c254b70068e18c82e70a3f598cdea640275c8d9` |

An earlier reviewer probe-harness run failed only on the wrapper allowlist for the probe's deliberate non-base64 test (`42/42` assertions passed), was superseded by clean run `0e2c5e7470e24bb487bca544ea1a34ba`, and holds no unique diagnostic evidence.

Storage job closed 877aac4cff5141108f238f9bb08c01d1 complete
