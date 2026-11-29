# WP18 Dense full-step timing and combat scheduling

## Dense phase capture

Codex profiled exact `dev` `248cdc62c0ceec1bfae014e33215672208d6b6b8` in an uncontested Godot window. Two Windows Dev builds used pinned 4.7 stable `5b4e0cb0f`, isolated profiles, MCP off, seed 18061, 54 bodies in three active realms and 120 full steps. The first used the exact source. The disposable instrumented build measured stages inside each step and added the same fixture's three-pane rendering for the rendered arm. The host was an i5-12400F with an RTX 3060 and Windows build 26200. All 23 runs, including three warmups, reproduced the approved `trace.json` SHA-256 `c862244bf06de589712aa71df3a93c89a85e0b933206c853c13cb7668cb23cce`.

- The two arms of the uninstrumented same-binary comparison had median run p95s of **19.553 ms** and **18.800 ms**. All 12 runs exceeded the 16.667 ms step budget at p95. The worst individual step was **33.005 ms**.
- Post-decision combat resolution was the largest measured phase in all 24 slowest ticks in each profiled mode. Its median share was **56.5% headless / 57.1% rendered**. Committed strike release took **39.4% / 37.6%** respectively. The separate decision phase also reached a 12.7 ms headless p95 across all sampled ticks. Phase percentiles describe different ticks.
- The rendered capture shows the three active realm panes and the fixture actor clusters. This is a controlled solo authority workload. Full peer load, authored loadouts and the NF-04 equivalence gate remain open.

Reproduce by exporting `res://dev/fixtures/wp18_world_probe.tscn` as the Windows Dev entry from the exact archive. Use the retained `instrumentation.py` only in a disposable copy before building the second executable. Run `bench.py <evidence-directory>` with `native/World.console.exe` and `instrumented/World.console.exe`, each with its PCK and SQLite DLL. The harness uses fixed-60 headless steps and a 960×540 Compatibility window for the rendered phase arm.

Evidence is under `.qa-evidence/WP18/dense-phase-248cdc6/`. The 72-file manifest hashes to `a9a46d23f9d1322f25d0e94b5814f8c526d7c19bc3f7ff27116ee1c92f9ba1de`. The stage summary `summary.json` hashes to `0bf84ed2a3075774aced20c17c2e7196d28199ed8f8d209ce47a856011c6d685`.

## Scheduling experiment writer claim

**EXPERIMENT CLOSED.** Codex measured `work/wp18-root-preview` `4d5efc5..ae237089e5c237de0190f088bb2d9ede0b5fbc8a`. The patch omitted origin copies and sorting when the caller only requested the due instant. Actual resolution retained the canonical wave. The focused checks covered incomplete previews, earlier and tied contacts and an unresolved order. Cold import, **489/489 GUT** and the **281-file** Player audit and isolated boot passed. The candidate repeated the approved dense trace and matched the standard headless, full-view and switched-view traces.

The candidate improved p95 in one of six interleaved base/candidate pairs. The median paired p95 change was **1.171 ms slower** and the same-binary median absolute difference was **0.995 ms**. The scheduler experiment was set aside. The approved implementation remains the runtime baseline.

Repeat via `bench.py <evidence-directory>` under `.qa-evidence/WP18/root-preview-ae23708/`. It uses the uninstrumented `248cdc6` export above and the exact candidate's `dev/RootPreview.console.exe`. The 72-file manifest hashes to `1a1207a115178aa8f48bdac7b66fd9f2ae9bbbbd848f83ccc35f4e279b71fe62`. `summary.json` hashes to `12594b4f84a4e19574167d65b0281f28d5ef232b57959dba0d17c5d9698f8728`.

Next, split the measured combat cost between root admission, wave posting and publication before choosing a production optimization. Full-load host and guest qualification and event-advance equivalence remain open. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [Offscreen equivalence](../QAS.md#qas-offscreen)
