# C08 original Spinning Blade statuses

**C08 COMPLETE ON DEV at `5d304be9`.** The approved R195 Dev witness `199e741b` landed at `d315a14f`. Antigravity/Gemini independently repeated `blade-statuses`, `c08-ordinary-powers`, and `nine-weapon-echo`, matching both matrices byte-for-byte, and confirmed zero production/test/export diff vs `dev` `5d304be9`. [Closure disposition](REVIEW-2026-12-07-antigravity.md#c08-package-closure-disposition) · [Landed witness](DEV-INTEGRATION-R206.md)

**R195 writer handoff.** Codex releases `866d07e1c35eb4b59faa8b61d62c3627cb70d2ab..199e741b2a9c412949705169763da64d35bcb08c` (tree `17963f60070d40d34430eb1787c9b5e15a49c3a9`) to Antigravity/Gemini on `work/r195-c08-blade-status-peers`. The managed checkout is `.qa-evidence/R195/blade-status-worktree`. The three new paths are excluded Dev fixture files. Previous Lightning and Force dispositions retain their scope. [P01 inheritance](../GDS.md#catalog-p01) · [C08 card](../IMPLEMENTATION_PLAN.md#c08) · [R191 integration](DEV-INTEGRATION-R191.md)

The controlled arena spends the opening Sword activation facing away from two sample targets. The original orbit reaches the first body at tick six. The paid Echo reaches a different body along the original chord at tick 30. Both bodies move out of later weapon reach after their controlled contacts. The authority separately reads the original status owner and closed periodic damage. The authenticated guest reads the same health, Chill and Burn cues through the recipient codec.

All six combinations of original caster and equipment matched in headless and rendered Windows runs. Flame with Bleed posted one original Burn and one owned Bleed, each pulsing on ticks 66, 126 and 186. Flame with Frost retained the same Burn phase and showed Chill on the original target through tick 126. The unequipped control retained the same two physical hits with neither periodic damage nor Chill. The Echo target took five damage once and retained 395 HP through tick 190 without a status. The inspected guest captures show the immediate Chill and a later Burn cue on the original body.

Pinned cold import and stamped Windows Dev export passed. Production, tests, tools and Player inputs match the R191 834-case GUT and Windows Player verification. Earlier fixtures stopped on a typed rune array, a target admission attempted after opening and an incomplete Burn source key in the witness. Reproduce with `.qa-evidence/R189/build_candidate.py` in `dispatch-only` mode and `.qa-evidence/R189/verify_candidate.py` with `blade-statuses`. Challenge a copied target's periodic tick window, the original owner and both equipment slots. The complete native reservation is `316b18658471468b9955da116b988c48`.

| Evidence under `.qa-evidence/R195/` | SHA-256 |
|---|---|
| `199e741/dispatch-source.json` | `8fdfc608755ea63ed4dccdf4db7f3ddbc43f0e1d4165ae6401b627144790fd53` |
| `native-199e741/blade-statuses/blade-status-matrix.json` | `b8007d15a444445458e6f482d60e911c594d4b9685cb4367623b3711ff0cfc88` |
| `native-199e741/blade-statuses/status-matrix/guest-R05-rendered/blade-status-6.png` | `d7d520eab5844e44d175c0322550a650552fabffe22e3fa1a466a0acbccf26c1` |
| `native-199e741/blade-statuses/status-matrix/guest-R05-rendered/blade-status-66.png` | `53d12ef34b168e4e4c6bab95186808005009ae41f49311998ac1646115108f6d` |
| `native/blade-statuses/status-matrix/host-R01-headless/host.log` | `38d9105a5eec8fb88944427ceaf39e6d12097132b459f266c5aea43ffb403c08` |
| `native-a8fe69d/blade-statuses/status-matrix/host-R01-headless/host.log` | `87f38251b0182ff494099cb3101f33ac70580cb6ccc43b298f334fba6118ba1e` |
| `native-4b29785/blade-statuses/status-matrix/host-R01-headless/blade-status.json` | `d86a8a9575568bc815fd780079deb496778b8deced219ab0bc38fe660ce16668` |

## C08 package regression and review

**REVIEW REQUIRED for C08 package acceptance** on the same `199e741b2a9c412949705169763da64d35bcb08c` candidate. The 16 earned learned and deferred native starts for Spinning Blade, Battle Tempo, Sharpsight and Echo Strike all passed with fresh cold wallet reads. The learned Tempo Sword hits were 58 ticks apart and the defer control kept its 60-tick cadence. Learned Sharpsight led the moving target and deferred Sharpsight retained its direct heading. Echo copied the paid Sword hit 24 ticks later. The current nine-weapon regression passed 54 authenticated cases. Each weapon had two caster roles, with the learned modes matching and an unlearned control retaining each original delivery.

The integrated rank and geometry evidence supplies the approved cluster limits, Sword counter, Tempo snapshots, predictive and intercepted shots, copied-contact fidelity and surviving paid Echo after owner death. R163 covers authenticated source identity for the additional paid powers. R191 covers original Blade Lightning and Force with the Echo counter and cover controls. This candidate repeats all ordinary acquisitions and the full weapon matrix on those same production, build and qualification inputs. [C08 rank and source record](C08.md) · [R163 powers and counter](DEV-INTEGRATION-R163.md) · [R191 original Blade](DEV-INTEGRATION-R191.md)

Repeat the exact dispatcher with `c08-ordinary-powers` and `nine-weapon-echo`. Challenge the representative learned and deferred controls, same-visit death release and an original/copy status pair. Review R195 and the whole card, then verify the realized `dev` inputs after integration. C08 remains in progress until independent acceptance and landing. The complete package regression inputs are under managed job `721858f47c4446c7b89a4dde8fb3be87`.

| Evidence under `.qa-evidence/R195/` | SHA-256 |
|---|---|
| `package-regression/native-results.json` | `f547d814696658eda5cc42185ba364f2e767ac617fb3ca20c99c29339671a0f2` |
| `package-regression/c08-ordinary-powers/native/ordinary-acquisition.json` | `f25e75df571ac93c6ea62f9e24a9a7d1c0270d0fb91f0a18b85ee9fab3c6c1f7` |
| `package-regression/nine-weapon-echo/weapon-echo-peer-matrix.json` | `b57d84333a67ee9d59949459bb65b92074560148eb35cde65b066dc0289d7af5` |
| `repeat_weapon_echo.py` | `8b0cf49980283ee70aa9bc0783546b0ac3627e300516d5aca4e24d13e6a4c014` |
