# WP18 Defense allocations during target copies

**Current disposition.** The finish-first directive parks this optimization and its separate review assignment. The candidate and original timings remain evidence for WP37. WP18 closure uses the integrated full-step baseline. [Functional closure handoff](WP18.md#wp18-functional-closure)

## Writer claim

**RELEASED FOR REVIEW.** Codex owned `src/combat/combatant_state.gd` and the focused defense copy test in `tests/unit/test_combat_kernel.gd` on `work/r21-wp18-defense-copy`, from `5a63d98ce212ee74d8beb7f364bc56f90087753c`. The copy constructs two detached defenses from their source values and avoids allocating defaults that would be replaced. Default actors, mutable defense isolation, authority publication and the WP04 numeric representation are preserved.

Antigravity/Gemini reviews the proposed adoption. [Measured target copies](WP18-expanded-load.md#simulation-phase-profile) · [WP09 authority checks](WP09.md) · [WP18 capacity](../QAS.md#qas-offscreen)

## Candidate and verification

`97e49a59a5ce704116ff09f6c2ee340212ab26b3` changes the claimed source and adds `test_actor_snapshots_preserve_defense_values_in_detached_records`. The test mutates the supplied actor and a returned snapshot and checks both defenses on the authoritative actor. Pinned cold import, 579/579 GUT with 28,825 assertions, the 309-file Player audit and isolated boot passed. Headless and both rendered WP09 budgets reproduced 99 hits and trace `e7817cb5bc1fbac22d27b8ca9f4b0ef7131e39ef795cc7d123c5d756bb003924`. The prior WP18 quiet, rendered realm switch and 54-body dense traces also matched.

## Independent review handoff

**REVIEW REQUIRED.** Review `5a63d98ce212ee74d8beb7f364bc56f90087753c..97e49a59a5ce704116ff09f6c2ee340212ab26b3`. All 32 expanded-load runs matched the approved authority traces. The dense headless candidate was faster in all six alternating comparison pairs, with a median paired p95 change of −2.394 ms. Same-binary controls had a median absolute shift of 0.342 ms and one 5.094 ms shift. Candidate median run p95 remained 24.534 ms, above the 60 Hz budget. These runs support independent review of the copying change. Dense capacity, NF-04 and authored-world qualification remain open.

Repeat `python -X utf8 -B .qa-evidence/R22-integration/check_wp18_allocations.py r21-defense-copy` with fresh output and an idle runtime. It uses the reviewed expanded-load fixture over the same production baseline and checks authority before reading timings. Challenge reference independence on both defenses and compare interleaved same-binary noise. The 130-file manifest under `.qa-evidence/R22-integration/r21-defense-copy/` hashes to `a0d1f8f9160ca3ca092e597d043ea4e8f28a77efe9bb4a92b005aed893dae5e7`. `paired.csv` hashes to `7b7d00fb5773139a7d618b0cdf384522b66142e57f76264eee85ca7220ba93dc` and `timing-audit.json` to `d7557cb0706719b82d139911a1d280f5af9ec185734227083d8398c65835eec3`.
