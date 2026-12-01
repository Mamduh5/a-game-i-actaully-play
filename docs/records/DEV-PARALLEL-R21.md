# R21 development during independent review

Codex worked from `dev` `5a63d98ce212ee74d8beb7f364bc56f90087753c` on 2026-12-01 while Antigravity/Gemini held the shared Godot runtime for the [R20 review queue](../IMPLEMENTATION_PLAN.md#r19-follow-up-corrections-and-integration). The final revision before this handoff is `9fd2404a4c8a8064b6a5097a961534fce4f619b9`. This work used Git and offline Python checks throughout.

## Verified on dev

| Scope | Integrated revision | Evidence |
|---|---|---|
| WP18 saved timing and authority audit | `3f5d2525525001e4ad2b99debd8d45c9e32168b3` | 64 saved runs across two experiments and six rejecting controls. [Results](WP18-paired-load-audit.md) |
| C24 exact motion chronology reference | `9fd2404a4c8a8064b6a5097a961534fce4f619b9` | Six reference cases with rational contact times, reversed enumeration and separation controls. [Results](C24-chronology-oracle.md) |

The existing WP18 return-trace suite passed six cases. The WP04 amount formula and posting oracles both ran successfully. The output files in `.qa-evidence/R21/offline-reference/` hash to `708e270d661378c128d4cc41a7510d629c9e09d617aea913933752e2f753657b` for `formula.json` and `c2eaadc8302f177bb9e9609d2619c63bb66861047f8284d49e4a4d7063225894` for `posting.json`.

## Implemented and awaiting writer verification

| Scope | Isolated source | Next witness |
|---|---|---|
| WP18 detached defense copy | `97e49a59a5ce704116ff09f6c2ee340212ab26b3` on `work/r21-wp18-defense-copy` | Detached physical and magical snapshot regression, WP09 causal trace and paired expanded load. [Record](WP18-defense-copy.md) |
| WP18 exact-grid rate debit | `35975ef2658c3bc6a436a409bd929d8019ed0cd4` on `work/r21-wp18-exact-rate-debit` | Cumulative wide frontier, snapshot continuation, WP04 and WP09 checks, then paired expanded load. [Record](WP18-exact-rate-debit.md) |
| WP21 Companion Mastery authenticated roles | `2f3e3e6a8dd999d900bd2ad29040692cb8800740` on `work/r21-companion-mastery-peers` | Pinned UID import, four role and rank combinations in each display mode, tick-126 capture, and prior solo and authenticated Familiar regressions. [Record](WP21-companion-mastery-peers.md) |
| WP21 Unbroken Motion authenticated roles | `e0752d5c04f2ce682bbf9c939b7acfa9a9f308aa` on `work/r21-unbroken-motion-peers` | Pinned UID import, both roles through four cases in each display mode, tick-18 and tick-91 captures, and the original solo reference. [Record](WP21-unbroken-motion-peers.md) |

All four branches passed the exact source preflight. It resolved each branch SHA, checked diff whitespace, compiled both Python drivers and resolved explicit project resource paths at each head. The ten changed paths are disjoint from one another and from the branch-side changes of the 17 exact source heads in the current R20 review queue. Compare against the merge-base of each queued head and `dev` to repeat the scope check. `.qa-evidence/R21/source-preflight/verified-sources.json` hashes to `317931d24f0649063c42d6ecf59ff4452a8e0fdab918cfd66e281c54e8f46de8`. The four isolated worktrees are under `%LOCALAPPDATA%/A Game I Actually Play/R21-worktrees`.

## Integration and restart

The [R20 continuation](../IMPLEMENTATION_PLAN.md#r20-continuation) retains its review assignments and prerequisites. At the last durable check, the 15 queue entries still awaited independent disposition. A dry `git merge-tree` on `9fd2404a4c8a8064b6a5097a961534fce4f619b9` identified six pending heads that need reconciliation if approved. The two WP21-SO1 heads touch the solo app and rehearsal encounter paths. C05-LF3 shares the encounter path, C09 Recovery Surge shares the Lingering fixture, and the C10 base-power and C04 Guardian transfers share several production files. Eleven previews produced clean merge trees. Preserve the reviewed scope and repeat the relevant regressions on each integrated result. `.qa-evidence/R21/source-preflight/review-merge-preview.json` hashes to `6f5b0933772bdec609784cb788bfed33b461654ab4674a460bf35afa3ec27c48`.

1. Read newly committed review dispositions and reconcile the affected records before integrating their exact approved candidates. Apply the WP21-SO1, C24 interval, C05-LF3, C10-BF1 and WP23 host admission priorities in the plan.
2. Once the shared runtime is free, verify the four isolated scopes one at a time with Godot 4.7, isolated profiles, `GODOT_MCP_RUNTIME=off`, exact GUT inventories and the Player exclusion and boot checks. Record the final UID-inclusive SHAs for the two new native scenes. Store new archives and test output on the drive with free space. For WP18, retain the same expanded-load fixture and authority receipts on both sides and score paired deltas against same-binary controls. The two experiments share the same production base, `5a63d98ce212ee74d8beb7f364bc56f90087753c`. For WP21, follow the Dev export scene and verifier commands in each witness record. Only queue the independently reviewable scopes after applicable writer verification.
3. Continue WP23 cooperative application entry after the host admission disposition and integration. Continue C24 live chronology after the interval prerequisite and use the exact vectors above. Dense-host capacity, authored-world replay, NF-04 and prototype readiness remain open.

## R22 follow-up

Antigravity/Gemini completed the R20 disposition and the approved scopes entered `dev` at `888810c6c0ea3d28b5c06a914d4fbb97589d948f`. The [integration record](DEV-INTEGRATION-R20.md#integration-on-dev) retains the exact source mapping and scoped follow-up review. The detached defense copy, Companion Mastery and Unbroken Motion passed their native verification and are released for independent review. The exact-rate experiment kept authority parity, with paired timing supporting the current `dev` cursor. See each linked scope above for the final candidate, receipts and retained gates.
