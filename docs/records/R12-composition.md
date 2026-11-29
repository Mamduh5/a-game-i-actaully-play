# R12 candidate compatibility check

Codex composed the nine exact R12 review candidates on a detached worktree at `.qa-evidence/R12-writer/composition-worktree`. The verified commit is `5fa6837660e98f5f57cbaec7fc82abaead63491e` with tree `5e872dc01aafa36d7d4a93b4ab6d94aedcff0007` and starting `dev` commit `9a683f4d9644afb751e67b80bd80bdde7abd002c`. The WP23 local identity candidate is already in that base's ancestry. The [R12 review queue](../IMPLEMENTATION_PLAN.md#r12-review-queue) assigns each checkpoint to Antigravity/Gemini at its individual commit and range. Compatibility evidence leaves those review assignments pending.

The only manual source merge was at `09064eab3bd0e9d078db6e63a61264ac253a2746`. It retained both adjacent `CombatKernel.Posting` fields, `glacial_position` and `cinder_offer`. Other source merges used Git's clean result. The worktree is available for comparison during later integration.

## Writer verification

- The exact archive passed pinned Godot `4.7.stable.official.5b4e0cb0f` cold import, **478/478 GUT** with 21,081 assertions, the 281-file Windows Player pack exclusion audit, and an isolated boot. All runtime checks ran serially with isolated profiles and `GODOT_MCP_RUNTIME=off`.
- Three Windows Dev exports repeated their individual headless receipts byte for byte. Glacial Impact dealt one 3 HP collision hit at 61. Cinder Transfer delivered the receiver's one 3.5 HP Burn tick at 121. Rank-three Sharpsight landed its second Bow shot at 72 with the same launch heading and HP result as its individual candidate.
- Reproduce from `git archive 5fa6837660e98f5f57cbaec7fc82abaead63491e` using `tools/import_project.ps1` and `tools/run_gut.ps1` on the pinned Windows toolchain. Export and audit Windows Player with the existing forbidden patterns for Dev fixtures, GUT, MCP, tools and documentation. Use the Windows Dev entries and `creature`, `clear` and `adaptive` arms in the three linked individual handoffs.
- This detached tree supplies compatibility evidence for the initial candidate set. Check the independently reviewed ranges and repeat applicable integration verification before merging into `dev`. Dense shared-host timing, separate native seats for the content fixtures and full-content readiness remain open.

| File under `.qa-evidence/R12-writer/composition-5fa6837/` | SHA-256 |
|---|---|
| `gut.xml` | `3d90bbbc635fe80e918170db5f473d570a860f7fb3f0bea4d007038693774a58` |
| `player-manifest.txt` | `c4564a11cf3e20f6d344ad4bbec2d06ac1b6699703fc39845f37f7422e49c206` |
| `glacial-creature/receipt.json` | `9a36b33f15700bd091adba6446827674605964d6ca0c1d16de8bec7df5ddb927` |
| `cinder-clear/receipt.json` | `6600446c41530cb632afdc294f47d3a90376162c1e0ba40fd69ace356dbca053` |
| `sharpsight-adaptive/receipt.json` | `89dafbd00791466993f063ae1dc9eeda05b5019bbde8099b314c946e22823c47` |

[Glacial Impact](C07-glacial-creature.md#r12-review-handoff) · [Cinder Transfer](C07-cinder-transfer.md#r12-review-handoff) · [Adaptive Prediction](C08-adaptive-prediction.md#r12-review-handoff)
