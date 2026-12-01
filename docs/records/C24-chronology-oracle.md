# C24 Offline chronological contact vectors

## Writer claim

**VERIFIED.** Codex implemented and ran the offline `tools/qualification/c24_motion_oracle.py` on `dev`. It solves exact collinear contact for initially separated circles and checks that reversing the input order preserves each result. This is an ordinary-risk reference tool. The live chronological scheduler and interval review retain their existing gates. [Spatial authority](../TDS.md#tds-space) · [Current interval handoff](C24-motion-interval.md#review-handoff)

## Reference cases

| Case | Exact result on the logical tick |
|---|---|
| Both bodies closing | Contact at (1/2), with centers 5 and 9 |
| Frozen receiving body | Contact at (3/5) |
| Delaying velocity change at (1/4) | Contact moves from (3/5) to (5/6), which is (7/9) of the remaining interval |
| Separating velocity change at (1/4) | The stale (3/5) contact disappears |
| Independent lane at (3/4) | The delayed contact moves from before that lane to after it |
| Endpoint | Contact at exactly 1, with centers 3 and 7 |

Run `python -B tools/qualification/c24_motion_oracle.py` to repeat the assertions and emit the inputs and expectations. Place the independent pairs in separate parallel lanes for a native scheduler witness. The supplied velocities are fixture inputs. Native collision response, ties, pose publication and creature consequences require their own evidence. `.qa-evidence/R21/c24-motion-oracle/chronology.json` hashes to `a0439c68d980b937caf99317ef80b5ade3f780154111199c55cf8f71fb73279a`.
