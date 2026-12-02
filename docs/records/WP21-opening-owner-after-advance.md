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
