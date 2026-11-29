# WP18 Dense full-step timing and combat scheduling

## Dense phase capture

Codex profiled exact `dev` `248cdc62c0ceec1bfae014e33215672208d6b6b8` in an uncontested Godot window. Two Windows Dev builds used pinned 4.7 stable `5b4e0cb0f`, isolated profiles, MCP off, seed 18061, 54 bodies in three active realms and 120 full steps. The first used the exact source. The disposable instrumented build measured stages inside each step and added the same fixture's three-pane rendering for the rendered arm. The host was an i5-12400F with an RTX 3060 and Windows build 26200. All 23 runs, including three warmups, reproduced the approved `trace.json` SHA-256 `c862244bf06de589712aa71df3a93c89a85e0b933206c853c13cb7668cb23cce`.

- The two arms of the uninstrumented same-binary comparison had median run p95s of **19.553 ms** and **18.800 ms**. All 12 runs exceeded the 16.667 ms step budget at p95. The worst individual step was **33.005 ms**.
- Post-decision combat resolution was the largest measured phase in all 24 slowest ticks in each profiled mode. Its median share was **56.5% headless / 57.1% rendered**. Committed strike release took **39.4% / 37.6%** respectively. The separate decision phase also reached a 12.7 ms headless p95 across all sampled ticks. Phase percentiles describe different ticks.
- The rendered capture shows the three active realm panes and the fixture actor clusters. This is a controlled solo authority workload. Full peer load, authored loadouts and the NF-04 equivalence gate remain open.

Reproduce by exporting `res://dev/fixtures/wp18_world_probe.tscn` as the Windows Dev entry from the exact archive. Use the retained `instrumentation.py` only in a disposable copy before building the second executable. Run `bench.py <evidence-directory>` with `native/World.console.exe` and `instrumented/World.console.exe`, each with its PCK and SQLite DLL. The harness uses fixed-60 headless steps and a 960×540 Compatibility window for the rendered phase arm.

Evidence is under `.qa-evidence/WP18/dense-phase-248cdc6/`. The 72-file manifest hashes to `a9a46d23f9d1322f25d0e94b5814f8c526d7c19bc3f7ff27116ee1c92f9ba1de`. The stage summary `summary.json` hashes to `0bf84ed2a3075774aced20c17c2e7196d28199ed8f8d209ce47a856011c6d685`.

## Scheduling experiment writer claim

**IN PROGRESS.** Codex owns a disposable earliest-due inspection experiment for WP18 on `work/wp18-root-preview`. The scope is `CombatRootQueue`, the timing reader in `CombatKernel` and the exact-order regressions. Keep the full canonical wave at actual resolution and preserve refusal on an uncertifiable wave. Measure the exact candidate against the uninstrumented control, with no change to the scheduler's authority or eligibility boundaries. Antigravity/Gemini independently reviews any retained production change. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [Numeric and causal verification](../QAS.md#qas-offscreen)
