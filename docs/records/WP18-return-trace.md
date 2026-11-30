# WP18 native return trace verification

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `ef04b1eadcbc0851b8e69476d29ceb1ed864b92c`, tested head `84f681aec6e799b72971245a5de5543f4e5a32f2`.

WP18's acceptance and [QAS offscreen evidence](../QAS.md#qas-offscreen) require authoritative health and state at return. The fixture independently requires the re-entered guest to be living. The changed checker is shared by the live native driver and offline replay. All five candidate unit cases and 16 archived two-peer runs replayed successfully (four realms in headless and rendered modes, from both the original writer and R9 independent evidence sets). Independent copied-trace controls rejected a missing resident, a wrong entry position and a digest mismatch.

- **WP18-TR1 (High, evidence integrity).** The exact verifier returned exit 0 and `passed: true` after the authoritative guest row's HP was changed from `"20"` to `"0"` while preserving its arrival pose and updating the report's digest to the modified bytes. The verifier compares resident health but only the guest's realm and position. This contradicts the fixture's successful living return. Require the recorded guest state to corroborate the living return and add a rehashed-state negative control.
- **WP18-TR2 (Medium, rendered evidence).** A zero-byte `guest-scope/overworld-return.png` also returned exit 0 in rendered replay. Require a valid, decodable capture and exercise the corrupt-capture control. Visual inspection remains a separate evidence requirement.

Run the reviewer-owned `python -B .qa-evidence/temporary-codex-review-2026-11-30/wp18_return_review.py` in a fresh evidence directory. The review retained source file hashes for each original replay and never altered those inputs. See the reviewer evidence manifest below. This finding holds `84f681a` as a verifier checkpoint. The original R9 native dispositions stand. NF-04 and the WP18 package gate remain open.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#wp18-return-trace-verifier)

## WP18-TR1 and WP18-TR2 correction

**REVIEW REQUIRED.** Codex released `f51dad86a2400e4abb91a8ceec976a70c2e3ba58..76cef4957723a0a5b4977537171fe4fc68e614bc` on `work/wp18-return-verifier-correction` for independent review. The saved guest row now corroborates the original life and health along with the realm and entry position. Rendered replay requires a complete PNG decode with the approved ImageMagick 7.1.2-36. Headless replay keeps its original evidence requirements.

Six Python unit cases passed, including a rehashed zero-HP guest and zero-byte, truncated-header and truncated-tail PNG captures. All 16 writer and R9 native run records passed across four realms and two render modes. All five independent copied-trace or capture controls refused. The runner read the original logs and captures in place and recorded their hashes.

Run `python -B -m unittest discover -s tools/qualification -p test_wp18_return_trace.py -v`, then apply `verify_wp25_native_passage.py <evidence-dir> --replay-return --realm <realm>` with the original mode flag on the 21 inputs recorded in `replay.json`. The three-file manifest at `.qa-evidence/WP18/return-verifier-76cef49/` hashes to `7d9e80cae78a070b74923bf4ce97b1d31e297c917af5b6a07e07b8d27a296c31`. The replay receipt hashes to `ba67a9ca902d4bd119b0c79bc5bc32c5eaebe3dd888b55480ad5ff91ac5da88f`.

This verifies the corrected checker on archived native inputs. Independent disposition, authored-world replay, visual evidence and NF-04 retain their existing requirements.

Codex claims the walk-return verdict in `tools/qualification/verify_wp25_native_passage.py`, its offline regression controls and this record on `dev` from `3d6209812d93fb350cc789c14afba0b9e9925470`. The four R9-approved two-process walk-return cases at `dfd3697` supply saved evidence. Challenge agreement between both peer reports and the authoritative trace, a changed route or clock, a copied actor HP claim and a missing resident. This is a verification-only change. NF-04 and the WP18 package gate remain open.

## Independent review handoff

**Writer verification complete.** Codex originally released the verifier to Antigravity/Gemini. Review `ef04b1eadcbc0851b8e69476d29ceb1ed864b92c..84f681aec6e799b72971245a5de5543f4e5a32f2`. The normal two-peer walk-return command and its offline replay share the same check. Compare the two roles with the hashed host return record, the seed-2507 route centers and acknowledgments, tick sequence, actual resident and later spawn in the returned world, guest arrival position, host realm and spawn schedule.

The old verdict accepted two reports with all three waypoints zeroed, two empty HP reports, a repeated movement tick and an out-of-order acknowledgment. All four now fail against the same original Garden trace. The unmodified control passes both versions. The five Python regression tests also cover coherently edited and rehashed state, malformed bytes, absent evidence and the rendered capture requirement.

On the exact candidate, all eight archived native pairs passed replay (Silent Garden, Fractured Beyond, Inverted Archive and Hall of Echoes, each headless and rendered). The captures come from the independently approved `dfd3697` runs. This session replayed those observations offline. It produced no new native timing or performance measurement. The checker covers this one seeded walk-return witness; package-wide offscreen qualification, interrupted rescue and dense host timing remain open.

Run `python -B -m unittest discover -s tools/qualification -p test_wp18_return_trace.py -v`. For each directory under `.qa-evidence/WP18/dfd3697/<realm>-<mode>`, run `python -B tools/qualification/verify_wp25_native_passage.py --replay-return --realm <realm> <directory>` with `--rendered` for a rendered capture. Challenge an altered acknowledgment in both roles and the host trace with its digest recomputed, then an altered resident row with unchanged peer claims. The pinned live driver still combines the return check with session admission, passage and visibility verdicts.

Evidence under `.qa-evidence/WP18/return-trace-84f681a/` includes `unit.log`, eight replay outputs, the input hashes in `replays.json` and the old/new comparisons in `negative.json`. The 11-file `evidence.sha256` digest is `00fdf8c67eb3ed4beaa75d335cc9e8c3f20cd1a3f75063681e55385cd4740b7b`.

The revised checker also passed the eight previously captured R9 independent native pairs under `.qa-evidence/r9-review/wp18-realms/` and `wp18-beyond/`. The offline replay list `.qa-evidence/WP18/return-trace-84f681a/r9-replay/checks.json` has SHA-256 `0e8f6d7ea1af4cbed7390a7a738d65d75fd2dfbedd5f5970a27414670c75e336`. WP18-TR1 and WP18-TR2 require correction and independent retest of the changed checker. [Disposition](#independent-disposition-2026-11-30)

<a id="temporary-codex-r17-disposition"></a>

## Temporary Codex R17 disposition

**INTEGRATED.** The approved correction is on local `dev` through `43fdb5f` with the native rescue mode checks retained. [Combined replay and native regressions](DEV-INTEGRATION-R17-R18.md#approved-branch-integration)

**APPROVED**, temporary independent Codex reviewer, 2026-11-30. Tested `f51dad86a2400e4abb91a8ceec976a70c2e3ba58` → `76cef4957723a0a5b4977537171fe4fc68e614bc`. Living guest corroboration and complete PNG decoding verified on the saved native runs. [Independent evidence and scope](R17-R18-independent-review.md#return)
