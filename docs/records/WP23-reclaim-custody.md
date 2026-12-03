# WP23 guest reclaim proposal custody

**IN PROGRESS.** Codex owns the credential retention contract on `work/r47-wp23-reclaim-custody` from the landed Windows protection provider at `46b7f3e2a3a8d496a74796e79cee124a0298aeed`. Antigravity/Gemini independently reviews the profile lease and durable write boundary.

Use current-user Windows protection to retain the original host certificate, run, guest signer and seat context with the most recent confirmed reclaim credential. The application may acknowledge a proposal only after exact durable readback. Failed writes and stale or crossed contexts must preserve the previously usable record. A cold reader needs the same local profile and original host binding. Live authority recovery and synchronization retain the WP24 gate. [Guest socket](WP23-guest-socket.md) · [Profile durability](../TDS.md#tds-save)
