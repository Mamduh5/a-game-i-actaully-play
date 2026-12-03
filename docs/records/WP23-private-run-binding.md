# WP23 cooperative run binding

**REVIEW REQUIRED.** Codex releases `fd78105ab676d00fd4937902f658f8e4e193df44..4c395affb414ed0816986ceba807b8b6d817b866`, tree `1b08a8f1327eb21d8729e7978bf0dc811c961c64`, on `work/r55-wp23-private-run-binding`. Antigravity/Gemini independently reviews original authority, remote acknowledgement and profile custody. Use the accepted paired native entry at `9fd4b9c`; the normal private room retains its separate review. [Integrated entry](WP23-native-entry-composition.md#paired-entry-landed) · [Room review](WP23-private-room.md)

The host writes its own and the guest's original award bindings before publishing a reliable offer. The guest verifies the current connection, original profile signer, selected peer, run, rules and catalog, then writes its matching binding and sends a confirmation of the exact document digest. The host exposes its grant route after the matching confirmation. Both routes recheck current protocol and profile ownership. An ambiguous store response uses the existing receipt confirmation path. The original binding stays available for later role reversal. Shared encounter assembly and live grant issuance remain the next consumers. [Durable grants](../TDS.md#tds-save) · [M4](../IMPLEMENTATION_PLAN.md#m4)

## Writer verification

- Exact candidate passed 677/677 GUT across all 76 expected scripts, 33,679 assertions, and the 337-file Windows Player audit and boot.
- Both native host assignments refused a crossed catalog, a stale transport generation and a held SQLite write. The retry opened the grant route once, and the guest repeated the identical acknowledgement without advancing its ledger. A new process on each side reopened the same guest-binding digest. Each original host also reopened its distinct self-binding. Both guests left orderly. Each host emitted three scoped WP06 drain diagnostics.
- The final source additionally fences the original local signer and explicit selected peer at the point where a binding owner is created. Both native assignments passed with that check. The native witness opens normal profiles and uses the integrated connection owner in a controlled Dev fixture.

Reproduce with `.qa-evidence/R55/run_private_binding.py` and the managed Windows Dev dispatcher. Independently challenge a crossed locally stored signer or peer, unconfirmed host-side binding, wrong session sequence or generation, and loss after a guest commits with its acknowledgement still in flight. Check both original binding receipts from separate cold processes.

| Evidence under `.qa-evidence/R55/verified/` | SHA-256 |
|---|---|
| `gut.xml` | `220ecd96c38cc69fa7506d80a6efee48ac87102054ece844d0477e27cce0d411` |
| `player-manifest.txt` | `6e6b5b49b801e498182b7238efbc0fb91db88df2f31685104c7dfa384e8b9ec1` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `98df3233814a3fd3333988612d5a0e2099a2c23f5837e2ca062e0619e983ee37` |
| `private-run-binding.json` | `01dc4b81412bc18e36f157534c1ea8e52a246900b21f2c20eb038e8bf75087ca` |
| `peer-pairing.json` | `ea2a322825cec7470ff72d15ed67a776b7da5ccdc5928c0fed4a9d0a48656c99` |
