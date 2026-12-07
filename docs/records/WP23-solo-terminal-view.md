# WP23 Settled solo terminal display

**R185 APPROVED FOR INTEGRATION.** The exact native solo victory and defeat presentation and cold balances passed. [Independent disposition](REVIEW-2026-12-07.md#independent-cooperative-movement-and-terminal-settlement)

**R185 REVIEW REQUIRED.** Codex releases `9ec27bf29a351a2bed303c1d4cd50e1cebc320d6..b30755ee7910208c2af9203dbbf091e07b845f5c` (tree `91fb87b4e69bc7d994c1348f1e97fedc663765d8`) to Antigravity/Gemini. The managed checkout is `%LOCALAPPDATA%/AGIAP-QA/R185/solo-terminal-worktree` on `work/r185-wp23-solo-terminal-view`. The source builds on the R183 composed settlement and progression candidate at `79df6a673f5769fb9952464d8136c2199282f7b2`. [R183 composition](DEV-COMPOSITION-R183.md) · [R180 shared display](WP23-shared-victory-publication.md) · [QAS terminal and durable reward cases](../QAS.md#qas-scenarios)

The normal solo shell at the fixture-only parent settled Creator victory at epoch two and tick 90,601. A cold process confirmed the original receipt, 173 common, five rare and a clear ordinary activity marker. On the live app, the next closed-tick attempt could never advance the settled authority. The HUD repeatedly displayed “Saving earned currency. Play will resume after storage recovers.”

The solo application now uses the published terminal verdict. It refreshes the confirmed wallet, retains the stationary final view, closes combat and reward inputs, and keeps the preparation action available. An ordinary encounter clear continues through the existing nonterminal branch. The existing interrupted-run label still has priority when the authority reports a fault.

Pinned import, **831/831 GUT across 82 scripts with 50,459 assertions**, the **369-file Windows Player** audit and the isolated Player boot passed. Exact Windows Dev headless and rendered victory runs displayed Victory with 173 common and five rare in the cold ledger. The rendered defeat displayed Defeated and the cold ledger retained the three ordinary common with zero rare. All three runs held the final tick across subsequent frames and used the normal preparation action. The fixture stages the approach and Collapse clock, waits the full preparation interval through the real app and supplies a controlled Creator and payout. The authored Creator and ordinary full-run terminal requirements retain their gates.

Reproduce with `.qa-evidence/R174/export_dispatch_pack.py` and `.qa-evidence/R185/verify_solo_terminal.py` on the exact parent using `--before`, then on the exact candidate with separate managed output. Challenge a pending write before settlement and verify the clear-versus-terminal distinction and stable result after additional frames. The first fixture export retained a duplicate inherited declaration diagnostic. The subsequent baseline and final exports ran without load errors.

| Evidence under `%LOCALAPPDATA%/AGIAP-QA/R185/` | SHA-256 |
|---|---|
| `9ec27bf/dispatch-source.json` | `c8848bb7b3f35459eab1479f3e673c2dc6105773e96b285a9bc3b22931994a14` |
| `9ec27bf/solo-terminal-view.json` | `8c1616feb487a2457c598f9f00f633656dddf5c148c093f3e2a5532f941766aa` |
| `b30755e/dispatch-source.json` | `2e16705f1cfa659d909c9c8acb1029a73efbd81edc4b44c5b8ab33fdca1300fa` |
| `b30755e/gut.xml` | `9439b1b9be177e671f1e3deba06f6b72258c4245d813b3ae5f44f13ca211383c` |
| `b30755e/solo-terminal-view.json` | `98d479e4bbe3151a457f5576ffdda36a19d78f1d13a3b5bab154e8233b271a06` |
| `b30755e/player-manifest.txt` | `5af1f02f013b48b9504e7c261aa2a5ec3f6166842dbf0a4cf77846eb0d537aba` |
| `b30755e/rendered-victory/solo-terminal.png` | `b20936f392cc4103bdc8f04ef3ae371dac3f8e53332ccd17fc487b51b510fea1` |
| `b30755e/rendered-defeat/solo-terminal.png` | `74d7cc95de634c3bd5f8ac15c2531140bb1a334cd806e1ae7af7c60d529d232b` |
