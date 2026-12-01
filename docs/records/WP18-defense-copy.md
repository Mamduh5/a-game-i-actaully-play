# WP18 Defense allocations during target copies

## Writer claim

**IN PROGRESS.** Codex owns `src/combat/combatant_state.gd` and the focused defense copy test in `tests/unit/test_combat_kernel.gd` on `work/r21-wp18-defense-copy`, from `5a63d98ce212ee74d8beb7f364bc56f90087753c`. Construct the two detached defenses from their source values and avoid allocating default defenses and quantities which the copy immediately replaces. Preserve the default actor, mutable defense isolation, authority publication and the WP04 numeric representation.

Antigravity/Gemini or the assigned non-writing reviewer reviews any adopted candidate. The writer will run the pinned GUT, combat and paired native checks after the shared runtime is free. Keep the current R20 candidate refs fixed. [Measured target copies](WP18-expanded-load.md#simulation-phase-profile) · [WP09 authority checks](WP09.md) · [WP18 capacity](../QAS.md#qas-offscreen)

## Candidate and verification

**IMPLEMENTED — VERIFICATION PENDING.** `97e49a59a5ce704116ff09f6c2ee340212ab26b3` changes only the claimed source and the focused GUT regression. Static inspection and `git diff --check` passed. By construction an actor copy creates two mutable defense records from the stored amounts. The old path created four defense records and initialized six default amounts twice before replacing them. The fresh actor still starts with neutral defenses.

Cold-import the exact archive with Godot 4.7 and isolated profiles. Run the full GUT inventory and `test_actor_snapshots_preserve_defense_values_in_detached_records`. The test changes the supplied actor and a returned snapshot and checks that the authoritative physical and magical defenses keep their original values. Repeat the WP09 causal witness, the Windows Player exclusion and boot checks, and the paired WP18 expanded load with the same fixture overlaid on each baseline. Require identical authority traces before comparing timing against same-binary controls. No runtime or timing claim has been made for this candidate.
