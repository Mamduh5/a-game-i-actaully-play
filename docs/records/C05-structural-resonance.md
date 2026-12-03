# C05 Structural Resonance

**REVIEW REQUIRED.** Codex releases the Architect's live Structural Resonance on `work/r52-c05-structural-resonance`. Base `67c9ebaeccf8b6a62a833dcb5df8918033fe8663`, candidate `0e22f4f279296fe1d0646765fcac9d089fa32f5e`, tree `3bb5f3c1f2dcb8be65de5a820eafe4592f5c559f`. Antigravity/Gemini independently reviews contact eligibility, causality and persistence.

Each live formation member owns its charge and original caster life. A hostile attack that contacts the member, an eligible intercepted hostile attack, a real object impact or the Architect's own enemy displacement into that member can add one charge per contact. Durability settles at its captured boundary. At three charges a surviving member spends them and schedules one magical burst on the following tick. The pulse is capped at one pending per member, samples exposed hostile footprints within 48 units and deals 30 base magical damage without force. The optional recipient cue uses the same realm visibility checks as formation placement. Recast, expiry and destruction remove the affected members.

The checkpoint restores each surviving member's charge, active pending pulse and original caster life. An older record without resonance fields restores at zero charge with the existing legacy life default. The three-charge threshold, pulse radius, next-step timing and one-unit minimum normal approach are provisional under OWNER-T04. Owner playtest tuning is still due. [H09](../GDS.md#catalog-h09) · [C05](../IMPLEMENTATION_PLAN.md#c05) · [Formation disposition](C05-living-formation.md#independent-r20-antigravity-disposition)

## Writer verification

- Godot 4.7 ran 673/673 GUT cases across the exact expected 73-script inventory, with 33,723 assertions, at `90351eba60445f75788b1b4f20ba0e35e3b6da23`. The final commit changes only a Dev fixture's static attribute type. GUT covers original caster and sibling isolation, a resting creature and resting movable crate, actual collision, three captured hostile hits, a round trip of a partially charged and a pending member, malformed restore, and the existing safe recast and route controls.
- The final 327-file Windows Player release audit and isolated boot passed. A separate Windows Dev fixture executed normal manual and movement commands and decoded the serialized recipient view. Headless and rendered runs matched tick 10 and all three targets. The intercepting member retained 28 durability, the other members retained 40 in the automated control, and the player's HP stayed at 100. The pulse never supplied displacement. Native normal placement, rescue protection and recast controls also passed.
- Earlier interception fixture coordinates were inside safe route clearance. The corrected control uses verified legal positions and still sends all three strikes through the same member. The first Dev export found a fixture type-inference error. Its log remains available and the final exact fixture passed. The native witness prepares H09 in one process and exercises a serialized recipient. Separate native peer play, ordinary career discovery and final-arena integration keep their own gates.

Rebuild with `.qa-evidence/R52/run_resonance_native.py` in managed scratch and verify the hashes below. Independently challenge imminent destruction at threshold, hostile area versus interception, retained contact replay, positive approach versus tangency, caster death/revival, and a second Architect's footprint. Repeat formation recast and the C24 kinetic chronology controls.

| Evidence under `.qa-evidence/R52/` | SHA-256 |
|---|---|
| `route-safe/gut.xml` | `3a680969fd0f2a42e72bca7a29222df38c810e3800633ac5a17ed34172fca374` |
| `native-corrected/player-manifest.txt` | `474ba40bd4abdfb55f405a9bf9688a3e522e8253709f0463d5c34ef7d15735ec` |
| `native-corrected/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-corrected/player-identity.json` | `6eb19429cd7b5e2a645bbb4f07e0db227f9e3724d0a062cf26f37dba8b8a97c1` |
| `native-corrected/fixture-identity.json` | `4da837a311f0daefc8fc3827dfba08e7025ed0ecef689977037f920503181b26` |
| `native-corrected/summary.json` | `df9526741172ec835b51972febaeacb7ddb807aff6d8090639eff5ed9c2c15f4` |
| `native-corrected/resonance/rendered/formation.png` | `bd9d2f1192b52178e483b653fb56ff62ca75b6f8cb4d400995a0a537862c17da` |
| `native/fixture-export.log` | `60253b3f94f4ee24e1a0dd0d07a368ceae7711bcc0f363757558b16ccdc6b7ba` |

Superseded GUT, export and the exact native execution have stopped. Earlier JUnit, runtime and export diagnostics are retained. Release and fixture binaries remain in their scoped evidence directories.

Storage job closed 1ccc902bf80045a3af2b2e41ec3f17e6 complete

Storage job closed 861552399e0e476396c2302d3db455b8 complete

Storage job closed f65bd45def6347f8ac9c3d428e7da660 complete

Storage job closed 2e71560c11f84fa8a0bf8a5117cc76f8 complete
