# WP32 starter encounter health bars

## Writer claim

Codex owns the StarterEncounterView presentation correction on `dev` from `c3fa2c61b838f541ba717d225446c37a4d18a89e`. The ordinary armored creature in the Deepening Cracks tick-181 capture had an overhead HP bar. The GDS reserves enemy overhead bars for regional bosses. The starter encounter currently projects ordinary hostiles and party members. Check the hostile and player pixels against the same native input and the same closed HP receipts. [GDS §24](../GDS.md#gds-presentation) · [Fracture capture](C09-deepening-cracks.md#independent-review-handoff)

## Integrated presentation correction

**VERIFIED on dev** at `092f11786139c0a7466634c9046e008136016603` against `c3fa2c61b838f541ba717d225446c37a4d18a89e`. Codex applied the ordinary-risk presentation disposition. The two-line renderer change stops before the health bar draw for ordinary hostiles, after their body, selection and Chill markers. Both party seats retain overhead HP. The shared view payload and combat calculation are identical across this diff. Regional boss overhead bars and the final boss HUD are scheduled with their own content.

- Compared the exact parent and corrected Windows Dev exports with the same armored creature on seed 3207. Rank two at tick 61 and ranks three/four at tick 181 differ at exactly 150 pixels apiece, the 30 by 5 rectangle at (337, 181) formerly occupied by the enemy HP bar. Every other pixel matched on those frames. The covered frame matched in full. All four machine-readable combat receipts were byte-identical between parent and correction.
- Both native loopback roles passed the existing WP32 verifier on the corrected candidate, with 189 matched host projections in the Bow-host run and 186 in the Sword-host run. Inspected the guest and host warning frames showing two friendly HP bars, ordinary enemies without bars and the attack telegraph. The clean archive passed 467/467 GUT with 20,396 assertions, the 277-file Player exclusion audit, and isolated Player boot on Godot `4.7.stable.official.5b4e0cb0f`.
- Reproduce by exporting the Fracture probe on both exact archives and comparing the four receipt/PNG pairs at 960 by 540 per the Deepening Cracks handoff. The pixel comparison and replay script are retained with the evidence. Export `res://dev/fixtures/wp32_peer_encounter.tscn` as Windows Dev's entry on the corrected archive and run `python -B tools/qualification/verify_wp32_peers.py <exe> <fresh-directory>`.

The relative filenames and SHA-256 digests of the logs, receipts, captures and pack manifest are in `.qa-evidence/WP32/health-bars-092f117/evidence.sha256` (55 files, SHA-256 `2142e7dcd73b93a98d5fa7c897d47af1bf321ffe475136175b4c5e451f1bd0a4`).

## Independent R12 ordinary-enemy health bar confirmation (092f117)

- **Reviewer:** Antigravity/Gemini.
- **Confirmed revision:** `dev` `c3fa2c6..092f117` (ordinary-risk presentation correction, verified at `dev` `f31f4f0`).
- **Verdict:** **`ORDINARY-RISK CORRECTION CONFIRMED`** (confirmed `.qa-evidence/WP32/health-bars-092f117/evidence.sha256` and all **55/55** listed artifact digests on disk; independently re-ran `verify_wp32_peers.py` on clean archive `f31f4f0` with both host/guest roles passing and visually inspected `host-sword/host/warning.png`, `host-sword/guest/warning.png`, and `c09-deepening-cracks/four-rendered/fracture-181.png`, confirming player overhead HP bars remain visible while ordinary starter enemies omit overhead HP bars).

| File under `.qa-evidence/r12-review/` | SHA-256 |
|---|---|
| `dev-f31f4f0/gut-unit.xml` | `169bdf2d7e39f00ba0eb771b6b8afc0e7f4a1e8af19c2c77351bf00da3f38315` |
| `wp32-health-bars/peers-default/receipt.json` | `299bc9f4f8e9fd6a8a20922c1d3be3f3f01a5af0905e4739ef96deb9e8335560` |
| `wp32-health-bars/peers-default/host-sword/host/warning.png` | `74bd8722d6c20827493a0aa95f06b3b18d4d793d38c563e18b7dcf5b3a67fe44` |
| `wp32-health-bars/peers-default/host-sword/guest/warning.png` | `bea275e6270b3146df202ceb8db75404aae611837f9fe9348ddf4c8f499dc2fb` |
