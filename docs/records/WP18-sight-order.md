# WP18 Enemy sight query order

## Writer claim

**EXPERIMENT CLOSED.** Codex tested `71fa88b11ce95d026a397d1efedd6d14a682dd30..4e57e8e2e43d38eb94d95f7966af028db1860086` on `work/r20-wp18-sight-order`. The variant tests the preferred target's exact ray first and retains the established visible fallback when screened. The paired timing supports retaining current sensing on `dev`. [Phase profile](WP18-expanded-load.md#simulation-phase-profile)

## Verification and decision

Pinned Godot 4.7 cold import, **580/580 GUT** with 28,822 assertions, the 309-resource Windows Player exclusion audit and isolated boot passed. The added cases check an equal-distance fallback, total cover and a Hunter's visible-player priority. The two exact sources used the same [expanded-load fixture](WP18-expanded-load.md#expanded-load-review-handoff). All 32 runs reproduced the matching quiet or dense authority trace. The earlier headless, rendered switch and 54-body WorldActivity traces also matched.

Six paired dense headless runs alternated order and interleaved six same-binary pairs. Median run tick p95 was 26.223 ms on the base and 26.861 ms on the variant. The variant was faster in two pairs. The same-binary groups had median run p95s of 27.361 and 26.915 ms and individual pair differences from −2.108 to +3.144 ms. The single rendered cross-check ran faster with the variant and leaves that measurement inconclusive. NF-04 and dense-host capacity remain open. The next performance probe can isolate the party turn and combat settlement phases on the same loads.

Repeat with the expanded-load Dev scene overlaid identically on each archive. Alternate the base and candidate at fixed 60 and score the same-binary controls against the same authority trace. `.qa-evidence/R20/wp18-sight-order/paired.csv` hashes to `5257f4d29e415b9342945a808f59c976d040d8324d3fffc47189f297e34a4825`. `environment.json` hashes to `8c6eeb6c91ebe81f40160e7c66cb44d33b8b1b8f64ef9952126e91a6880b9aba`. The 127-file `evidence.sha256` hashes to `9b6d120e9a91bf6b59391863b4ad116e1af39c81c470867171efa67b65e5d660`. The initial runner launch omitted the Dev scene selector. All measured runs are under `runs/` after that selector was corrected.
