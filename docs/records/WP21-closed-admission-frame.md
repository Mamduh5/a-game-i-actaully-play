# WP21 Closed input admission frames

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the closed admission frame in `src/run/run_authority.gd`, its authority tests and the native normal gateway witness from `dev` `2d85037d33add01731843703bcf063ceab75b1c9` on `work/r23-wp21-closed-admission`. Antigravity/Gemini independently reviews. The R22 accepted command decoder and the R23 solo reward receipt retain their own review scopes.

Record each closed input tick's original epoch, accepted commands, conflict and overflow facts, and both seat sequence watermarks before realm or connection retirement can change them. Preserve an explicit idle tick and keep the previous frame visible while a later tick waits. A restored boundary without the original accepted commands supplies no frame. Verify the old epoch's interact on native normal gateway entry. Full durable interval proof, replay, and signed issuance retain their gates. [Recovery image](../TDS.md#tds-host) · [Accepted command](WP21-accepted-command-receipt.md) · [Reward input](WP21-reward-input-receipt.md)

## Independent review handoff

**REVIEW REQUIRED.** Review `2d85037d33add01731843703bcf063ceab75b1c9..a4d4b2fbdeff3f41b44a9ce1b8b3f373e8238846`. `RunAuthority.closed_input_frame()` exposes the detached accepted facts and primary/reliable watermarks of the admitted batch at its original epoch. The batch captures the watermarks before resolving the tick. The existing observation, movement acknowledgement, checkpoint and restore formats retain their established behavior.

Pinned cold import, **610/610 GUT with 31,653 assertions**, the 319-resource Windows Player pack audit and isolated boot passed. The focused case sends independent primary and reliable commands, conflicting sequence `9007199254740993` on each stream, and a second seat that exceeds the queue limit. It retires the reliable stream during a held close and verifies that the closed frame still records the conflicted sequence in both domains. The following idle frame records the reset reliable stream. The test also changes a detached copy, holds a subsequent tick, and verifies that checkpoint restoration does not fabricate an admission frame.

Windows Dev headless and rendered used ordinary inputs through the playable normal gateway after the controlled clock setup. Each recorded overworld Interact sequence 17 at input epoch one and transferred at epoch two. Entry was at ticks 90022 and 90024 respectively. The 600-tick deadlines and the final `[1, 0, 0]` countdown samples matched. The early and out-of-reach interactions were refused. The inspected rendered capture shows ten seconds of preparation and the portable reward affordance after transfer. The cold wallet reads matched each run's own settled balance of nine and six common with clear activity markers.

Reproduce pinned import/GUT and `test_closed_input_frame_preserves_conflicted_watermarks_before_stream_retirement`. Export Windows Dev `res://dev/fixtures/wp25_live_normal_gateway_probe.tscn` and repeat its [headless, rendered and cold-read arms](WP25-live-normal-gateway.md#independent-review-handoff). The `WP21_ADMISSION_FRAME` marker reports the epoch before transfer. Challenge a reliable-stream retirement after an admission batch is held and before its publication. Durable stream retirement events, complete suffix replay, signed issuance and original authority recovery retain their gates.

| Evidence under `.qa-evidence/R23/admission/` | SHA-256 |
|---|---|
| `writer-evidence.sha256` (25 files) | `21a8cbd8aab538c3f1777efe11b76c1f17d63db874fa9227d26d3e7b9014a343` |
| `gut.xml` | `f86ce98d070cfb85ffe74c2e4f3d0d95262805eb98d4072072f6ff5206e9eb93` |
| `native-summary.json` | `fdfc9c4b5eade588053cc061ffd26ff697d1e487dff6c35a59d4a4ac20366e86` |
| `rendered/preparation.png` | `21af21db27fdb06e2e0eeede0c86261cf32d1f907dda2a0d702684a689e026d6` |
