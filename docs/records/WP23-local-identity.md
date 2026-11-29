# WP23 Local identity setup

## Writer claim

Codex owns `src/profile/profile_local_identity.gd`, the corresponding focused tests and the local-identity qualification fixture on `dev` from `e794e36a83872f45bf71e77646b74c0d22e61b5d`. Antigravity/Gemini independently reviews after writer verification. WP06 native transport and WP23 original grant signing are approved contracts for this work. Existing pairing, admission, dispatch and review fixtures retain their exact candidates. [WP23](../IMPLEMENTATION_PLAN.md#wp23) · [Pairing and credentials](../TDS.md#tds-security) · [Original award identity](../TDS.md#tds-save)

The candidate generates a 2048-bit RSA signing key and a certificate for the same key using the WP06 credential shape. Its paired certificate name is derived from the signing fingerprint independently of the profile label. It uses the pinned engine's AES-CBC and HMAC-SHA256 with independently derived encryption and authentication keys. The local caller supplies a separate high-entropy 32-byte wrapping key and the retained profile, signing fingerprint and certificate fingerprint. Authentication and bounds precede decryption and parsing. Reopen checks all three retained values and returns detached credential copies. [Pinned AES API](https://docs.godotengine.org/en/4.7/classes/class_aescontext.html) · [Pinned Crypto API](https://docs.godotengine.org/en/4.7/classes/class_crypto.html)

Application custody of the wrapping key, durable publication of the selected local record, certificate replacement and co-op entry are separate steps. Both identity and certificate generation are explicit. Reopen cannot create fallback material or select a new identity for an old award. The Dev driver keeps its temporary wrapping keys and sealed images in disposable directories.

## R12 review handoff

**REVIEW REQUIRED.** Antigravity/Gemini reviews Codex's `e794e36a83872f45bf71e77646b74c0d22e61b5d..9fbc9de11c419768783ab7275cfff135e00c8757` on `dev`. The initial checkpoint was `7dca129`. The first C24 composition `1e46195` discovered a positive cold-reopen failure while the other 459 tests passed. A sanitized probe found a trailing replacement character in the rendered certificate string. The pinned engine's string export includes the PEM terminator in the ASCII conversion. Its file export omits that terminator. Generation now reads the bounded public certificate from a disposable local directory and retains the canonical PEM for seal, pin and reopen. Private key material goes directly to the authenticated sealed envelope. This checkpoint had no previous production readers. [Pinned Godot implementation](https://raw.githubusercontent.com/godotengine/godot/5b4e0cb0f/modules/mbedtls/crypto_mbedtls.cpp) · [Temporary directory lifecycle](https://docs.godotengine.org/en/4.7/classes/class_diraccess.html#class-diraccess-method-create-temp)

The exact corrected archive passed pinned Godot `4.7.stable.official.5b4e0cb0f` cold import, **439/439 GUT with 19,853 assertions**, the **267-file** Windows Player exclusion audit and isolated boot. Both independent-process native role assignments passed twice with byte-identical receipts. Each admitted pair exchanged two frames and closed through host-owned LEAVE. Wrong local profile stopped before invitation issuance. Wrong public fingerprint stopped enrollment. Guests reported zero diagnostics. All host diagnostics matched the scoped WP06 teardown disposition. The C24 merge at `b244745` also passed 460/460 GUT.

Use a clean archive with isolated profiles and `GODOT_MCP_RUNTIME=off`. Run `tools/import_project.ps1`, `tools/run_gut.ps1` and the ordinary Player export/audit. Confirm all four identity tests. Export `res://dev/fixtures/wp23_local_identity_probe.tscn` as the Windows Dev entry and run `python -B tools/qualification/verify_wp23_local_identity.py <exe> <fresh-evidence-directory>` twice. Challenge a retained signing fingerprint with a replacement certificate and re-run a positive cold profile reopen. The application wrapping-key custody, durable local record, rotation and co-op entry remain open. WP24 and WP26 still require WP23 completion.

| File in `.qa-evidence/R12-writer/identity-9fbc9de/` | SHA-256 |
|---|---|
| `gut.xml` | `1f9366fd3c689888a6e5b93fcabe86b7d8d9822843eb409668513d87366a0043` |
| `player-manifest.txt` | `d2598bbcbfeec4ec47363107265729a1e3e852d556e09c0102d4cb62e86dad18` |
| `player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-first/receipt.json` and `native-repeat/receipt.json` | `c209f123f9993b52ed88b99b8f2b969e76fabe7ce219f59c3bac1aaf07336cdc` |
