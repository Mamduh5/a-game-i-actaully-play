# WP18 Native rescue in generated optional realms

## Independent review handoff

**REVIEW REQUIRED.** Codex completed the generated-realm witness at `61d6a560661435b85cb220827cfb10be73a643da..71ba70c97194686f98d3b6c7614fb9ed1d9a60b9` on `dev` and released it to the assigned non-writing reviewer. It extends the approved Silent Garden rescue paths in the Dev fixtures and checks the requested realm and seat roles in the verifier. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [Interrupted rescue](WP18-interrupted-rescue.md) · [Host rescue](WP18-host-rescue.md)

Pinned Godot 4.7 cold import, **525/525 GUT with 25,137 assertions**, the 293-file Player audit and isolated Player boot passed. **24 native Windows Dev runs** exercised uninterrupted guest rescue, interrupted guest rescue and host rescue of the guest across the four generated optional realms at seed 2507. The host and guest ran in separate authenticated processes. All 12 headless and rendered receipt pairs matched. The three Silent Garden receipts also matched the established bytes.

| Realm | Original body and revival position |
|---|---|
| Silent Garden | `[197, 384]` |
| Inverted Archive | `[197, 384]` |
| Hall of Echoes | `[453, 384]` |
| Fractured Beyond | `[197, 128]` |

The guardian killed the target at tick 70. The body was ready at 370. Privacy held across realms, and an interaction at 69 units was refused. Each channel began at 422 after the approach to 20 units. Uninterrupted channels finished at 541. In the interrupted arm, the guest retained 120 progress units at 452 and resumed at 464. That channel finished at 553. Revival restored 6 HP at the original position on life 2. The rendered Hall of Echoes guest views show the downed body and its revived marker at the same position. The interrupted Archive view shows both living seats after rescue. All 36 rendered captures decoded at 960×540. Engine diagnostics stayed within the established host mbedTLS drain site.

The reverse-scene run with the guest-rescue verifier mode reached a completed native exchange and produced a refused receipt with the actual host rescuer and guest target. The candidate driver also accepted all eight saved walk-return inputs from the independently approved `dfd3697` witness. The isolated return-verifier correction `76cef4957723a0a5b4977537171fe4fc68e614bc` retains its separate assignment.

Cold-import the exact archive, run GUT and audit the Player. Export the disposable Windows Dev entry `res://dev/fixtures/wp18_native_rescue_probe.tscn`. Run `python -B tools/qualification/verify_wp25_native_passage.py <exe> <fresh-dir> --rescue --realm hall_of_echoes` and repeat with `--interrupt-rescue`. For host rescue, export `res://dev/fixtures/wp18_native_host_rescue_probe.tscn` and add `--host-rescue`. Use a fresh directory with `--rendered` for each visual control. Challenge the opposite direction without its flag, range refusal, inclusive waiting, interrupted progress, and recipient scope. Each run uses a controlled guardian and one rescuer. Additional rescuers, authored-world replay, rescue under dense full load, and NF-04 remain open. Event advancement stays disabled and WP27/C27 stay gated.

The 248-file manifest at `.qa-evidence/WP18/rescue-realms-71ba70c/evidence.sha256` hashes to `d4f9c1d5ec6d87ec0524f1f060c672d24e74cdb650df79dfbda98c24eaa87d0f`. `matrix-summary.json` hashes to `996d6aae23eb115d7d0afe8593a85c7aba576b08f2a9faba72f8923674d4e5a8`. `rejected-reversed-role/receipt.json` hashes to `25fb9cf7e3964e5318538db1868993056e25c6c7af35d129de2ed94bdb35cd5d`. `return-replay.log` hashes to `6d9967483275647c698b37939060fdbf3bec7a84ccebe09dc5395d295fb07e34`.
