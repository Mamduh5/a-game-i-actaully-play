# WP18 Offline audit of paired load evidence

## Writer claim

**VERIFIED.** Codex implemented the offline `tools/qualification/audit_wp18_paired_load.py` on `dev`. It reads the paired-load CSV, compares each closed authority trace with the supplied expanded-load reference and recomputes the timing statistics from the original step samples. This is a reporting tool under the ordinary-risk disposition. Performance findings and WP18 qualification retain their existing review. [Expanded-load reference](WP18-expanded-load.md) · [Prior paired comparison](WP18-spatial-query-mask.md)

## Evidence and repeat

Run `python -B tools/qualification/audit_wp18_paired_load.py <paired-evidence-directory> <expanded-load-conditions.json>`. The archive must retain each run's `trace.json` and `timing.json` below `runs/`, with its `paired.csv` and `environment.json` at the root. The audit checks each run against the saved authority reference, verifies the published nearest-rank statistics and matches the comparison and same-binary repetitions.

The two earlier WP18 experiments each had all 32 saved runs verified offline. Median paired p95 deltas were +530 and −1300.5 microseconds. Median absolute same-binary deltas were 1889.5 and 970.5 microseconds respectively. Both experiments retain their recorded closed disposition. The synthetic controls rejected a changed p95, an incomplete pair, a duplicate row, an altered authority trace, a different workload reference and a malformed step sample.

| Evidence under `.qa-evidence/R21/paired-load-audit/` | SHA-256 |
|---|---|
| `sight-order.json` | `7cab6372441d1b0c401efbefba09818490155cb0dfb93e42f3b8d149a9e6ecbe` |
| `spatial-query-mask.json` | `635961b2e0efbf12949e2befc844431089d1ed52bc632dbe905959d8672a6a56` |
| `negative-controls.json` | `81ebb0c2098a18bcc2fb5c4b4c91c5cb8e0713de6345926178733f9a70368a32` |
