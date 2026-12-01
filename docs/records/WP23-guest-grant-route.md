# WP23 Guest application grant route

## Writer claim

**IN PROGRESS.** Codex owns the guest application grant route from `dev` `20be9529843c8173bd743b54723dc6d100c6414a` on `work/r22-wp23-guest-grant-route`. The scope is `src/transport/native_session_guest.gd`, the guest grant adapter and open connection identity accessor in `src/profile/`, the related grant tests and the trusted-pin path in `dev/fixtures/wp23_exchange_probe.gd`. Antigravity/Gemini independently reviews.

Use the selected host certificate and paired signing identity from trusted local setup. The application grant route opens after native READY and stops on leaving or losing that socket or closing the original profile connection. Preserve the original signed binding when reversing roles and retry the durable outbox on the current reliable stream. Check the pre-ACK and departure fences, a different certificate, stale generation, same-label profile reopen, and cold role reversal with a withheld application acknowledgement. Trusted identity selection and wrapping-key custody, player-facing cooperative entry, victory settlement and WP24 recovery retain their separate gates. [Native transport contract](../TDS.md#tds-security) · [Scheduled grants](WP23.md) · [Guest socket disposition](WP23-guest-socket.md#temporary-codex-r17-disposition)
