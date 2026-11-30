# WP25 Native final-arena countdown

## Independent review handoff

**REVIEW REQUIRED.** Codex released the Dev-only final-arena scene and verifier at `74ffc121d2245ca79e7b5ef9b2ebc679682c29d3..0ed044d8e8fb8641416c50ba56ec1c2a7a394ef2` on `dev` to the assigned non-writing reviewer. The approved native gateways and R12 preparation clock supply the handoff to the arena. [WP25](../IMPLEMENTATION_PLAN.md#wp25) · [Preparation clock approval](WP25-arena-preparation.md#independent-r12-arena-preparation-clock-review-890ea5b)

Pinned Godot 4.7 cold import, **526/526 GUT with 25,170 assertions**, the 293-file Player pack audit and isolated Player boot passed. Four native Windows Dev runs used authenticated host and guest processes. Entry at tick 8 through the Observatory put the deadline at 608. Entry at 90,000 through the normal gateway put the deadline at 90,600. The host reported one remaining tick at entry plus 599 and zero at plus 600 and 601. The host had also checked 600 remaining at entry and 599 after the first acknowledged arena move. Each headless receipt matched its rendered counterpart.

The first attempted currency settlement was refused. Entry and preparation waited while the body remained in the Garden. Retry settled 17 common currency in one generation and published arena epoch 3. The guest received the initial move acknowledgement, sent a stop input, and decoded the three final arena views. The host stayed down at `[124, 128]` with its original body deadline. The guest stayed at `[149, 128]`. Both inspected renders show that pair one closed tick after the deadline. The four original gateway regression runs matched the extended fixture's arrival payloads. The exact verifier accepted a saved original and rejected five mutations covering premature or late readiness, the missing inclusive sample, a moved corpse, and a stale early marker.

Cold-import the exact archive, run GUT and audit the Player. Export Windows Dev with `res://dev/fixtures/wp25_native_countdown_probe.tscn` as the disposable entry and run `python -B tools/qualification/verify_wp25_native_countdown.py <exe> <fresh-dir>`. For separate repeats, use `--arm early --rendered` or `--arm normal`. Challenge the inclusive deadline, retained body wait, storage refusal and guest phase visibility. The witness uses staged gateway approaches and a controlled transported body. Ordinary playable entry, authored event outcomes, Creator activation and original-host recovery remain in their own scopes.

The [registered trial correction](WP25-gateway-trials.md#wp25-gt1-correction-writer-claim) `0912981` retains its R17 assignment. `git merge-tree --write-tree --name-only` reported the existing overlap in `wp25_native_gateway_probe.gd` on `dev` both before and after this candidate. Its eventual integration must compose that parent fixture and rerun both gateway witness families.

The 88-file manifest at `.qa-evidence/WP25/native-countdown-0ed044d/evidence.sha256` hashes to `f10389441293a245bcd1f7e58d53015b0e7c764848120e9d4cbfb9ffb9b4e0e1`. The normal and early receipts hash to `e64c5e01367ae422fef896a82d90b097fe47388a7a9c868cce1da0a077b28a73` and `f067124260d3ac82fdaf00fc6812223bc8430d6cf6a85e7778139f6db823668d` respectively. `receipt-controls.log` hashes to `fc804f5ed76027224cb40980e0651f43b9f9a2e085e9cfe7df4bd256359c63db`.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `74ffc121d2245ca79e7b5ef9b2ebc679682c29d3` → `0ed044d8e8fb8641416c50ba56ec1c2a7a394ef2`. Normal and early entry crossed the same inclusive 600-step boundary with the guest and body retained. [Independent evidence and scope](R17-R18-independent-review.md#countdown)
