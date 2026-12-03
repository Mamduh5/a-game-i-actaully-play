# C06 live Warhammer object contact

**REVIEW REQUIRED.** Codex releases `4c636ff1af9953fbdecb6ef7a1c6e694aa5d07e3..465a40d6c1588210c044d7d5ac5b398de825a5ca`, tree `47b7a2f9865e0ed969f8ed1896d0cc74fc1f4f81`, on `work/r53-c06-hammer-live-contact`. Antigravity/Gemini independently reviews the exact candidate and native evidence.

The existing paid W05 attack drives actual movement through regular authoritative ticks. A loose crate stopped at y182.2 after striking the resistant enemy at tick 25. The one damage receipt credits the original player, the enemy stayed at its position and no direct Warhammer strike reached it. The scoped view carries the moved crate. A wall in the opposing case kept the crate stationary at y182 and the target at 100 HP while other paid W05 contacts still ran. The first focused test expected the enemy to lose additional HP directly to the wave. The retained receipt showed that the crate itself intercepted that contact, so the final witness explicitly checks the absence of a direct hit.

All seven native arms passed. Headless and rendered receipts matched for exposed crate, screened crate and covered pillar tip. The existing equipped Force and compound movement controls passed. The only non-documentation change from the reviewed `c986060` is the Dev fixture, so the existing 669/669 GUT and 327-file Player audit and boot cover the carried Player inputs. The new native witness used a clean export of the exact candidate. Reproduce with `.qa-evidence/R53/run_hammer_contact.py` and the managed Windows Dev dispatcher. [Player equivalence](DEV-INTEGRATION-R46.md)

The arm equips W05 on a controlled local authoritative encounter and checks a serialized recipient view. The separate two-process W05 delivery witnesses retain their prior scope. C46 owns ordinary weapon acquisition, and the W04/W09 shield cases stay open. [Previous motion review](C06-hammer-objects.md) · [C06](../IMPLEMENTATION_PLAN.md#c06)

| Evidence under `.qa-evidence/R53/native/` | SHA-256 |
|---|---|
| `summary.json` | `7de46b140c2ea4bbcba9b1fd8886fc979d6e3e103297c16048dc26294913836f` |
| `dispatch-source.json` | `68da7b93bc81c3a7fa2136fc603554ac229ee3f461e2d717b1fe9b843453d758` |
| `crate-contact/rendered/hammer-30.png` | `704431f000dabe5091147762359b0a4cc0d55c662d300982385f2ae4e9bf6038` |
| `crate-cover/rendered/hammer-30.png` | `3aff3ff5ad4007799b28ed27d2ecfd6260e389871f8051a15809585d9b47e327` |
| `pillar-tip-cover/rendered/hammer-23.png` | `e950961024216d0f985b135bf2bb739157037e4d5bf3adc29f4133fe9aaec8fa` |

Storage job closed fa24e11147614a7caf2917d34c0fd458 complete
