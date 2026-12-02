# WP18 Frozen-path clearance queries

## Writer claim

**EXPERIMENT CLOSED.** Codex tested the boolean settled-path query in `src/spatial/realm_geometry.gd`, the sensing consumers in `src/world/world_enemy.gd` and `src/run/starter_encounter.gd`, and the focused geometry test from `dev` `fa4cee49f0ef0ce02a25adc266c4c52d9bca2be4` on `work/r23-wp18-frozen-path-clearance`. The exact candidate is `9aadaf887e394082fb7ed4032df0bb2b3c343c57`. The WP21 reward candidate retains its separate claim.

## Verification and decision

The candidate stops a boolean sight query at the first obstructing or unresolved proof using the existing broad and narrow phases. The full certification path retains the existing contact list. Pinned cold import, **610/610 GUT with 31,592 assertions**, the 319-resource Windows Player audit and isolated boot passed. The focused geometry case compares both paths at tangent contact, an endpoint, excluded shapes, an invalid realm or coordinate and a frozen versus committed moving blocker.

All 32 sequential Windows Dev samples matched the approved expanded-load quiet and dense authority receipts. The prior headless, switched-view and 54-body dense traces also matched. The inspected dense rendered capture shows both players, the beam and the nearby creature/status cues. Six alternating dense headless comparison pairs had a median paired p95 change of **+0.202 ms**. The candidate improved two pairs. Same-binary median absolute p95 change was **1.786 ms**. In the single dense rendered pair the simulation p95 shifted from 27.050 to 26.017 ms and frame interval p95 from 206.753 to 222.410 ms. The measurements support keeping current sight queries on `dev`. The isolated branch preserves the experiment, and the defense-copy review remains pending. Dense 60 Hz and authored NF-04 remain open. [Simulation phase profile](WP18-expanded-load.md#simulation-phase-profile) · [Offscreen qualification](../QAS.md#qas-offscreen)

Reproduce pinned cold import, `test_frozen_path_clearance_agrees_with_full_certification`, the Windows Player audit and the [expanded-load fixture](WP18-expanded-load.md#expanded-load-review-handoff) over the two exact sources. Alternate the candidate and base against the same-binary controls, with one runtime workload at a time. `.qa-evidence/R23/check_clearance.py` records that run, and `tools/qualification/audit_wp18_paired_load.py` recomputes the metrics from the raw samples.

| Evidence under `.qa-evidence/R23/clearance/` | SHA-256 |
|---|---|
| `writer-evidence.sha256` (133 files) | `f5f3165e3db8341b9954e048823bbd1cc458e67c52222c0c5e4808ce0214b404` |
| `paired.csv` | `d3e3030c07a66effbd51246ec3c3d8529d0f388fe47bf55baf52e07cf0112f48` |
| `timing-audit.json` | `7302be13706e7fe27f268a00469d4508509e78a4a3cc3fd931bc3491f721f659` |
| `original-dense/trace.json` | `c862244bf06de589712aa71df3a93c89a85e0b933206c853c13cb7668cb23cce` |
