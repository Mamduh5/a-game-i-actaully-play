# C08 Ricochet Shard Echo

**R126 REVIEW REQUIRED.** Codex releases `918df0cc66419416f6fbb0e32f543719a5f31ad0..7a554707d4fe0f28f186ddba5f33eb899d9d5085` (tree `323825a51d40d82ef4bc37f5fe195be5d6f8e30b`) on `work/r126-c08-ricochet-echo` to Antigravity/Gemini. The checkpoint covers original Shard and splinter qualification, copied flight geometry and ordinary payment. [C08](../IMPLEMENTATION_PLAN.md#c08) · [Echo Strike](../GDS.md#catalog-p10)

The first closed hostile debit group from a paid Shard reserves one copy. It can qualify on the original splinter alone. The copy uses the snapshotted launch position, reach and damage phases and starts fresh contact, range and reflection counts. Both flights call the same certified contact and fixed-terrain reflection logic. Slot 20 distinguishes the copied flight and its splinter from the original. Rank five can choose a clear known hostile at release. The common payment gate preserves same-life release after death and rejects a replaced life or visit.

Pinned import, **768/768 GUT with 45,162 assertions**, the **343-file Windows Player exclusion audit** and isolated boot passed. In both authenticated caster roles the original hit at ticks 17 and 23. The clear copy launched on tick 41 and hit at ticks 49 and 55. The direct target ended at 52 HP and the splinter target at 89.50 HP. Cover introduced on tick 32 stopped the copy before either target. Headless and rendered receipts matched for all four cases. The tick-53 guest capture shows both spectral projectiles in the clear lane. Unit checks covered scaled rebound and splinter damage, a sole splinter debit, adaptive targeting from the captured origin, and replacement before release and during flight.

Reproduce with `.qa-evidence/R126/verify_exact.ps1` on the exact candidate using the reviewer role and a new output path. Challenge tied primary and splinter contacts, rank changes between payment and qualification, and a visit change during the countdown. Composition with other pending Echo checkpoints and owner balance evaluation retain their gates.

| File under `.qa-evidence/R126/7a55470/` | SHA-256 |
|---|---|
| `gut.xml` | `dc81b60800883e79192113b5e692bb4e1c23e16b7230d0bf1d1489857626838c` |
| `ricochet-echo-peer-matrix.json` | `883732c1a0756b3ab808a9dd96483e1a1de0aa57cb65f8cbc6296ff19f6e176b` |
| `dispatch-source.json` | `91f10cbf31a1b70ade2810e80ad2faa20e26bdbc55b832e31383788785eedcbb` |
| `player-manifest.txt` | `465cda2c6370bd9598ce39d7a86638d6c5c19b2e34e3180609228074b448c43c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `guest-clear-rendered/echo-shard-53.png` | `5d913ec4cb9d58747b3a47b865f8121655d20812c43bc41b7ad7e8fe7b7334ee` |
| `guest-screen-rendered/echo-shard-53.png` | `58c6b5bf707927f16343eb365dc6813e8b807e2d941d2580b1de7b5aa9d315c3` |

The first GUT attempt omitted the new script because its test amount inferred a Variant. The explicit type and the complete script inventory are verified in the final candidate. The retained diagnostic is `.qa-evidence/R126/writer-interim/gut.log` with SHA-256 `9323c7eb7611019a256a3956a82f73bbc37d6240fe9a0cce0188598faf159feb`.

The failed attempt's scratch is empty. The tracked diagnostic and passing exact rerun close its storage reconciliation.

Storage job closed 79ef87c25767443a9c3ba2ca7bc06bee complete
