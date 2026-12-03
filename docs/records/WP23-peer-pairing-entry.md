# WP23 trusted peer setup for the normal application

**REVIEW REQUIRED.** Codex releases `46b7f3e2a3a8d496a74796e79cee124a0298aeed..7027d1ce39eb9d846c01d8db9c6a0ff4dc69289e`, tree `a41ef447f2308eab2d2756502172f799dfbc5055`, on `work/r44-wp23-peer-pairing`. Antigravity/Gemini independently reviews the normal setup, confirmed peer selection and pin custody.

Use the existing signing-key and DTLS certificate pins. Give a peer a public identity card that can be transferred locally. Verify its full fingerprint through a separate authenticated comparison before selecting it. The profile must retain its exact original identity and be open exclusively. Verify cold reopen, an altered card, mismatched or incomplete pins, and explicit selection of a changed peer that preserves previous bindings. This checkpoint supplies the trusted pairing path for normal host and guest entry under the approved private transport rules.

[Native security](../TDS.md#tds-security) · [Windows identity qualification](WP23-platform-provider.md)

## Pairing through profile preparation

After local identity opens, **Pair a peer** displays its complete SHA-256 identity card fingerprint and offers separate copy actions for the public card and fingerprint. The card carries the profile name, signing public key and DTLS certificate. The recipient enters the expected fingerprint obtained through a separate authenticated channel. The application accepts the exact canonical card, checks the local identity against its selected profile receipt, verifies both pins and records one durable selection. A saved peer can be reopened using the same fingerprint. Changed peer material requires a new verified card. Prior confirmed bindings remain available for their original awards and connections.

## Writer verification

- The final candidate passed **669/669 GUT** with 33,457 assertions and matching inventory. Controls refused a changed card against the expected fingerprint, a different local signer under the same profile label, and an incomplete pin installation. A new confirmed peer key leaves the original pairing readable.
- The **329-file Windows Player** audit and isolated boot passed. Split native application processes opened two distinct fresh profiles, published their public cards, refused an intentionally incorrect comparison, confirmed both directions at generation two and cold-reopened without another posting. Their reopened public key and certificate hashes matched each original card. The rendered capture shows both full fingerprints and the confirmation after pairing.
- The final Windows Dev build also passed the R43 profile setup, unavailable provider solo fallback, ten custody restart and fault cases, ordinary six-currency entry and both C24 pickup-tick replay arms.

Independently challenge a profile write refusal after both pin files publish, a malformed card with its own matching hash, a changed host pin after selection, and a confirmed different peer key under the old name. Use `.qa-evidence/R44/run_pairing_native.py` with a fresh managed Windows Dev dispatcher and `.qa-evidence/R43/run_platform_composition.py` for affected application consumers. This scope makes the paired identities available to later private host and join entry. [Invitation handoff](WP23-private-invitation.md)

| Evidence under `.qa-evidence/R44/final-verification/` | SHA-256 |
|---|---|
| `gut.xml` | `6520e9c89c32a6286df4497afd17328636377427c9bffbd5c3c9ba01244f1af5` |
| `player-manifest.txt` | `fb315d1899960b4f38868498b73ab5ba3bf1c0f92935bd19d60a38714bf668d0` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `dispatch-source.json` | `939a13c616b8d3a501ea4f6cacdfba529a6f8c65119590aa0d103cf4fa04aee4` |
| `peer-pairing.json` | `eaab1679bd3ab686ceccb0720eb2389d1be82534430a00a513a5d8c9298cc47f` |
| `alice-paired.png` | `75178c46abcc1b34ae7adf869e895df6e087d20a3f53c6290f6065155abf9d7a` |
| `normal-profile/platform-profile.json` | `03f3d07439ce4e750be41702cbbd2333f949760ebd0b578f69f5c1472ba3e67b` |
| `summary.json` | `099d3550405c6c751a25eee29d4b34e4439f13d519bf223852704b9fa4275e59` |
| `native/stock-replay.json` | `60a53e17294fde2f6e8413562b2815e96ac7ac2f8c1146592b7bc518e40137a1` |

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** on `46b7f3e2a3a8d496a74796e79cee124a0298aeed..7027d1ce39eb9d846c01d8db9c6a0ff4dc69289e` (tree `a41ef447f2308eab2d2756502172f799dfbc5055`; all 11 files identical byte-for-byte in composed `9bad50e8`). Verified 9/9 writer SHA-256 hashes, rendered pairing UI, independent adversarial pin/card/tamper/rotation checks, 677/677 GUT, 335-file Player audit/boot and native `R44/run_pairing_native.py` inside the composed WP23 entry verification. [Combined stack disposition and reviewer hashes](WP23-native-entry-composition.md#independent-antigravity-disposition)
