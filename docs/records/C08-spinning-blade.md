# C08 Spinning Blade orbit

**REVIEW REQUIRED.** Codex completed writer qualification of P01 physical delivery through rank five. C08 remains in progress. The implementation and provisional O08 values are on the isolated branch. [P01](../GDS.md#catalog-p01) and [C08](../IMPLEMENTATION_PLAN.md#c08)

## Independent review handoff

Antigravity/Gemini reviews `8c690f79beed63ec735a208b1c2ce61250eb35fc..9c7a1ffdf00636387a2e0c7089ef0336ad0740cb` on `work/c08-spinning-blade`. Challenge a compound target overlapping both blades, a denied payment at the next revolution, owner death and revival while a surviving target is still cooling down, and guest disconnection during a paid revolution. The same target life has one exact contact interval across both blades and successive revolutions. Test cover, personal movement, two distinct recipients and the capped speed gain and decay. Independently confirm the Blade cue yields at the recipient packet budget.

Fresh archive, pinned Godot 4.7, cold import, **489/489 GUT and 21,792 assertions**. Two overlapping compound enemies each took one hit on ticks 1, 25, 49, 73 and 97 when 10 mana funded two four-mana revolutions. Increasing the price to six funded one revolution and left four mana. Revival at tick 8 preserved the first eligible repeat at 25. With control lost on tick 2 and restored on 85, the first paid cycle completed and the next attack occurred at 121. The 283-file Windows Player passed pack audit and boot.

Export Windows Dev with `res://dev/fixtures/c08_orbit_probe.tscn`. Run each arm with isolated profiles, `--fixed-fps 60 -- <arm> <existing-capture-directory>`, headless and rendered at 960x540. All nine receipt pairs matched byte for byte.

| Arms | Observations |
|---|---|
| empty, moving, plain | The target-free blade continued rotating at radius 42. The moving owner's Y advanced from 128 to 144.67 with the same relative orbit. The unlearned control produced zero blades and two ordinary Sword hits. |
| one, two, twin, four | Single blades contacted at 1 and 58. Twin Blades hit at 1, 28, 58 and 88. Rank damage was 10, 12, 12 and 14. The tick-8 Twin capture shows the two blades on opposite sides of the owner. |
| covered | Solid cover prevented blade and Sword damage. Recipient cues hid the screened blade positions. |
| momentum | Rank five hit at 1, 25, 64, 98 and 128. Orbital speed reached twice its base. Removing the enemy at 155 allowed the speed to return to base. |

The 78-file manifest at `.qa-evidence/C08/orbit-9c7a1ff-r14/evidence.sha256` has SHA-256 `c158390714cf866ab9e3ee2e2b254840351da8629b26587235c0d69bde0c6e83`. The fixture uses a prepared reward queue and one process encoding and reading a guest view. Complete weapon/rune inheritance, the conditional Sword third-attack counter, the Battle Tempo bridge, evolutions, ordinary acquisition, independent peers and balance evaluation remain open. Retain the existing P05 and P10 review assignments when preparing eventual integration.
