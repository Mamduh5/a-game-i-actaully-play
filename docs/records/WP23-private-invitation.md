# WP23 private session invitation handoff

**REVIEW REQUIRED.** Codex releases `46b7f3e2a3a8d496a74796e79cee124a0298aeed..270e474925959a28025f6765c4474cf44f926e6e`, tree `b747eb52e0f5903260a857fda24ab90a70a16e85`, on `work/r45-wp23-private-invitation`. Antigravity/Gemini independently reviews the bounded invitation message before the normal host and join flow consumes it.

Carry the seat, original run and generation into the pinned guest admission call. Verify that changed endpoints outside the approved scope, a different host or guest, malformed input and noncanonical numbers cannot be admitted. The host retains expiry and single-use authorization. Transfer the invitation privately, outside logs and durable records. [Native security](../TDS.md#tds-security)

## Writer verification

- The codec accepts bounded canonical text and matches the expected host certificate and guest signing key before returning the invitation. It reuses the native private-address and port policies. Copies of the one-time credential are cleared after handoff. Transport still uses pinned DTLS, signed admission and the authority's expiry and consumption rules.
- Cold import, **669/669 GUT** with 33,404 assertions, matching discovery inventory, 329-file Windows Player audit and isolated boot passed. Unit controls refused wrong host or guest pins, a public address, a wildcard bind, noncanonical and out-of-range ports, malformed digests and oversized input.
- Native Windows Dev reused the approved WP23 local-identity witness with a private invitation transfer in managed scratch. Separate processes completed the exchange in both host assignments. Each arm authenticated one seat, passed both traffic lanes and completed host-owned LEAVE. Wrong-profile and original image selection controls passed. The host logs show three previously scoped WP06 mutex diagnostics during drain in each arm and the guest logs show zero diagnostics. The normal solo opening still cold-reopened with six currency.

Challenge malformed or altered text before any socket is opened, cross-peer replay, and the transfer of a correctly formatted but expired or consumed invitation. Use `.qa-evidence/R45/run_invitation_native.py` with the managed Dev dispatcher. Application host and guest entry and durable reclaim proposal custody remain in WP23. [WP06 teardown scope](WP06.md#independent-review)

| Evidence under `.qa-evidence/R45/verification/` | SHA-256 |
|---|---|
| `gut.xml` | `dc241716fa9f447a96df4ce50727fa1f43cbb5aeb9c63993385979ac80f26eea` |
| `player-manifest.txt` | `e758ed8d5ceb7054270ffd6cdc5d273f17e0b644c828196da02d2b7f7f3b5e6c` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `00f130aee529ebdade3318d419bb68438e1ed70a843fe887972f38ae72a12d56` |
| `native-invitation/receipt.json` | `3e36b3e1bd3ff3735171b06528cc0233bcf354d9c623aa5d7d9da86270b88f3f` |
| `native-invitation/alice-host.log` | `c9e42764ac57c7b99c0ed2c82d5a28504ba5a0421089d6f35b9c73c5ef9e2c78` |
| `native-invitation/bob-guest.log` | `896a93ffc44437b88cce58319b927372532cfba24403496bb3cee570531e57fe` |

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `46b7f3e2a3a8d496a74796e79cee124a0298aeed..270e474925959a28025f6765c4474cf44f926e6e` (tree `b747eb52e0f5903260a857fda24ab90a70a16e85`; all 7 files identical byte-for-byte in composed `9bad50e8`). Verified 7/7 writer SHA-256 hashes, independent adversarial malformed/cross-peer/expiry/single-use checks, 677/677 GUT and native `R45/run_invitation_native.py` (`receipt.json` `3e36b3e1...`, exact match). [Combined stack disposition and reviewer hashes](WP23-native-entry-composition.md#independent-antigravity-disposition)
