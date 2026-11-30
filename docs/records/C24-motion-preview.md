# C24 certified movable-object motion preview

## Independent review handoff

**REVIEW REQUIRED.** Codex released `a5baf3da6b4429af3b2126d1d67e58004993ef04..0f479e62dc8183b9884e5de96b0a456caa74271a` on `dev` to the assigned non-writing reviewer. The approved fixed-step contact cursor and R11 compound displacement supply the inputs. [C24](../IMPLEMENTATION_PLAN.md#c24) · [Contact ordering approval](C24-contact-order.md#independent-disposition-2026-11-30)

`WorldObjectField.preview_movable()` samples the first geometric contacts and the route-constrained finish for an eligible full step. Preview and settlement use the same destination, compound sweep and protected-route checks. The preview reports the source geometry revision. It leaves committed poses, route clearance, momentum, impact episodes and the step watermark intact. The normal push samples current state again when it commits and produces its own impact facts.

Pinned Godot 4.7 cold import, **526/526 GUT with 25,170 assertions**, the 293-file Player pack audit and isolated Player boot passed. The focused test moves a receiver before the same step and requires an earlier certified contact than the stale sample. Editing the stale sample leaves canonical state intact. The actual push finds the new contact, transfers momentum once and refuses a second advance of that tick. The protected route control compares preview and commit, with the exit still reachable and no physical impact claim.

Four native Fallen Pillar runs matched the previous impact and route payloads in headless and rendered modes. The controlled impact checked preview before commit, contacted mover slot 2, moved 16 units, debited 48 damage to the existing contact result and produced zero resting impacts. The rendered frames show the tip stop and the clearance around the reserved rescue route. Eight native stock and Collapse runs matched the reviewed release, collection, spent and warning/contact payloads. Ten native Warhammer runs matched the approved W05 payloads for exposed, fully covered, tip-screened, Force and plain arms.

Run the exact archive through pinned import, GUT, Player audit and boot. Export Windows Dev with the disposable entry `res://dev/fixtures/c24_pillar_probe.tscn`. Run `--headless --fixed-fps 60 -- impact <existing-dir>` and `route` and repeat rendered at 960×540. Challenge resampling after a change in pose or impulse, a compound tie and the protected clamp. The [stock](C24-container-stock.md#independent-review-handoff) and [Warhammer](C06-hammer-objects.md#independent-review-handoff) records give the regression commands. Live host interval scheduling, creature HP/control and finite wallet settlement remain open. C25 and C26 stay gated.

The 87-file manifest at `.qa-evidence/C24/motion-preview-0f479e6/evidence.sha256` hashes to `9fb974c26d624b7cab47886ad26711046d6cc33fd5a479601b49960656d72dc5`. The native impact and route receipts hash to `56945c02578a61624dfb1b0004c2a6166295425bd2f4e4757ae9e2a85cd36e3b` and `0bd7b000df55ac000a2a6217532b367ed43414971734834eb32ca5f8427cbff8` respectively. `stock-regression.log` hashes to `4b2b2b1ccd0649f178811c19ca0844995c900e8e9d16f69d206e37ff1b26fc86`.

<a id="temporary-codex-r18-disposition"></a>

## Temporary Codex R18 disposition

**APPROVED WITH NON-BLOCKING LIMITATIONS**, temporary independent Codex reviewer, 2026-11-30. Tested `a5baf3da6b4429af3b2126d1d67e58004993ef04` → `0f479e62dc8183b9884e5de96b0a456caa74271a`. Preview remains detached while settled movement uses current momentum and protected routes. [Independent evidence and scope](R17-R18-independent-review.md#motion)
