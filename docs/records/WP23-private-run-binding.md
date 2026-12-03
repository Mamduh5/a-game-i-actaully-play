# WP23 cooperative run binding

**REVIEW REQUIRED.** Codex releases `fd78105ab676d00fd4937902f658f8e4e193df44..4c395affb414ed0816986ceba807b8b6d817b866`, tree `1b08a8f1327eb21d8729e7978bf0dc811c961c64`, on `work/r55-wp23-private-run-binding`. Antigravity/Gemini independently reviews original authority, remote acknowledgement and profile custody. Use the accepted paired native entry at `9fd4b9c`; the normal private room retains its separate review. [Integrated entry](WP23-native-entry-composition.md#paired-entry-landed) · [Room review](WP23-private-room.md)

The host writes its own and the guest's original award bindings before publishing a reliable offer. The guest verifies the current connection, original profile signer, selected peer, run, rules and catalog, then writes its matching binding and sends a confirmation of the exact document digest. The host exposes its grant route after the matching confirmation. Both routes recheck current protocol and profile ownership. An ambiguous store response uses the existing receipt confirmation path. The original binding stays available for later role reversal. Shared encounter assembly and live grant issuance remain the next consumers. [Durable grants](../TDS.md#tds-save) · [M4](../IMPLEMENTATION_PLAN.md#m4)

## Writer verification

- Exact candidate passed 677/677 GUT across all 76 expected scripts, 33,679 assertions, and the 337-file Windows Player audit and boot.
- Both native host assignments refused a crossed catalog, a stale transport generation and a held SQLite write. The retry opened the grant route once, and the guest repeated the identical acknowledgement without advancing its ledger. A new process on each side reopened the same guest-binding digest. Each original host also reopened its distinct self-binding. Both guests left orderly. Each host emitted three scoped WP06 drain diagnostics.
- The final source additionally fences the original local signer and explicit selected peer at the point where a binding owner is created. Both native assignments passed with that check. The native witness opens normal profiles and uses the integrated connection owner in a controlled Dev fixture.

Reproduce with `.qa-evidence/R55/run_private_binding.py` and the managed Windows Dev dispatcher. Independently challenge a crossed locally stored signer or peer, unconfirmed host-side binding, wrong session sequence or generation, and loss after a guest commits with its acknowledgement still in flight. Check both original binding receipts from separate cold processes.

<a id="r62-run-binding-landed"></a>

## R62 verified integration

**INTEGRATED.** Reviewed `4c395affb414ed0816986ceba807b8b6d817b866` landed at `b603000c472036afdeca1f2ca72f95f96b3f9fa5`. The eight reviewed files match `4c4e867e..4f1c85f9426a24d37deb3db35f353b5333b72827` (tree `9c7dfc933881dfc529103c1bc056d2f06070af6a`). The verified composition and landed head match outside `docs/`.

Cold import, the 685-test GUT inventory and 341-file Windows Player audit and isolated boot passed. Both native role assignments refused a crossed catalog, a stale generation and a blocked store write. Each accepted the retry once and recovered the same guest document on both sides in fresh processes. Both normal room assignments also passed, with their earlier room receipt unchanged. The tick-zero authority opening and live award and recovery routes remain WP23 and M4 work. [Host opening](WP23-host-opening.md) · [M4](../IMPLEMENTATION_PLAN.md#m4)

| Evidence under `.qa-evidence/R62/` | SHA-256 |
|---|---|
| `verified/gut.xml` | `f4a2fba8a6685d32407fb2b80a2b3897d8ab4d54f6fb4fb560cfdd2b370620f3` |
| `verified/player-manifest.txt` | `d465f050264a4c698f1810f86254ac4cc5d402d25dcf79321871c8807ca44156` |
| `verified/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `verified/private-run-binding.json` | `650f6e4678b7e92fbc79a8fe00cbdfad588297aa0f9ceaf645d3b8541fd25da1` |
| `room-regression/private-room.json` | `dfedf7503d0a51768d72503748bb2b38c1307108658e60f16147bb133b743f71` |

The independently reviewed binding and its verified composition retain their exact branch tips. Their evidence is outside the linked checkouts. Inspection found clean source, regenerable Godot caches and no held jobs in either checkout. The host opening and room consumer use their own checkouts and records.

Storage worktree closed 4c395affb414ed0816986ceba807b8b6d817b866 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R55\run-binding-worktree

Storage worktree closed 4f1c85f9426a24d37deb3db35f353b5333b72827 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R62\run-binding-composition-worktree

| Evidence under `.qa-evidence/R55/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `220ecd96c38cc69fa7506d80a6efee48ac87102054ece844d0477e27cce0d411` |
| `player-manifest.txt` | `6e6b5b49b801e498182b7238efbc0fb91db88df2f31685104c7dfa384e8b9ec1` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `98df3233814a3fd3333988612d5a0e2099a2c23f5837e2ca062e0619e983ee37` |
| `private-run-binding.json` | `01dc4b81412bc18e36f157534c1ea8e52a246900b21f2c20eb038e8bf75087ca` |
| `peer-pairing.json` | `ea2a322825cec7470ff72d15ed67a776b7da5ccdc5928c0fed4a9d0a48656c99` |

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (WP23 cooperative run binding)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `fd78105ab676d00fd4937902f658f8e4e193df44..4c395affb414ed0816986ceba807b8b6d817b866` (tree `1b08a8f1327eb21d8729e7978bf0dc811c961c64`, branch `work/r55-wp23-private-run-binding`). Reviewed independently by Antigravity/Gemini on 2026-12-04. Package `WP23` remains **IN PROGRESS** pending shared encounter assembly, live cooperative grant issuance/reconciliation and remaining M4 gates.

- **Writer evidence audit:** Verified 5/6 writer SHA-256 hashes under `.qa-evidence/R55/verified/` verbatim on disk; `dispatch-source.json` on line 20 has a non-blocking 1-character omission (`5a0e099`, 63 chars) compared to the actual 64-character SHA-256 on disk (`98df3233814a3fd3333988612d5a0e2099a2c23f5837e2ca062e0619e983ee37`).
- **Independent clean-archive verification (`4c395aff`, pinned Godot `4.7.stable.official.5b4e0cb0f`, `GODOT_MCP_RUNTIME=off`):**
  - Passed cold import, **677/677 GUT (`0` failures, `0` errors)**, 337-file Windows Player export audit (`6e6b5b49...`) and isolated boot (`150bd020...`), both matching writer hashes byte-for-byte.
  - Rebuilt the fixture-only Windows Dev dispatcher from the clean archive and re-ran `.qa-evidence/R55/run_private_binding.py` across cold Windows pairing, both `alice->bob` and `bob->alice` role assignments, busy-SQLite refusal/retry, crossed-catalog/stale-generation refusal, and separate cold process binding reads: both hosts reopened distinct self-bindings and matching 64-character guest-binding digests on both peers (`3` scoped WP06 host-drain diagnostics per host arm, `0` guest errors).
  - **Independent adversarial probe (`probe_r55_private_run_binding.gd`, `56/56` checks, `0` failures):** Verified `PrivateCooperativeEntry.owns_pairing()` and `PrivateRunBinding.host()/guest()` reject crossed local signers, crossed paired peers, crossed stores and invalid rules/catalog; verified premature `Stage.ACK` before host retains its local/remote bindings is rejected; verified host busy-SQLite refusal retries cleanly and `host_offer()` resends idempotently until acknowledged; verified wrong stage (`ACK`/`OFFER` swap), wrong channel (`SEQUENCED` vs `RELIABLE`), wrong generation and wrong connection ID are rejected on both sides; verified lost-in-flight `ACK` replay on both the same and a fresh `PrivateRunBinding.guest()` returns the identical `ACK` without advancing ledger generation; verified `host_offer()` returns empty after acknowledgement; verified closing the profile immediately revokes `host_grants()` and `guest_grants()` (`null`); and verified cold reopen confirms matching guest-binding digests distinct from host self-binding.
- **Non-blocking limitations retained:** Scope covers pre-gameplay cooperative award binding over an admitted private link; live shared encounter assembly, active grant issuance/acknowledgement/fault reconciliation, role-reversal gameplay and M4 exit (`WP24`, `WP33`) retain their gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/r55-private-run-binding/` | SHA-256 |
|---|---|
| `probe_r55_private_run_binding.gd` | `6a6ff676a8b307fbd4235926191260c5bb31a261c2849d2587a898f91990b906` |
| `adversarial.log` | `9a9600f0ee97ba64a875b37c39d71006e43757b8deba56ae1a259472f40f5bd0` |
| `gut.xml` | `e01b8d9ec0d4eda543525698c5a63f43dc95f1d951ee8b5008c6e5fe1b8804b7` |
| `player-manifest.txt` | `6e6b5b49b801e498182b7238efbc0fb91db88df2f31685104c7dfa384e8b9ec1` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `private-run-binding.json` | `376296d506f07252cfb92a6eb980cf0c6110f601e8b7298c16633f414ec6dc9f` |

One superseded reviewer probe-typing run (`6dca49e9...`) stopped cleanly and was superseded by the clean auto-deleted passing run `facda9a918e04bc2a481e2765c52d412`.

Storage job closed 6dca49e9b9074f9ea30fe862f93b50fd complete
