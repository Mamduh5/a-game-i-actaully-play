# C07 Cinder Transfer across native seats

## Independent disposition (2026-11-30)

**CHANGES REQUIRED** · temporary Codex reviewer · base `f489e807ba0e70531427f83b026c18a789f80c06`, tested head `e432e46d22f5a112a1ef7305c6ca18244a9e57a6`.

Exact cold import, 489/489 declared GUT cases and Windows Player audit and boot passed. The six successful headless/rendered pairs matched after retries. In both caster roles, the clear arm reduced the receiver to 96.5 HP at tick 121 with the Burn cue. Tangency and Force-only kept the receiver at 100 HP. The reviewed guest-caster captures show the difference in receiver placement. Independent copied-log controls refused a missing final sample and changed caster.

**C07-CT1 (Medium, native witness timeout).** The first clear and tangent guest-caster rendered attempts failed the host verdict after both processes recorded the correct samples through tick 242 and the host recorded one orderly departure. The guest passed in both attempts. Each repeated arm passed. The Cinder fixture uses the base session probe's seven-second wall-clock deadline for both admission and the full rendered observation through host drain. The exact export reproduced the same host-only failure with a 250 ms delay after host readiness, a 2.222-second launch gap. Both peers agreed at tick 242 and the host recorded one departure, no seat loss and only scoped drain diagnostics. The no-delay control completed and drained. Delays of 2.45 and 2.65 seconds stopped after the tick-61 sample and before departure. Give the Dev observation and drain their own bounded time after admission, and repeat the full matrix and delayed-start controls on the correction. The existing solo RP08 production approval stands. This native witness awaits a reliable pass.

See `peer-cinder/native-summary.json`, `deadline-near-boundary.json`, `guest-clear-rendered/receipt.json` and `retry/guest-tangent-rendered-1/receipt.json` in that directory. Run the original matrix and `cinder_resume_review.py` for the retries, then `cinder_deadline_review.py` for the near-boundary control.

Evidence paths in this disposition are relative to `.qa-evidence/temporary-codex-review-2026-11-30/`. [Reviewer evidence and source commits](R13-R16-independent-review.md#evidence-and-provenance) · [Original disposition](TEMP-CODEX-REVIEW-2026-11-30.md#c07-cinder-transfer-across-native-seats)

## C07-CT1 correction writer claim

**IN PROGRESS.** Codex owns the Dev fixture deadlines and delayed guest control on `work/c07-cinder-peers` from `e432e46d22f5a112a1ef7305c6ca18244a9e57a6`. Preserve the production admission window. Start bounded observation after admission and a bounded drain after leave. Repeat all caster and control arms plus the delayed rendered guest cases before re-review.

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the controlled native RP08 qualification on `work/c07-cinder-peers` from the approved Cinder Transfer and WP32 interfaces on `dev`. Scope covers the development witness and driver using the existing authenticated session, host encounter and recipient views. [C07](../IMPLEMENTATION_PLAN.md#c07) · [Approved RP08 checkpoint](C07-cinder-transfer.md#independent-r12-cinder-transfer-review-f8469d2)

## Independent review handoff

**Writer verification complete.** The original review handoff to Antigravity/Gemini covered `f489e807ba0e70531427f83b026c18a789f80c06..e432e46d22f5a112a1ef7305c6ca18244a9e57a6`. The independently approved RP08 production code supplies the only outcome. The Dev fixture advances the fixed-step starter encounter on the authenticated host after the guest's admitted command. Each guest decodes the host's actual recipient view. The host verifies the exact seat that owned every strike and Burn tick.

The exact archive passed pinned Godot 4.7 stable `5b4e0cb0f` cold import, **489/489 GUT** and the **281-file Windows Player** exclusion audit and isolated boot. All **12 native peer runs** passed. The clear arm in either role applied one receiver Burn at tick 121, lowered the receiver from 100 to **96.5 HP**, and showed the Burn cue on that tick. The donor retained its ticks at 61, 121, 181 and 241. The tangency and Force-only controls kept the receiver at 100 HP with no receiver Burn. Headless and rendered receipts matched byte for byte in all six role and arm pairs. The inspected 960×540 clear and tangent screenshots show the real recipient view and the differing placement of the two targets. Host teardown emitted the existing scoped WP06 diagnostic.

Reproduce with clean import and full GUT, isolated profiles and `GODOT_MCP_RUNTIME=off`. Export `res://dev/fixtures/c07_cinder_peer_probe.tscn` as a disposable Windows Dev entry. Run `python -B tools/qualification/verify_c07_cinder_peers.py <exe> <fresh-dir> --caster host --arm clear`. Repeat for each caster (`host`, `guest`) and arm (`clear`, `tangent`, `force`) with separate directories in headless mode and with `--rendered`. Compare `C07_CINDER_PEER`, `receipt.json` and the rendered tick-121 captures. Challenge the switched ownership, the tangent receiver and renderer parity.

This is controlled native loopback with preselected rune ownership. The C07 career acquisition route, the other rune pairs across native seats and dense load qualification retain their separate scope.

Evidence is under `.qa-evidence/C07/cinder-peers-e432e46/`. The 113-file `evidence.sha256` manifest hashes to `5feb662cf8403fbbaaff3fbad7fde3af51dbf3d08d422245e8bfaf278110d706`.

| File | SHA-256 |
|---|---|
| `matrix.json` | `787734189e9b8ad5ae2ecc31d57479d952b62b867de671b75e985d54f2c0c440` |
| `gut.xml` | `29732aee4bb3da3319c979d61343a5c28a35023974ed7e716f150e887ea87225` |
| `player-manifest.txt` | `c2c0ac4898c4af5e002ea27d7000d3c77f7515fd10b757a0dcd8002c97031716` |
| `rendered-host-clear/cinder-121.png` | `48d78608e39d7c58aaf2404c564c3ccb1d43d160709aac95b4f98bce73d01a30` |
| `rendered-host-tangent/cinder-121.png` | `a73ce06b1253a6cc91eeda82df3f18231db839a074cdc84000ea34bd49835778` |
