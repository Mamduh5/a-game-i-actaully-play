# WP23 guest acknowledgement after retained proposal

**REVIEW REQUIRED.** Codex releases `c9860605bf97bfa96e49981fa107f82c13a7258d..d9f6f1cbc8627ae90be01f610173c613b49635e4`, tree `ffb5ff629d923c4e2ffd7975149c6ae531b4152f`, on `work/r48-wp23-reclaim-ack`. Antigravity/Gemini independently reviews the deadline and control fencing.

Allow acknowledgement after the exact proposal is retained and still belongs to the live native attempt. Check failed retention, overlapping calls, link loss and expiry while retention is pending. Preserve the established host-owned LEAVE and READY rules. Production composition will use the reviewed Windows custody owner. [Guest socket](WP23-guest-socket.md) · [Protected proposal record](WP23-reclaim-custody.md)

## Writer verification

- Pinned cold import, **671/671 GUT** with 33,548 assertions, 327-file Windows Player audit and isolated boot passed. A failed retention leaves ACCEPTED and sends zero acknowledgements. The socket refuses a manual or second retained acknowledgement while a write is pending. The completion checks deadline, closed link and the exact proposed credential before sending, and gameplay stays fenced until READY.
- Separate Windows Dev processes earned and exchanged the known ordinary grants in both host roles. Each guest's first storage callback refused, and its second protected the offered bytes with the Windows provider, flushed the disposable fixture file and verified its contents before the real ACK. Both guests sent one retained acknowledgement before READY, completed authenticated LEAVE and reconciled the existing settlements unchanged. The three established host-drain mutex diagnostics in each arm fall within the WP06 disposition. Guest logs had zero transport diagnostics.
- The retained-proposal fixture uses separate disposable proof files. The production profile record is verified separately in R47 and composed with this socket boundary in [R49](WP23-native-entry-composition.md).

Independently challenge an asynchronous retention callback that drops the profile lease or completes past the live proposal deadline. Re-run `.qa-evidence/R48/run_ack_native.py` with a managed Windows Dev export, then compare the earned grant receipts.

| Evidence under `.qa-evidence/R48/verification/` | SHA-256 |
|---|---|
| `gut.xml` | `ed2c091e5af32bcb5150de1baf0e6693a27e22bf6becfe58661ed0e623aa3160` |
| `player-manifest.txt` | `e67becb6cda76a49ab52818d84c02c9e11bd8b5ad9f3e61831e798a87ae2e45c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `10c412393c62727bd8b5e1c9090eca8797405c9b24c6095ff161eb5720647d7e` |
| `native-ack/receipt.json` | `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf` |
| `retained-ack.json` | `791da55f2ee22e54eac834f8f7fd1d22112ebaabba6ab83e0fa6a12d407b2adb` |

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `c9860605bf97bfa96e49981fa107f82c13a7258d..d9f6f1cbc8627ae90be01f610173c613b49635e4` (tree `ffb5ff629d923c4e2ffd7975149c6ae531b4152f`; all 5 files identical byte-for-byte in composed `9bad50e8`). Verified 6/6 writer SHA-256 hashes, independent adversarial deadline-expiry (`ERR_TIMEOUT`) and lease-loss fencing checks, 677/677 GUT and native `R48/run_ack_native.py` (`receipt.json` `be550609...` and `retained-ack.json` `791da55f...`, exact matches). [Combined stack disposition and reviewer hashes](WP23-native-entry-composition.md#independent-antigravity-disposition)
