# R163 C08 and C10 combat integration

**INTEGRATED** on `dev` at `b4a633916388582758df7d3afcb2e29d6ae20e99`. Codex verified `b376195e..8827176fe225f5787d60f0de5c11afb088b8cc18` (tree `944701fa0042771f129a80f56f3fa8b624dd3011`) in `%LOCALAPPDATA%/AGIAP-QA/R163/combat-worktree`. Applying the seven approved R128, R130, R131, R132, R134, R141 and R144 patch ranges to the isolated base reproduced all 56 changed paths and the exact tree. Source, Dev fixtures, GUT, tool, export and GDS inputs matched again after landing on `dev`. [Independent dispositions](REVIEW-2026-12-06-combat.md)

The playable combat code now includes the shared Sword and Spinning Blade counter, the reviewed paid Blade, Ricochet Shard and Arcane Tether Echoes, and weapon Bleed and Blood Wake natural-expiry resonance. The same activation tick kept distinct Blade bonus and Mine Echo origins for both authenticated caster roles. The combined expiry ordering preserved Wake and Bleed final hits on the survivor and withheld Bleed from the target killed by Wake.

Pinned Windows import and **785/785 GUT across 77 scripts with 47,714 assertions** passed. The **343-file Windows Player** passed exclusion audit and isolated boot. On the same Windows Dev export, all 24 R128 native pairs and all 10 R130 native pairs reproduced their original matrix receipts byte for byte. The two rank-two expiry controls also matched. The additional native suites passed for all nine main-weapon Echoes, six Living Formation pairs, six weapon Burn pairs, eight Mine pairs and eight Tether pairs. The main-weapon witness includes 18 learned pairs and 18 unlearned controls. C08 and C10 package exits retain their ordinary acquisition and remaining authored-effect gates.

Reproduce with the verified tree, the stamped Windows Dev export and `.qa-evidence/R163/verify_native.ps1`. The script and its scope driver SHA-256 values are `8ec8305ec944a52312c7e6eae353241c681495d8899087b63206d441fbb83659` and `01e1d7092c91e80821a7e6834e0b1c7291f4af00cac34cd2e18324eef2d27d48`. The scope driver replays the approved patches into a separate index and checks the expected tree. It uses direct Windows executable launches with explicit Godot logs for the older console-wrapper fixtures.

| File under `%LOCALAPPDATA%/AGIAP-QA/R163/8827176/` | SHA-256 |
|---|---|
| `dispatch-source.json` | `a0457eed44892549a90e3e82795d3219d90e978d28054dfe03f11b46b8f80f5b` |
| `gut.xml` | `86eed32bbc3eb4ca85b862046cc6319601d93616fcae30ad62272021365d1d62` |
| `player-manifest.txt` | `465cda2c6370bd9598ce39d7a86638d6c5c19b2e34e3180609228074b448c43c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native/counter-mine-peer-matrix.json` | `ce743d961b62a253d80c67212df8dc9b3ffe3311ef6a2131837a33e1655e8f78` |
| `weapon-echo-peer-matrix.json` | `b57d84333a67ee9d59949459bb65b92074560148eb35cde65b066dc0289d7af5` |
| `bleed-resonance.json` | `b175f7bdfe138989a0cd3d491ab4e34c25b05db91d8c8626cb3f7ef90f208e4e` |
| `blood-wake-peer-matrix.json` | `ad35ca8c341e3845ca3cf272a8edab34f54462f7b4604e5b726ecdc894f603cc` |
| `formation-lifetime-peer-matrix.json` | `429389aabad646282ccef245c2b3437f918aeabf40362a62bd18f099e007981f` |
| `burn/matrix.json` | `0f1e76900e31220a3ec610f3833fe8b090afa21d3b4c840ecc1585075d0bd541` |
| `mine/matrix.json` | `11e5c6b4fe1e0133a9d7f65a781fc8d1cb40ae1763359bfa33b27f1a5dd18c11` |
| `tether-duration/matrix.json` | `a0244754c0865bae92cf2710868ccf38361c5f829130053e3977b5280724cadd` |

Worktree retirement is held. The validated release SQLite DLL shares a hardlink with the retained Player export.
