# C08 Lightning inheritance on original Blade contacts

**R175 APPROVED FOR INTEGRATION.** The original Lightning and screened and clear Echo checks passed. [Independent disposition](REVIEW-2026-12-07.md#independent-blade-inheritance)

**R175 REVIEW REQUIRED.** Codex releases `b1c0cc95f1480e258541261d5eff61d4b16adedc..ae164130f8cbbc20ac7c8aa65ee45e700e277923` (tree `050bbd9e808c1beaf9d928f5731b8e7580e1091b`) to Antigravity/Gemini on `work/r175-c08-blade-lightning`. The managed checkout is `%LOCALAPPDATA%/AGIAP-QA/R175/blade-lightning-worktree`. [Spinning Blade](../GDS.md#catalog-p01) [Runes](../GDS.md#gds-runes) [C08](../IMPLEMENTATION_PLAN.md#c08)

P01's compatible-rune rule and R02's eligible contact rule govern the slice. Equipped Lightning uses the main weapon's existing arc, rune-pair and Spatial Reach rules on an original Blade contact. The original commitment and closed contact interval govern each target life. The Sword bonus and Echo use their established payloads. The adjustment point is `StarterCombat._apply_contact_lightning` and the existing authored rules. Force and the remaining weapon properties retain their qualification. Owner playtest remains open.

The pre-change test at `871140d` saw one original hit on the compound target, zero arcs and 500 HP on the clear secondary. It was the only failing case of 816. On the fix, one 12-damage original hit led to one owned 10-damage arc. A covered secondary and an unequipped control stayed at 500 HP. The Echo hit a later occupant for six damage with no arc. Its separate payment brought the original ten mana down to four. The full GUT run on `7a1a151` passed **816/816 tests across 81 scripts with 49,678 assertions**. The path-limited comparison to `ae16413` contains only adjustments to the Windows Dev fixture. The exact `ae16413` **365-file Windows Player** exclusion audit and isolated boot passed.

Four authenticated Windows pairs matched their headless and rendered receipts, covering both caster assignments with open and late-screen paths. The ordinary Sword arc occurred at tick 1. The original Blade arc occurred at tick 6 along the same certified 48-unit path. The clear path allowed a tick-30 Echo contact without another arc. The screen prevented the Echo contact while the two earlier arcs remained in the receipt. The renderer showed the original arc and applied the same recipient scope as the native authority's encoded view. Two earlier Dev attempts exposed a typed rune-array error and a second target within the original Sword sector. The final witness uses a typed loadout and places that target outside ordinary Sword reach.

Reproduce with `.qa-evidence/R174/export_dispatch_pack.py` and `.qa-evidence/R175/verify_lightning.py` in managed storage using the exact checkout. Challenge the original against a blocked or absent secondary, single-life deduplication across the two blades, and late Echo contact. Review the reused rune-pair inputs against original weapon consumers. Evidence below is under `%LOCALAPPDATA%/AGIAP-QA/R175`.

| Evidence | SHA-256 |
|---|---|
| `before-871140d/gut.xml` | `0a95093aeab053969676a574ab030737494e7af3a456bef982260e16a4101b26` |
| `7a1a151/gut.xml` | `aa495e2df82c6030bd1b4ef976adbca0ec531bf689cd34357255627a90e49179` |
| `ae16413/dispatch-source.json` | `00e1bd9981bcc2e19039a786c4f1a4d671c9904c29aaa707583a708e504124af` |
| `ae16413/native/blade-lightning-matrix.json` | `3a151fc87ec5d4280ffc7fb806f93049f1a972232bdfc235f54cf7297d79610d` |
| `ae16413/native/guest-clear-rendered/echo-blade-6.png` | `6829e6f114903b538aad4b96c79925949b25621ad93192906bb3404381b658e4` |
| `ae16413/player-manifest.txt` | `1edc43cf355271b244d24e920981dde959f43a922ac9e016fbfee48bfe26aecf` |
