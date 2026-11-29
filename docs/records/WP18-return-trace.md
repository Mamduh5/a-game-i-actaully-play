# WP18 native return trace verification

Codex claims the walk-return verdict in `tools/qualification/verify_wp25_native_passage.py`, its offline regression controls and this record on `dev` from `3d6209812d93fb350cc789c14afba0b9e9925470`. The four R9-approved two-process walk-return cases at `dfd3697` supply saved evidence. Challenge agreement between both peer reports and the authoritative trace, a changed route or clock, a copied actor HP claim and a missing resident. This is a verification-only change. NF-04 and the WP18 package gate remain open.

## Independent review handoff

**REVIEW REQUIRED.** Codex releases the verifier to Antigravity/Gemini. Review `ef04b1eadcbc0851b8e69476d29ceb1ed864b92c..84f681aec6e799b72971245a5de5543f4e5a32f2`. The normal two-peer walk-return command and its offline replay share the same check. Compare the two roles with the hashed host return record, the seed-2507 route centers and acknowledgments, tick sequence, actual resident and later spawn in the returned world, guest arrival position, host realm and spawn schedule.

The old verdict accepted two reports with all three waypoints zeroed, two empty HP reports, a repeated movement tick and an out-of-order acknowledgment. All four now fail against the same original Garden trace. The unmodified control passes both versions. The five Python regression tests also cover coherently edited and rehashed state, malformed bytes, absent evidence and the rendered capture requirement.

On the exact candidate, all eight archived native pairs passed replay (Silent Garden, Fractured Beyond, Inverted Archive and Hall of Echoes, each headless and rendered). The captures come from the independently approved `dfd3697` runs. This session replayed those observations offline. It produced no new native timing or performance measurement. The checker covers this one seeded walk-return witness; package-wide offscreen qualification, interrupted rescue and dense host timing remain open.

Run `python -B -m unittest discover -s tools/qualification -p test_wp18_return_trace.py -v`. For each directory under `.qa-evidence/WP18/dfd3697/<realm>-<mode>`, run `python -B tools/qualification/verify_wp25_native_passage.py --replay-return --realm <realm> <directory>` with `--rendered` for a rendered capture. Challenge an altered acknowledgment in both roles and the host trace with its digest recomputed, then an altered resident row with unchanged peer claims. The pinned live driver still combines the return check with session admission, passage and visibility verdicts.

Evidence under `.qa-evidence/WP18/return-trace-84f681a/` includes `unit.log`, eight replay outputs, the input hashes in `replays.json` and the old/new comparisons in `negative.json`. The 11-file `evidence.sha256` digest is `00fdf8c67eb3ed4beaa75d335cc9e8c3f20cd1a3f75063681e55385cd4740b7b`.

The revised checker also passed the eight previously captured R9 independent native pairs under `.qa-evidence/r9-review/wp18-realms/` and `wp18-beyond/`. The offline replay list `.qa-evidence/WP18/return-trace-84f681a/r9-replay/checks.json` has SHA-256 `0e8f6d7ea1af4cbed7390a7a738d65d75fd2dfbedd5f5970a27414670c75e336`. Independent review of the changed checker remains pending.
