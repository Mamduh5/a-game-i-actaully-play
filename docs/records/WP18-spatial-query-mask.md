# WP18 Category filtering in spatial queries

## Writer claim

**EXPERIMENT CLOSED.** Codex tested `64cea93ab4281955abf33cc0ae61362fe022c662..33b4ea9cc7db31b0156392925ef9fe7c045e3673` on `work/r20-wp18-spatial-query-mask`. The variant applies the compatibility mask and excluded body before looking up complete shapes. Timing supports retaining the existing index. [Target queries in the phase profile](WP18-expanded-load.md#simulation-phase-profile)

## Verification and decision

Pinned Godot 4.7 cold import, **579/579 GUT** with 28,832 assertions, the 309-resource Windows Player audit and isolated boot passed. The focused case covers shared cells, a long proxy, multi-category masks, exclusion of both shapes of a body, category changes on a fork and a subsequent move across a seam. All 32 quiet or dense expanded-load traces matched their references. The original headless, rendered switch and 54-body traces also matched.

Across six alternating dense headless pairs, median run tick p95 was 29.892 ms on the base and 28.552 ms on the variant. The variant was faster in four pairs. The same-binary pairs varied from −4.529 to +1.977 ms, and the single dense rendered cross-check measured 28.552 ms on the base and 28.846 ms on the variant. The measured benefit is too uncertain to adopt the extra category state. NF-04 and dense-host capacity retain their gates. The instrumented profile points to kernel posting and paid deliveries as the next phases to isolate.

Repeat by overlaying the same [expanded-load witness](WP18-expanded-load.md#expanded-load-review-handoff) on both exact sources and alternating the dense run alongside same-binary pairs. `.qa-evidence/R20/wp18-spatial-query-mask/paired.csv` hashes to `b6823aed110d435b1621bcbc905cddb511e007e9d761e6a7e217e0653262514f`, `environment.json` to `0e58de7c1b1235c67bbc9c03066e03a8585c13c1e4e18055811176b324d6dcbc` and the 126-file manifest to `8d44ef3f1b983c4e945b6dc7ea37f62e6819402e4432ec82e84a7ad891f64e87`.
