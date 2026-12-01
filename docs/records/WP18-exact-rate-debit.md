# WP18 Exact-grid debit reuse

## Writer claim

**IN PROGRESS.** Codex owns `src/quantities/quantity_rate_cursor.gd` and its focused GUT coverage in `tests/unit/test_quantity.gd` on `work/r21-wp18-exact-rate-debit` from `5a63d98ce212ee74d8beb7f364bc56f90087753c`. For a rate proven exactly representable on the live cursor's native grid, reuse that constant debit after the existing cumulative projection succeeds. Preserve wide projection, fractional round-to-even, cursor lifetimes and the versioned snapshot. This is an isolated experiment selectable independently of the defense copy candidate. Native checks wait for the active review's runtime window. [Hit-drafting profile](WP18-expanded-load.md#simulation-phase-profile) · [Numeric contract](../TDS.md#tds-quantities) · [Prior dense experiments](WP18-dense-resolution.md)
