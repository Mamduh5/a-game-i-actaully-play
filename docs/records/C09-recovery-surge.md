# C09 Recovery Surge

Codex owns the P07 rank-five crossing, cooldown and temporary conversion rate on `work/c09-recovery-surge` from R12 integration `8c690f79beed63ec735a208b1c2ce61250eb35fc`. Antigravity/Gemini independently reviews. This uses the reviewed Survival Instinct rate, actual HP posting and finite passive recovery limit. [P07](../GDS.md#catalog-p07) · [C09](../IMPLEMENTATION_PLAN.md#c09)

Compare the exact threshold, a near miss, re-crossing before and on the cooldown boundary, the last active tick, a lethal hit, and paid HP. Verify that the increased rate applies only to eligible HP damage. The GDS records the provisional values for later owner playtesting. Evolutions, ordinary encounter acquisition and separate native peer coverage remain open.

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews `8c690f79beed63ec735a208b1c2ce61250eb35fc..cf5cafd84569e5be88ab1e420b58aa665ac88426` on `work/c09-recovery-surge`. Challenge the exact HP crossing with equal displayed values on opposite sides, a paid HP crossing, the final active tick, re-entry on the first cooldown-eligible tick, and life reset. Confirm the temporary conversion still requires eligible actual damage and respects the existing finite per-hit maximum.

The exact archived source passed a cold Godot 4.7 import and all 488 GUT tests (21,359 assertions). The native Player export passed the 281-file pack audit and boot. All five Windows Development scenarios passed headless and rendered with matching receipts. In `surge`, incoming damage reached 25 HP at tick 7. HP remained there until the outgoing Sword hit at tick 61, when HP reached 36.50. The rank-four control recovered to 33.05. The above-threshold rank-five control started the hit at 26 and recovered to 34.05. The rendered frame shows 36.50 HP. The `four` and `critical` receipts also match the independently reviewed R12 controls.

Evidence is under `.qa-evidence/C09/survival-instinct-cf5cafd-r14/`. The 50-file SHA-256 manifest digest is `722b2b8de158c2b258d4b3f4d69af608e0842165397bce8cc2cdbd0028a231b0`. GUT XML digest is `c0ac699c9d0f6c34ad0d9be41030518c6a12dc2419cd599d3b51375544b5dcd7`. Re-run the repository import and GUT wrappers against the exact candidate and export the P07 development probe with arms `surge`, `above`, `no-surge`, `critical` and `four`. Values remain provisional for later playtesting. Ordinary acquisition, evolutions, and separate peer coverage remain open.
