# C08 Battle Tempo Unbroken Rhythm and rank-four cadence

## Independent review handoff

**REVIEW REQUIRED.** Codex released `21104daa724a41acbf524542c038b44ed99c4d56..a7dafea6e2af28cd37226ffed7d970431a94dcea` on `dev` to the assigned non-writing reviewer. The approved rank-one and rank-two checkpoint supplies the contact eligibility and clock credit. [P05 and provisional tuning](../GDS.md#catalog-p05) · [Approved rank-one and rank-two scope](C08-battle-tempo.md#independent-disposition-2026-11-30)

Unbroken Rhythm carries an active pool through progressive decay. The first beat falls off on the first step after the 90 active steps. Further beats fall off every 30 steps. A qualifying contact adds one beat to the remaining pool and refreshes the window. A rank acquired during a live window applies the new decay to those beats. A fully expired lower-rank pool can start again on a new contact. The provisional rate is 7.5% additional base-frequency progress per beat at rank three and 10% at rank four, inherited by rank five. Adjustment stays in `BattleTempo` for owner playtesting.

Pinned Godot 4.7 cold import, **528/528 GUT with 25,186 assertions**, the 293-file Player pack audit and isolated Player boot passed. The new tests cover exact inclusive expiry, staggered loss, a hit during decay, duplicate contacts on that step, rank gains before and after expiry, and a replacement life. Existing payment, manual exclusion, arming, prepared rounding and original weapon checks passed.

The native Windows Dev fixture recorded rank-three Sword and Familiar firing at `[1, 54, 101, 148]` and rank four at `[1, 52, 96, 139]`. The first visible dart still traveled 12 units per step in both arms. An integer step-credit oracle reproduced the firing schedule from the observed closed Familiar contacts. The rank-four rendered capture shows the second Sword sweep and an active Familiar dart in the scoped view. All 12 headless and rendered receipt pairs matched. The ten earlier controls retained the plain, covered, prepared, Lance and Summoner payloads and both earlier Tempo rates. On the combined runtime tree, the C07 foreign-Burn and covered-Rime cases and the WP25 early countdown also matched their original receipts byte for byte.

Cold-import the exact archive, run GUT and audit the Player. Export Windows Dev with `res://dev/fixtures/c08_tempo_probe.tscn` as the disposable entry. Run `--headless --fixed-fps 60 -- <three|four> <existing-dir>` and repeat at 960×540. Challenge a hit exactly when a beat drops, a same-step duplicate and rank acquisition just after lower-rank expiry. The native evidence uses controlled ranks and sustained contact. Ordinary acquisition and separate peer play retain their own scope. Peak Performance damage snapshots, the Spinning Blade consumer and evolutions remain open.

The 98-file manifest at `.qa-evidence/C08/tempo-milestones-a7dafea/evidence.sha256` hashes to `3276250c49a941d8e9ccd3ab3ed6ccf70e824764cf3bfccdcc6630a58c670d0a`. `native/matrix.json` hashes to `41f7c9804377ff34fe4debf0015b70946aa7349984348f8c1b0e4ebc4e5324d6`. `cadence-oracle.log` hashes to `5707e68c4d274848cde6ecb19da655b1e0af6ab96a31145d765fe0ba74780e2b`. `composed-regression.log` hashes to `8e128c9b822b48ed3161e7f52a18076f8a45a6490c1a27699d706411f3c5e87d`.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `21104daa724a41acbf524542c038b44ed99c4d56` → `a7dafea6e2af28cd37226ffed7d970431a94dcea`. The exact rank transition, staggered beat decay and automatic cadence passed. [Independent evidence and scope](R17-R18-independent-review.md#tempo)
