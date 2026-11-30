# GUT script discovery failure

## Independent disposition (2026-11-30)

**APPROVED** · temporary Codex reviewer · base `fcae6776d5a70b318e517e6e014759a42fda48ef`, tested head `24053b6415249ac05e56a26bd8cf436ec42a8f1c`.

The [WP01 harness check](../IMPLEMENTATION_PLAN.md#wp01) requires a nonempty suite and propagated failure. The exact wrapper streams both engine outputs through one diagnostic check and preserves the separate intentional-failure probe. On pinned Godot 4.7, the historical broken source `6be7f1fd8bb90736a346e90a03e82ff942905029` reported 486 passing cases with a missing script. The base wrapper exited 0. The candidate exited 5 in both the log and console modes. An independent script with a typed assignment error inside a test reproduced the false pass on the base at 489 reported cases and was rejected at exit 5 by the candidate. A cold archive of the exact candidate completed all 489 cases, and the deliberate assertion probe recorded one failure and the expected probe success. See `wp01-gut/commands.txt` and the per-arm XML and logs.

This disposition covers the script-load correction already present on `dev`. Existing WP01 and downstream dispositions retain their original scope. Compare declared test methods with the JUnit inventory in subsequent candidate reviews.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp01-gut-script-load-qualification)

**Integration.** The checkpoint was present on dev at `22c6b50429cd9fc55e29738a10e34ea9745fdb32`, with its integrated regression and source mapping recorded below. [Integration checks](DEV-INTEGRATION-R13-R16.md#integrated-regression)

**Writer verification complete.** Codex wrote the verification wrapper change at `fcae6776d5a70b318e517e6e014759a42fda48ef..24053b6415249ac05e56a26bd8cf436ec42a8f1c` on `dev`. The original handoff assigned this correction to Antigravity/Gemini. The approved WP01 foundation and downstream package dispositions stand.

## Reproduction and acceptance

Use the pinned Godot 4.7 console binary, isolated profiles and `GODOT_MCP_RUNTIME=off`. Cold-import an archive of `6be7f1fd8bb90736a346e90a03e82ff942905029` from `work/c08-battle-tempo`. Its intentionally retained historical test script refers to an unavailable constant. Run the base and candidate copies of `tools/run_gut.ps1` against that imported project, supplying `-Project` and a fresh `-JUnit`. Repeat the corrected wrapper with and without `-Log`. Use `-Probe` for the existing intentional assertion failure.

| Case | Observed verdict |
|---|---|
| Original wrapper with broken test script | Godot reported the parse error. GUT skipped the script, ran 486 other tests and reported zero failures. Wrapper exited 0. |
| Corrected wrapper, log file | Same engine diagnostic and 486 tests. Wrapper exited 5. |
| Corrected wrapper, console output | Same diagnostic and exit 5. |
| Existing deliberate failure probe | GUT exited 1, JUnit recorded one failing test and the wrapper returned probe success. |
| Corrected script archive `e900cf31e853ee876929b4fd6c8b112343afe9a0` | All 490 tests ran, including four Battle Tempo tests. Wrapper exited 0. |

The matcher checks Godot script load and compilation diagnostics. Expected SQLite fault-injection output remains compatible with the full suite. The regular suite also returns failure if JUnit records failures despite a successful underlying process exit. Challenge both output paths and a clean suite. Native Player exports contain neither wrapper.

Seven log and JUnit files are covered by `.qa-evidence/WP01/gut-load-6be7f1f/evidence.sha256`, SHA-256 `dc651a92882fd7addecca3aec04528983d9f75f51d513efe2b1d4e3b7de300ea`. The original false success is in `.qa-evidence/C08/tempo-6be7f1f-r14/gut-command.log` and `gut.log`. Positive-run evidence is under `.qa-evidence/C08/tempo-e900cf3-r14/`.

## Candidate discovery audit

The writer compared every top-level `test_*` function in the exact Git revision's `tests/unit/test_*.gd` files against the archived JUnit suite, method and status and scanned the matching Godot log for the observed discovery diagnostics. All **14 pending gameplay candidates with a GUT run** matched their declared test inventory exactly. Each case passed, with no omitted, extra or duplicate executions. These were the ten applicable R13 candidates and four R14 gameplay candidates. WP18's Python trace verifier and the GUT wrapper have their own verification paths. The deliberately broken `6be7f1f` archive independently yielded the four missing Battle Tempo test names and the script-load diagnostics.

The per-candidate source IDs, counts, JUnit/log digests and negative comparison are in `.qa-evidence/WP01/gut-discovery-audit/audit.json`, SHA-256 `ff655ca9c61b0ba9b13b9aa497ccc2301daf459f1bdf1fd223f53f1baff87b7d`. Run `python -B .qa-evidence/WP01/gut-discovery-audit/audit.py` against this review queue to repeat the local audit. The original audit preserved the assignment status at the time of capture.

The R14 supplement matched every declared test to its run on the Architect (488/488), guest socket (489/489), cross-package combat (509/509) and combined hero (493/493) revisions. Each comparison found zero missing, extra, nonpassing or diagnostic entries. The two new individual candidates extend the fourteen earlier checked gameplay candidates to sixteen. The exact source IDs, file digests and counts are in `.qa-evidence/WP01/gut-discovery-audit/r14-supplement.json`, SHA-256 `162df3f453ee2622c5333f1eea851d5a604270970f2bc0d2fe8a0171ee1ffad6`.

The publication source (488/488) and its combined guest socket rehearsal (491/491) also matched every declared test. The exact revisions and log digests are in `.qa-evidence/WP01/gut-discovery-audit/r14-identity.json`, SHA-256 `fe8e619d753ae2e7ffc28bf647563b29506bf56a6154f9493d0cf6ce79534014`.
