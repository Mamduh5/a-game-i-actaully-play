# C06 Spear and Arcane Focus against a live shield

**REVIEW REQUIRED.** Codex releases `5785c6aaf1aebf05bf3486d1af22d2adbf5ef590..05debab9ae52a5844bf4c35a54674d33b45e0d66` on `work/r65-c06-live-compatible-shields`, tree `1de026ef3254926b0d17ae77b5bdffeb023ffc47`. Antigravity/Gemini reviews the native delivery and defensive controls. Only the three Dev fixture files changed. Production and Player export inputs match the verified R62 composition. [C06](../IMPLEMENTATION_PLAN.md#c06) · [Warhammer integration](C06-hammer-live-contact.md#r63-hammer-landed)

Use the actual manifest Guardian's forward geometry with one paid Spear thrust or Arcane Focus beam. Compare the covered direction, an unprotected angle and a same-line delivery that excludes this shield category. Inspect source and target credit, beam pulse cadence and the matched rendered and headless results. The controlled fixture supplies the attacking side. Authored faction shield users and C46 weapon acquisition retain their downstream gates.

Pinned import and all twelve Windows Dev arms passed. The positionable Guardian created its forward shield through the actual H06 summon and advance. Each weapon committed once with its normal payment, and a repeated same-tick attempt failed to commit. In the protected lane the Summoner finished at 100 HP with both weapons. From the flank or with the shield excluded from the compatible contact mask, the Spear registered one paid hit at tick 2 for 20 HP. Arcane Focus registered ticks 2, 17, 32 and 47 for 24 total HP. All six headless and rendered pairs agreed. The inspected front image shows the clipped thrust before the shield, and the flank image shows the beam crossing the exposed Summoner footprint.

Run `.qa-evidence/R65/run_weapon_shields.py` under a managed native job against the exact Windows Dev dispatcher. Challenge the same target and real Guardian with a front cue at the contact boundary and the full Arcane Focus cadence after a flank. The controlled attack uses the approved weapon and shield compatibility mask.

| Evidence under `.qa-evidence/R65/verified-native/` | SHA-256 |
|---|---|
| `summary.json` | `69fe5682b79b7e4153b7be527de6a140d56701e10393f83156432d3298a399d1` |
| `dispatch-source.json` | `787e30aecb96b015f3fb208a733d6b6fefe4b666ec65c828ae6f619c7b9ed2af` |
| `W04-front-rendered/shield.png` | `f9ec3291965f231a0e3ad18b7134beb79bb993f5cf6f09d9250222d229e7d40a` |
| `W09-flank-rendered/shield.png` | `844b953302486d97bf6e1ab6b1b4b29d6835f1c34cae137d9b50d934b38833fa` |

The superseded run's expected-result array failed a fixture type check. The stopped process's stdout and engine log remain under `.qa-evidence/R65/verified/W04-front-headless/` as `run.log` (`0c753d452573270007fdebb611909a8096edb01cd32d93a42be98cd94ffafeec`) and `engine.log` (`dd96df5c5a5b1c7404c05516f0ab7a693001a4551c8795dc84a017df34ca40b9`). The only file inside its held scratch matches the retained engine log.

Storage job closed bd7675fc12834149942c2d5774725941 complete

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (C06 live Spear and Arcane Focus shield compatibility)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `5785c6aaf1aebf05bf3486d1af22d2adbf5ef590..05debab9ae52a5844bf4c35a54674d33b45e0d66` (tree `1de026ef3254926b0d17ae77b5bdffeb023ffc47`, branch `work/r65-c06-live-compatible-shields`). Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `C06` remains **IN PROGRESS** until this witness integrates on `dev` and C06 package closure is reconciled.

- **Scope & writer evidence audit:** Confirmed the diff adds only the three Dev fixture files (`dev/fixtures/c06_live_shield_weapon_probe.gd`, `.gd.uid`, `.tscn`), leaving all production, test and Windows Player export inputs identical to the verified R62 base. Verified all 4/4 writer SHA-256 hashes under `.qa-evidence/R65/verified-native/` verbatim on disk.
- **Independent clean-archive verification (`05debab9`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`, auto-deleted storage job `2c712d9e4a554f21a99ea830af18235e`):**
  - Exported the Windows Dev dispatcher over the clean archive and independently executed `.qa-evidence/R65/run_weapon_shields.py` across all 12 native arms (`W04`/`W09` × `front`/`flank`/`incompatible` × `headless`/`rendered`).
  - `summary.json` (`69fe5682...`), `W04-front-rendered/shield.png` (`f9ec3291...`) and `W09-flank-rendered/shield.png` (`844b9533...`) matched writer hashes byte-for-byte and pixel-for-pixel; visually inspected `W04-front`, `W09-front` and `W09-flank` renders confirming clipped Spear thrust and clipped Arcane Focus beam at the live Manifest Guardian's forward shield ring (`100 HP`), flank bypass (`80 HP` single Spear tick 2; `76 HP` four Arcane Focus ticks `2, 17, 32, 47`), incompatible mask control, and single paid commitment with same-tick repeat refusal.
- **Non-blocking limitations retained:** Controlled attacker fixture against live Manifest Guardian; authored faction shield users, `C46` weapon career acquisition and final `C06` package closure retain their downstream gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r65-live-shields/` | SHA-256 |
|---|---|
| `summary.json` | `69fe5682b79b7e4153b7be527de6a140d56701e10393f83156432d3298a399d1` |
| `W04-front-rendered/shield.png` | `f9ec3291965f231a0e3ad18b7134beb79bb993f5cf6f09d9250222d229e7d40a` |
| `W04-flank-rendered/shield.png` | `68314d78caf8acd0e67d86f5ee8976772bb62dcce267275e429db58817f5130b` |
| `W09-front-rendered/shield.png` | `03c1eda5f75a7b36e23673e5ee9fa39d8b5cfb45cf7e3f1563912079a08420dc` |
| `W09-flank-rendered/shield.png` | `844b953302486d97bf6e1ab6b1b4b29d6835f1c34cae137d9b50d934b38833fa` |
