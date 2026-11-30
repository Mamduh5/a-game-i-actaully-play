# WP18 Native rescue in generated optional realms

## Independent review handoff

**REVIEW REQUIRED.** Codex released the generated-realm fixture range `61d6a560661435b85cb220827cfb10be73a643da..71ba70c97194686f98d3b6c7614fb9ed1d9a60b9` and the role verifier correction `ec4b8eab8d80d909f19372b4d0248aa8e8875019..de6222fea30dcf6d56b33eb0c1c7967a2da0c7c7` on `dev` to the assigned non-writing reviewer. The exact combined review head is `de6222fea30dcf6d56b33eb0c1c7967a2da0c7c7`. The intervening C24 production source retains its own review. [WP18](../IMPLEMENTATION_PLAN.md#wp18) · [Interrupted rescue](WP18-interrupted-rescue.md) · [Host rescue](WP18-host-rescue.md)

At the corrected head, pinned Godot 4.7 cold import, **526/526 GUT with 25,170 assertions**, the 293-file Player audit and isolated Player boot passed. **24 fresh native Windows Dev runs** exercised uninterrupted guest rescue, interrupted guest rescue and host rescue of the guest across the four generated optional realms at seed 2507. The host and guest ran in separate authenticated processes. All 12 headless and rendered pairs matched, with all 24 receipts identical to the preceding candidate. The three Silent Garden receipts also matched their established bytes.

| Realm | Original body and revival position |
|---|---|
| Silent Garden | `[197, 384]` |
| Inverted Archive | `[197, 384]` |
| Hall of Echoes | `[453, 384]` |
| Fractured Beyond | `[197, 128]` |

The guardian killed the target at tick 70. The body was ready at 370. Privacy held across realms, and an interaction at 69 units was refused. Each channel began at 422 after the approach to 20 units. Uninterrupted channels finished at 541. In the interrupted arm, the guest retained 120 progress units at 452 and resumed at 464. That channel finished at 553. Revival restored 6 HP at the original position on life 2. The rendered Hall of Echoes guest views show the downed body and its revived marker at the same position. The interrupted Archive view shows both living seats after rescue. All 36 rendered captures decoded at 960×540. Engine diagnostics stayed within the established host mbedTLS drain site.

At `71ba70c`, the Hall of Echoes reverse-scene run with the guest-rescue mode was refused, but the same counterexample in the Silent Garden produced `passed=true` with the actual host rescuer and guest target. Both peers had exited successfully. The original wrong-mode receipt is `.qa-evidence/WP18/garden-reversed-default-71ba70c/receipt.json`, SHA-256 `6d2e650be0309bf662daf8bf05cd3ff1bf52cd923036f11f4ae83143bdb5b951`. The corrected verifier checks the expected body coordinates in every realm. It recognizes the original unlabeled Garden guest-rescuer schema and requires exact target/rescuer labels and the existing native acknowledgements for the reversed direction. Fresh runs of both wrong-mode cases reached completed native exchanges and were refused. Saved receipt controls accepted all 12 valid scopes and rejected eight opposing direction, role, realm, coordinate or acknowledgement tests.

The candidate driver also accepted all eight saved walk-return inputs from the independently approved `dfd3697` witness. The isolated return-verifier correction `76cef4957723a0a5b4977537171fe4fc68e614bc` retains its separate assignment.

Cold-import the exact archive, run GUT and audit the Player. Export the disposable Windows Dev entry `res://dev/fixtures/wp18_native_rescue_probe.tscn`. Run `python -B tools/qualification/verify_wp25_native_passage.py <exe> <fresh-dir> --rescue --realm hall_of_echoes` and repeat with `--interrupt-rescue`. For host rescue, export `res://dev/fixtures/wp18_native_host_rescue_probe.tscn` and add `--host-rescue`. Use a fresh directory with `--rendered` for each visual control. Challenge the opposite direction without its flag, range refusal, inclusive waiting, interrupted progress, and recipient scope. Each run uses a controlled guardian and one rescuer. Additional rescuers, authored-world replay, rescue under dense full load, and NF-04 remain open. Event advancement stays disabled and WP27/C27 stay gated.

The 258-file corrected-head manifest at `.qa-evidence/WP18/rescue-roles-de6222f/evidence.sha256` hashes to `8cac5bb3f81deb27429992867d6a4ab09931f29819e797b0cc6331dd295ed5fc`. The `matrix-summary.json` digest is `996d6aae23eb115d7d0afe8593a85c7aba576b08f2a9faba72f8923674d4e5a8`. The refused Garden receipt at `rejected-reversed-garden/receipt.json` hashes to `a002d8e34e7463b138a887e82ef910999f1f37cc68e707364c66665a5e4f12d9`. `scope-controls.log` hashes to `e8cf7e210d4f83374003c32ffd2502f7c44740ce2fcaa8d495759b245b3646e5`. The 248-file original witness manifest under `.qa-evidence/WP18/rescue-realms-71ba70c/` retains digest `d4f9c1d5ec6d87ec0524f1f060c672d24e74cdb650df79dfbda98c24eaa87d0f`.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `61d6a560661435b85cb220827cfb10be73a643da` → `de6222fea30dcf6d56b33eb0c1c7967a2da0c7c7`. Both real rescue directions, interruption and wrong-mode refusal were reproduced. [Independent evidence and scope](R17-R18-independent-review.md#rescue)
