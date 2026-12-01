# WP18 Exact-grid debit reuse

## Writer claim

**EXPERIMENT CLOSED.** Codex tested `src/quantities/quantity_rate_cursor.gd` and its focused GUT coverage in `tests/unit/test_quantity.gd` on `work/r21-wp18-exact-rate-debit` from `5a63d98ce212ee74d8beb7f364bc56f90087753c`. For a rate proven exactly representable on its native grid, the experiment reused the constant debit after the cumulative projection succeeded. It preserved wide projection, fractional round-to-even, cursor lifetimes and the versioned snapshot. [Hit-drafting profile](WP18-expanded-load.md#simulation-phase-profile) · [Numeric contract](../TDS.md#tds-quantities) · [Prior dense experiments](WP18-dense-resolution.md)

## Candidate and verification

`35975ef2658c3bc6a436a409bd929d8019ed0cd4` computes a reusable debit when the existing native operands give a zero remainder on the cursor grid. It calculates and stores the cumulative projection and advances only after a successful result. Copies carry the derived debit. Restore recomputes it from the saved operands and validates the saved cumulative amount.

Static checks passed. A Python Fraction control used 36 aligned operand pairs and compared 220 exact deltas, including 67 beyond the native projection cutoff. The 18 fractional calculations checked the half-grid bound for subtracting neighboring rounded projections. `.qa-evidence/R21/exact-grid-debit/aligned-debit-model.json` hashes to `d94a0533a7226e79a9e70ee5afa58529e87b19bcfa1d63db4653f3cb6503e8ea`.

Pinned import, 579/579 GUT tests with 28,851 assertions, the 309-file Player audit and boot passed. The new regression verified copy and restore across the wide projection boundary. Native WP04 matched 101 amount pairs, 432 ledger vectors, 100,000 workload events and the rendered mixed-layer suite with 4,320 attributed postings. The three WP09 frame budgets reproduced the original 99-hit trace. All 32 expanded-load runs and the earlier quiet, rendered switch and 54-body dense controls matched their authority traces.

## Experiment decision

The candidate was faster in two of six paired dense headless comparisons. The median paired p95 change was +0.412 ms and the median absolute same-binary change was 1.636 ms. Retain the current debit path on `dev`. Keep the candidate and the evidence as an isolated result. Dense capacity, NF-04 and the authored-world gate remain open.

Repeat `python -X utf8 -B .qa-evidence/R22-integration/check_wp18_allocations.py r21-exact-rate-debit` with fresh output. The 150-file `.qa-evidence/R22-integration/r21-exact-rate-debit/writer-evidence.sha256` hashes to `f5e12fae48cc41b3648888b1bd63457458baf1c8db3c21c82b92a0007bb4fbb8`. `paired.csv` hashes to `cf93945aa66c5b9abc075ef7ea567b7296374726d14a5bf0b20b3380c293ee15` and `timing-audit.json` to `44c4d9b691c4f496db194dcfc88ba73d550a2a6466114cc9e4872617db287f66`.
