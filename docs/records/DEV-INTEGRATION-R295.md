# R295 verified original-host interruption and replay cutoff

**INTEGRATED** on `dev` at `6f835d7e09c49cf662aba2f8ac0f18e560db63a3` (tree `fa4a485ad3ba6bbaa39db66046c0a0e8b7d484e8`). Codex verified candidate `b1f0820c3d2cec44c7f2427586ff22b2617be6f2` (tree `92120fcb5c76b0572de42b1dd027c95e669f98d6`) on R293's tested source. The realized merge matches the verified runtime, test, fixture and build inputs. [Independent Batch 3 dispositions](REVIEW-2026-12-10-antigravity-3.md) · [R293 integration](DEV-INTEGRATION-R293.md)

R292 at `e0a57f9279f9097c4203ec3329e1643e0fec9f3b` makes original-host preparation check the existing return deadline at every detached closed replay cut. Expiry stops reconstruction before the listener can open. R291 at `3f0bd1bb7b7a26566158fa82d5cfa365bbb3b3cf` adds the Dev-only generation-handoff interruption witness and expands the native preparation observation to follow the actual return and synchronization windows. The source audit matches every approved changed line. The one Dev probe conflict replaced R281's 190,000 ms observation allowance with R291's reviewed 210,000 ms allowance and early exit on interruption. R293 supplies the timed proof results for the original 180-second return and 30-second synchronization boundaries. [R293 timed proof](DEV-INTEGRATION-R293.md) · [QAS recovery cases](../QAS.md#qas-host)

The exact Windows candidate passed cold import, 874/874 GUT and 54,815 assertions, the 383-file stock Player audit and isolated boot, and the stamped Dev export in `624944d6b26c4c6b8b2c368f0292ca43`. The first wrapper expected 875 tests and stopped after 874 passed because R292 added four assertions to an existing test. The original GUT report and managed job `4e93be77515f49ae82f58f33d217d34b` are retained.

On the retained 727-tick profile the guarded replay matched the original world in 15,912 ms with a 30,000 ms budget. With only 600 ms remaining it refused at 610 ms. The profile ledger matched before and after both observations. Job `18817f4ae5794f2f89f84acb06df4c99` used an isolated copy of the original profile.

In `e6cfa23f61cf4c98916aedf52b1ab6eb`, both original hosts stopped after the replacement generation was durably reserved and before play resumed. Both surviving guests held their prior view and interrupted at 30,032 ms. Each original host kept its settled Common Currency, three and six respectively. The first preparation reopen recorded one interruption and the second reused it with no further ledger advance. Neither created a later reservation or victory.

In `fcd3a4a8a0a94e1d8ba1d4d6428ea4fd`, both original hosts reopened through **Open Local Identity**. The guest received the sealed tick at 720 and 727 respectively, in 18,183 and 42,664 ms from its declared loss. Both restored generation two, acknowledged guest movement at sequence four and settled their original opening. The rendered interruption and re-entry views were inspected. WP24 retains its later replay load measurement and package closure gates.

Reproduce the exact build and all three suites with `verify_reviewed_recovery.ps1 -Project <exact-checkout> -Build <fresh-build> -Output <fresh-output>`. The retention directories and storage jobs identify the original independent and writer witnesses.

| Evidence under `.qa-evidence/R295/` | SHA-256 |
|---|---|
| `compose_reviewed_recovery.py` | `3d7039089849922b2c2b7ec4acd8b1b322b4c03a29dcf5eca9d342d8c8da5590` |
| `source-audit.json` | `d3bf8320a55fdc02adbd1c31b8a000338a6773b8b47dbc9c8fc2d7e26b606ba0` |
| `verify_reviewed_recovery.ps1` | `171a8c80bf21df5812d0906574aea304e96a537df9d236371691271eb0545562` |
| `first-qualification-gut.xml` | `9c244cc8dfdd29993f4c4b6a0c0c8958ee91ef5bd1c71cf1fad2b886ba6df68c` |
| `native-b1f0820c-verified/build-evidence/gut.xml` | `2903ab701ccf95b8fae78cd834ee48f334061dc55a49d48868124a16f9e5ee67` |
| `native-b1f0820c-verified/build-evidence/player-audit.log` | `c0925f80a676212636b8e5d79b535a20ed02e66022acde806fdfbb92eeab6cd0` |
| `native-b1f0820c-verified/build-evidence/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-b1f0820c-verified/build-evidence/dispatch-source.json` | `aad349c3af77b7b4b4578fa096ab8d5037b32aa4f66114960dd7116b1b6da572` |
| `native-b1f0820c-verified/retained-cut/deadline.json` | `54798d14623007f2b08ae96ebe71ab61b0d4b210a2895a87c40897439bc890b3` |
| `native-b1f0820c-verified/sync-process-loss/sync-process-loss.json` | `edc5e2429181267ee75d18ca57fe12c097bd1ed22fe0105ad3dde500cf44aea9` |
| `native-b1f0820c-verified/sync-process-loss/alice-guest-interrupted.png` | `26820a6d6c5a5559b871568c7ce7420dc9a01f140a1a99529c83e7c466fbe7ed` |
| `native-b1f0820c-verified/long-preparation/preparation-recovery.json` | `2bfa3b9959dc55e5a0798af350005789e63c4748e54b039076b8d74dac799093` |
| `native-b1f0820c-verified/long-preparation/bob-guest-cold-resumed.png` | `ba7d4c8077df25f81341c39d4b6b19cab5f782a3de732a522d798535e9161352` |
