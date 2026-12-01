# WP21 Replayable solo opening

## Writer claim

**RELEASED FOR REVIEW.** Codex owned the ordinary solo opening image, its atomic SQLite commit with the established activity marker, and the cold rebuild witness. The pending live gateway keeps its separate candidate. [WP21](../IMPLEMENTATION_PLAN.md#wp21) · [Approved solo engagement and currency](WP23.md#independent-native-solo-entry-and-earned-peer-review-7478c84--2e8af19) · [Storage contract](../TDS.md#tds-save)

<a id="independent-review-handoff"></a>

## Independent review handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the assigned non-writing reviewer reviews `43e7a431546bdca4182a3d0477961bda6b88bec0..4cc214e997eeb5a08528be29e12d7107395d5f6d` on `work/wp21-solo-opening-frontier`. The ordinary Start Solo path atomically writes its tick-zero image and the existing open activity marker. The image pins the profile, run identity, engine hash, rules and catalog revisions, world seed, opening recipe version and original validated preparation. Entry waits for the exact write to be confirmed. The cold rebuild checks the recorded opening operation and uses the same encounter assembly path. Both entry signatures refuse to start a second activity over the stored opening.

Pinned Godot 4.7 cold import, **545/545 GUT** with 26,158 assertions, the 299-file Windows Player exclusion audit and isolated boot passed. A refused opening left generation zero with no frontier, and tick one stayed closed to play. A hidden acknowledgement after COMMIT kept the same gate closed until an exact retry resolved the original operation at generation one. Changed bytes, wrong epoch, wrong run, wrong profile and an incompatible catalog were refused in the scoped tests. Rebuilding the prepared Bow case preserved its original run and 105 max HP. The original activity could close normally without an extra transaction for the opening image.

Export Windows Dev with `res://dev/fixtures/wp21_solo_opening_probe.tscn`. With a fresh isolated profile and an existing capture directory, run `--headless --fixed-fps 60 -- --capture=<dir>`, then run a separate process with `--headless -- read-solo --capture=<same-dir>`. Repeat with a rendered 960×540 opening and cold headless read. The two generated runs both had exact cold image and state hashes for the original seed, tick, authority checkpoint and initial body placement. Each cold rebuild left the settled profile at generation two. The ordinary solo entry control kept six common, generation five and a clear marker across both display modes and cold reads. Four earlier Piercing Mastery arms exercised a real earned Lance and unlearned controls with ordinary currency settlement and independent cold profile reads.

The 56-file `evidence.sha256` under `.qa-evidence/R17-R18-integration/solo-opening-final/` hashes to `ccd25284d3d04446c83717a18861453745c2e9061f9877879e2b735a19848518`. The prior writer candidate `37e9402df13616c92cf253cb87411d2504901e1f` allowed the legacy start call to open a reconstructed run without passing its image. The revised cold-rebuild test reproduced one failing case on that source, with a new activity marked at generation three instead of two. The exact new head refused the restart and passed both native rebuilds. Earlier writer evidence is retained under `.qa-evidence/R17-R18-integration/solo-opening/` with 54-file manifest SHA-256 `6feefc05528e4d998b51e246b35185389f83ac034a5c05fdf1c4e574259e19a7`.

Challenge a lost opening acknowledgement, both entry signatures for the same run, a replaced catalog, and a profile with an older marker. The image covers tick zero. Durable accepted input suffixes, production signer custody and binding, atomic live discovery issuance and full WP24 original-host recovery remain open. The normal gateway candidate needs a composition check when its review allows integration.

<a id="temporary-codex-r19-disposition"></a>

## Temporary Codex R19 disposition

**CHANGES REQUIRED**, temporary independent Codex reviewer, 2026-11-30. Tested `43e7a431546bdca4182a3d0477961bda6b88bec0` → `4cc214e997eeb5a08528be29e12d7107395d5f6d`. WP21-SO1. Two authorities can share a durable opening receipt and both publish tick one.

Rehearsal `273cbf3fe864e0c161f1e39d64b9d059dd0689ed` · **CHANGES REQUIRED**.

[Independent evidence and scope](R19-independent-review.md#opening)

## WP21-SO1 correction claim

**RELEASED FOR REVIEW.** Codex owned the solo opening receipt, first input and publication fences, and competing-authority regressions.

## WP21-SO1 correction handoff

**REVIEW REQUIRED.** Antigravity/Gemini or the assigned non-writing reviewer reviews `4cc214e997eeb5a08528be29e12d7107395d5f6d..920f365340010478012aa6ad16f1c9a31aa5187b` on `work/wp21-solo-opening-frontier`. An opening attempt retains its own operation ID through retries. The existing SQLite transaction acquires a unique per-run claim alongside the activity marker and frontier. The assembled solo authority requires that opening for input and tick publication, including after cold reconstruction. The legacy activity path remains available to other callers under its existing contract.

Pinned cold import, **546/546 GUT** with 26,215 assertions, Player audit and isolated boot passed. The competing authorities had identical images and different attempt receipts. An intervening independent write also exercised distinct ledger generations. In both variants only the winner admitted input and closed tick one. The losing authority could exit without settling the winner's marker. The existing lost-acknowledgement case accepted the original authority after confirming its exact receipt. The unchanged independent counterexample returned `first_publication_by_original=false`, `first_publication_by_second=true` and `generation=1`.

Both display modes passed the exact cold opening rebuild, ordinary entry and settlement. Four native earned and unlearned Piercing Mastery cases passed with cold readbacks. The 56-file `.qa-evidence/R17-R18-integration/so1-correction/evidence.sha256` hashes to `6d8f1c8d0f03e4681248d01d43391d3252af37d31f54ac8937cae878b70a8698`. The writer's rerun of `opening_owners.gd` is `opening-owners.log` with SHA-256 `32fe385e397ba296a79af67548ef4e8a6c6eb38422a22cc033cd7cbd19408ab9`. Repeat the native opening arms above. Challenge reciprocal lost acknowledgement, an unrelated ledger write between attempts and an exit from the loser during the winner's live session. The signed issuance, accepted-input suffix and original signer gates remain open.

The corrected discovery rehearsal `273cbf3fe864e0c161f1e39d64b9d059dd0689ed..625804adfbff0196a85ea3eb089df4beb4879b5f` on `work/r20-so1-discovery-retest` is also **REVIEW REQUIRED**. The unchanged independent two-authority probe, exact GUT inventory, all three discovery predicates and each solo cold-read campaign passed in the combined build. Evaluate the ownership fix on the merged run setup along with the isolated candidate. [Composition evidence and reproduction](WP21.md#r19-solo-opening-and-discovery-rehearsal)

<a id="independent-r20-antigravity-disposition"></a>

## Independent R20 disposition (Antigravity/Gemini, 2026-12-01)

**APPROVED WITH NON-BLOCKING LIMITATIONS** (**`WP21-SO1` CLOSED**). Tested `4cc214e997eeb5a08528be29e12d7107395d5f6d` → `920f365340010478012aa6ad16f1c9a31aa5187b` (546/546 GUT, 26,210 assertions, 299-file Player audit/boot) and combined discovery rehearsal `273cbf3fe864e0c161f1e39d64b9d059dd0689ed` → `625804adfbff0196a85ea3eb089df4beb4879b5f` (553/553 GUT, 26,643 assertions, 303-file Player audit/boot). Independent adversarial probe `so1_adversarial` (45 asserts: reciprocal lost ACK, intervening ledger commit, loser quit during winner session, legacy null-opening refusal), unchanged R19 `opening_owners.gd` (118 asserts), and native headless/rendered openings + separate-process cold `read-solo` passed on both sources (rendered capture `ordinary-opening.png` inspected). Accepted-input suffix replay, signed discovery issuance, production signer custody, WP24 recovery, and non-blocking observation [`WP23-O3`](R20-independent-review.md#wp23-o3) remain open. [R20 review record](R20-independent-review.md#wp21-so1)

## R20 integration on dev

**INTEGRATED.** The approved solo opening and first-input fence entered `dev` at `888810c6c0ea3d28b5c06a914d4fbb97589d948f` with the [recorded writer regressions](DEV-INTEGRATION-R20.md#writer-regression-evidence). The [integration map](DEV-INTEGRATION-R20.md#integration-on-dev) links the verified composition to the exact independent source disposition. The package retains its remaining acceptance conditions.
