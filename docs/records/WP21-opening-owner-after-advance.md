# WP21 Opening ownership after frontier advancement

## Writer claim

**IN PROGRESS.** Codex owns the original opening fence in `src/profile/profile_ordinary_session.gd`, the cold opening test and the existing solo native entry witness from `dev` `dfe8b4b1344353e5a18c40fb21ef6eae00cb5f3b` on `work/r23-wp21-advanced-opening-owner`. Antigravity/Gemini independently reviews.

The approved tick-zero opening records a unique claim. The live suffix will advance the current frontier to a different operation. Challenge legacy entry for the same run after that advancement while the opening winner is live and after cold reopen. Preserve the active owner's marker and exact settlement. Verify fresh independent runs and the existing ambiguous opening/loser controls. The R20 verdict remains scoped to its original revisions. This checkpoint does not adjudicate a replayable later frontier or allow a recovered run to resume. [R20 opening disposition](WP21-solo-opening-frontier.md#independent-r20-antigravity-disposition) · [Original authority](../TDS.md#tds-host)

## Evidence recovered for the package review

The held writer scope has candidate `3800295a6feb29f034663e98cb9eb310fcbecfc9` (tree `e47a1af44326c6af6624aef21a3732393d7edcfd`). The test-only counterexample at `088dd4133abe801312d1833d44849055bf393161` failed the legacy re-entry witness. The matching candidate receipts report passing GUT and Player boot. Ordinary native headless and rendered starts both advanced the frontier and preserved six currency at generation six on cold reopen, retained the opening claim and admitted a separate run. The unadvanced control preserved six currency at generation five. Compare the counterexample and candidate on the integrated receipt path during the WP21 review. Preserve the held claim during Storage-01. [WP21 review inputs](WP21.md#wp21-current-acceptance)

| Evidence under local application data at `AGIAP-QA/R23/` | SHA-256 |
|---|---|
| `advanced-owner/source.json` | `45f6aedd871a3e45f25a7e26d0df19b4da8a796514d09e52275f71f7e716f078` |
| `advanced-owner-base-control/gut.xml` | `5cd8db924b25d8bfb968595b6881f21eed5a70585ac51161112891e1041564dd` |
| `advanced-owner/gut.xml` | `c9846a9d0471bf0164ee09b06a9e6d1752831d90cee06aedcffeefd39ffdb6c4` |
| `advanced-owner/native-summary.json` | `2494608b78d00854ed6d9af354bdebee29581a9f21a133b38d3c7dc1eb106614` |
| `advanced-owner/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |

<a id="substitute-codex-disposition"></a>

## Independent disposition (Codex, 2026-12-03)

**CHANGES REQUESTED — WP21-SO2.** The owner-authorized substitute Codex reviewer examined `dfe8b4b1344353e5a18c40fb21ef6eae00cb5f3b..3800295a6feb29f034663e98cb9eb310fcbecfc9`. Pinned Windows cold import and the exact 610-test inventory passed, including the candidate's fresh legacy refusal and its active and cold readbacks.

A failed legacy call to `RunAuthority.begin_ordinary_session(store)` leaves a prepared `ProfileOrdinarySession` on that authority. On the same open SQLite profile, the original opening-aware authority then commits its ownership claim and advances the frontier to tick one. A fresh legacy attempt correctly returns `false`. The previously prepared attempt retries `open()` and bypasses the new check in `ProfileOrdinarySession.prepare()`. It returns `true` and commits a second `/open` marker, taking the ledger from generation two to three while the genuine owner's claim remains present. After genuine settlement and cold reopen the profile has generation four instead of three. This affects the legacy retry contract and blocks integration of this checkpoint.

The opposing control overlaid one reviewer test on the archived candidate. It discovered all 611 expected tests and failed only that test, at the retry, unchanged-ledger and cold-generation assertions. An isolated composition added the exact WP23-O3 `ProfileStore` change from `0c86d11`. The same test was the only failure among five focused cases. It also reproduced a cold possible-exposure notice after the genuine owner settled, because the later unauthorized opening was still present. Codex as writer should make the ownership decision hold through legacy retries and ambiguous commit resolution. Retest fresh and previously staged legacy calls, the true owner's exact lost-acknowledgement retry, cold readback, separate run entry and the WP23 ordering interaction on the corrected tree. Signed discovery, durable suffix coverage and recovery retain their package gates.

| Reviewer evidence under `.qa-evidence/substitute-codex-2026-12-03/` | SHA-256 |
|---|---|
| `wp21-opening-review.gdpart` | `22403b6e4523c6a8bd5420480daee667ecc1782acac79ca35b81232ec9ea7231` |
| `wp21-opening-retry-control/gut.xml` | `74225056630d5935395d44229eb1f338a03c6f67aed41effa9f082e06a4d0ec3` |
| `wp21-opening-retry-control/gut.log` | `75f97878f69eeeec5ba26d73ab0dc1fcc1f659c7e20aa8c0f0dd9b9c282fcc9a` |
| `wp21-opening-retry-control/source.json` | `94dcb16eb945fa256c096ce007db2ebe1ff9d19a5b5ddc1b8cd4391a5bf2f31c` |
| `wp21-opening-composed-control/gut.xml` | `33c8ccd3136149d4099fc232a94ca3018960e32e5028db2d00c3bd0d73d74d3f` |
| `wp21-opening-composed-control/source.json` | `f917d32d5f806680631f502689879ca5921e33a9e2f9e251a222e13f4fd31bd0` |

The first control's focused invocation also discovered the rest of the unit suite. The independent inventory comparison confirmed that the only additional method was the reviewer control and that it was the only failure. The Git archive and generated import and profile state can be regenerated. Its failure logs and test inputs are retained above.

```text
Storage job closed 7f20a463fac14d9b82cd9877ca0c3b52 complete
```

<a id="wp21-so2-correction-handoff"></a>

## WP21-SO2 corrected candidate

**REVIEW REQUIRED.** Codex releases `0db6032628133fd6a6e41cd35b211d10aa0fa78c..2cb9d779882a2228708b15058e0b6203211e29e8` on `work/r24-wp21-opening-retry` to Antigravity/Gemini or the owner-assigned non-writing reviewer. It includes the original fence and a retry check on the composed WP23 opening-order store. The writer scope covers `ProfileOrdinarySession`, its existing solo opening tests and the underlying solo native entry fixture. [R24 source and composition](DEV-INTEGRATION-R24.md)

A prepared legacy opening rechecks the durable run claim immediately before committing. A held claim read can recover availability through the exact pending operation, then checks the original owner again. The opening-aware path still arbitrates with its committed claim and resolves a lost result by the original operation and digest. A valid legacy start without a competing claim still commits, recovers its exact receipt and settles.

On the composed base, control `9bad52dafc1376649c753f5b8b1ae4ade377695c` ran 619 tests. Only the independent retry regression failed, including the extra opening, generation and cold disclosure checks. The first fix `c1f2d28bfd15f2b0c8e69c20af8e779ed7aafd46` stopped that retry but incorrectly pre-read the legacy opening receipt even when the store was available. The existing ambiguous suspension and the added legacy lost-acknowledgement test detected the missed first write. The corrected candidate checks the claim first and consults the pending operation only when the claim read is unavailable.

Pinned Godot 4.7 import, **619/619 GUT with 31,933 assertions**, the 321-resource Windows Player audit and boot passed. The native advanced solo runs in both display modes retained the original owner after advancing to tick 121, refused fresh legacy entry, and cold reopened at generation six with six common currency. A separate fresh run admitted. The unadvanced control reopened at generation five and the same balance. These runs exercised normal preparation and solo play with a controlled frontier advance. The staged legacy retry and exact ambiguous receipts are covered by the SQLite-backed tests.

For re-review, repeat pinned import and GUT on the exact range and compare the reviewer test in `test_solo_opening_frontier.gd` across `9bad52d` and `2cb9d77`. Challenge fresh and staged legacy calls around the later frontier, the genuine owner's exact lost-acknowledgement retry, legacy first write and legacy exact retry without a competing claim, and the WP23 latest committed opening marker after cold reopen. Run the Dev `wp23_solo_entry_probe.tscn` with `advanced-owner` plus a fresh cold `read-solo`, and repeat without `advanced-owner`. Signed issuance, durable suffix and original-authority recovery retain their existing gates.

| File under `.qa-evidence/R24/` | SHA-256 |
|---|---|
| `so2-control/gut.xml` | `f089820c10fc192e41e9c4e5e3b05a3b56615b054aac09bae3d824985b567b7d` |
| `so2/gut.xml` | `aba3ecc4a7b001e3f98bdc8aad35f2f1e5465d5bf56b55e9c10d48c93b0b1c75` |
| `so2-corrected/gut.xml` | `1a7d00e3a00637995b74708fda43bdb02c3ca69cf3ad1190ff688f9b39df60dc` |
| `so2-corrected/player-manifest.txt` | `6338356ddd3ceba4329c51b5c051abd2b8e9ca407b883f0f21f4681d2180d759` |
| `so2-corrected/native/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `so2-corrected/native/advanced-owner/native-summary.json` | `7e6c0f2b5f78ee4a9334ff0e37adf074d9227a6a52a826606f33c11d409b6bee` |
| `so2-corrected/dispatch-source.json` | `33cfd68c71b5dfa22f7dcf05d5e53f9f4dcca0d29739a95e47407cb529a1db74` |

Keep the opening candidate and original reviewer evidence available. The opposing control and rejected first fix left their XML and log in the evidence folders above. The first corrected native invocation failed before launching an engine because the witness was invoked from the isolated checkout. Its standard console error and the successful root invocation identify the harness issue. These three job directories hold regenerable temporary data.

```text
Storage job closed 475fa1fc5c294408b10bd5c13fe426d9 complete
Storage job closed 6a12067bf8244b04b20fa0fcadaff77b complete
Storage job closed 4bc69d4b23404a638307e4406284c47a complete
```

<a id="independent-antigravity-disposition"></a>

## Independent disposition (Antigravity/Gemini, 2026-12-03)

**APPROVED FOR INTEGRATION (CLOSES WP21-SO2).** Antigravity/Gemini independently reviewed `0db6032628133fd6a6e41cd35b211d10aa0fa78c..2cb9d779882a2228708b15058e0b6203211e29e8` on `work/r24-wp21-opening-retry`.

- **Clean-archive verification (pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):** All writer SHA-256 digests under `.qa-evidence/R24/so2*` verified verbatim. Cold import passed; **619/619 GUT tests (0 failures, 0 errors)** passed, including the independent `WP21-SO2` retry regression on the composed WP23 opening-order store.
- **Independent adversarial probe (44/44 passed, 0 failed, 0 script/engine errors):** Verified that an unrelated `_pending_operation` refuses a staged legacy retry without clearing the pending operation, that opening-aware lost-acknowledgement commits recover cleanly on retry while fencing both previously staged and fresh legacy calls after frontier advancement (cold reopen `CLEAR` at generation 3), and that a valid legacy start without a competing claim still commits and recovers from an ambiguous write.
- **Native solo entry verification (`wp23_solo_entry_probe`):** Fresh `Windows Dev` dispatcher export passed all three arms (`advanced-headless`, `advanced-rendered`, `unadvanced-headless`) plus separate cold `read-solo` processes (`generation 6` advanced, `generation 5` unadvanced, `balance 6`, `clear=true`, separate fresh run admitted). Verified conflict-free composition with durable solo replay `fbd9619d` (`git merge-tree` tree `5ab4db76ae1617acd5838069699ea8db788c6016`).
- **Scoped limitations retained:** Signed discovery issuance, live purchase/reopen, and WP24 whole-run recovery retain their existing package gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/wp21-so2/` | SHA-256 |
|---|---|
| `gut.xml` | `8ec8843373e4ede5d101332b210e41641bd986918bb9197d59ad0d883d6341ad` |
| `probe_wp21_so2.gd` | `e0a6b32dd49a52fe87c7e8521c5ce8be1bad18959af8400a1bfca235f3d376a2` |
| `adversarial.log` | `e165e08b2a53e9dda8e7dad5518bd45ea341891536eab88949597f2e083467aa` |
| `native/summary.json` | `43cc2a25d15b2665ca56f2dd712cc23bc21fe9507ad41f972b5d13aa12e75d6b` |

The three earlier reviewer probe iterations failed on reviewer harness overrides/arguments and were superseded by the passing run above; their disposable scratch directories hold no unique evidence.

```text
Storage job closed 6e5fdbbe97184c29b8a88df50f25731d complete
Storage job closed 2a3e92e3fccc491db3eb41b9af658ec9 complete
Storage job closed 03580bba96a84dbfbdf6718f29047a8b complete
```
