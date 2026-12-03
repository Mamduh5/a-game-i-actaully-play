# WP23 trusted peer setup for the normal application

**IN PROGRESS.** Codex owns the local setup contract on `work/r44-wp23-peer-pairing`, based on the landed Windows identity composition `46b7f3e2a3a8d496a74796e79cee124a0298aeed`. Antigravity/Gemini independently reviews the confirmed peer selection and pin custody.

Use the existing signing-key and DTLS certificate pins. Give a peer a public identity card that can be transferred locally. Verify its full fingerprint through a separate authenticated comparison before selecting it. The profile must retain its exact original identity and be open exclusively. Verify cold reopen, an altered card, mismatched or incomplete pins, and explicit selection of a changed peer that preserves previous bindings. This checkpoint supplies the trusted pairing path for normal host and guest entry under the approved private transport rules.

[Native security](../TDS.md#tds-security) · [Windows identity qualification](WP23-platform-provider.md)
