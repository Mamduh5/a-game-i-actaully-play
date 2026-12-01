# WP18 Exact-grid debit reuse

## Writer claim

**IN PROGRESS.** Codex owns `src/quantities/quantity_rate_cursor.gd` and its focused GUT coverage in `tests/unit/test_quantity.gd` on `work/r21-wp18-exact-rate-debit` from `5a63d98ce212ee74d8beb7f364bc56f90087753c`. For a rate proven exactly representable on the live cursor's native grid, reuse that constant debit after the existing cumulative projection succeeds. Preserve wide projection, fractional round-to-even, cursor lifetimes and the versioned snapshot. This is an isolated experiment selectable independently of the defense copy candidate. Native checks wait for the active review's runtime window. [Hit-drafting profile](WP18-expanded-load.md#simulation-phase-profile) · [Numeric contract](../TDS.md#tds-quantities) · [Prior dense experiments](WP18-dense-resolution.md)

## Candidate and verification

**IMPLEMENTED — VERIFICATION PENDING.** `35975ef2658c3bc6a436a409bd929d8019ed0cd4` computes a reusable debit when the existing native operands give a zero remainder on the cursor grid. It still calculates and stores the cumulative projection and advances only after a successful result. Copies carry the derived debit. Restore recomputes it from the existing saved operands and validates the saved cumulative amount.

Static checks passed. A Python Fraction control used 36 aligned operand pairs and compared 220 exact deltas, including 67 beyond the native projection cutoff. The 18 fractional calculations checked the half-grid bound for the path that continues to subtract neighboring rounded projections. `.qa-evidence/R21/exact-grid-debit/aligned-debit-model.json` hashes to `d94a0533a7226e79a9e70ee5afa58529e87b19bcfa1d63db4653f3cb6503e8ea`. This checks the algebra at the grid boundary. Godot execution remains pending.

Cold-import and run GUT from the exact candidate. The new case copies and restores a live stream before its cumulative product crosses int64, then verifies the next posted debit, total, phase and encoded snapshot. Repeat the WP04 amount, ledger, representative workload and mixed-layer checks. Run the WP09 causal fixture and paired expanded-load timings with identical authority traces before considering adoption.
