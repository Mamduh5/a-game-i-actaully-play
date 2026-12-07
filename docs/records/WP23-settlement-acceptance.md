# WP23 native settlement acceptance

Codex owns the current Windows settlement regression and the Dev-only deadline fixture on `work/r193-wp23-deadline-witness`. The managed checkout is `.qa-evidence/R193/deadline-worktree` with R190 `6cabcda271939a56946db0ae0c486899c3d42be7` as its base. Antigravity/Gemini reviews the resulting evidence with the room movement scope. The pending review of R190 retains its exact candidate. [WP23 acceptance](WP23.md#wp23-current-acceptance) · [R190 room candidate](WP21-WP23-native-room-findings.md#exact-writer-retest)

**R193 APPROVED FOR INTEGRATION** (`6cabcda271939a56946db0ae0c486899c3d42be7..edad67d73cb384dd6991a4b8ea67696ff2724fe4`, tree `04194b96f3efab3fb0d39429f20eea81b9328afd`). Antigravity/Gemini independently passed all 7 native settlement, deadline, commit-crash, reconnect, custody, and terminal suites on `edad67d7`. WP23 closes after `R190` + `R193` land on `dev` with realized-`dev` verification. [Independent disposition](REVIEW-2026-12-07-antigravity.md#m4-room-and-settlement-dispositions)

The Dev deadline fixture is the only changed tracked file. Production, GUT and Player export inputs retain the exact R190 837-case and Player audit and boot evidence.

## Existing settlement controls on R190

The exact Windows Dev build at `6cabcda` passed all seven terminal controls, including process termination immediately before and after the atomic terminal transaction, the clean result and the combined discovery and victory arms. The four live exits and both assignments of victory and defeat passed separately. The controlled Creator fixture exercises the real terminal transaction and publication. [R190 build and live cases](WP21-WP23-native-room-findings.md#exact-writer-retest)

The split ordinary currency refusal held the published room at tick 111. The guest's six common applied during the hold and cleared its pending amount. The host kept its own six pending until the local receipt repaired. Both reopened with six and the issuer retained the original acknowledgement. The recipient and issuer commit-interruption controls both recovered the original earned amounts in fresh processes, including role reversal and repeat connection.

## Individual deadline diagnostics

The historical fixture rejected the reversed guest-issue arm when the healthy host displayed its own three pending common. It assumed that the healthy account had nothing pending at the instant the guest's oldest issue reached its deadline. The first fixture correction at `fe98174c18f76df0ec62b7b77ec4d2ff4df1f240` compared the host display to the separate ordinary ledger. Both individual controls passed at 5.003576 and 5.034722 seconds. On the repeat, the host displayed three and the guest displayed nine while the published tick and movement acknowledgement stayed fenced. Both native processes passed. The original Python oracle stopped because it equated the original six-common receipt with the nine-common pending total. The separate cold guest receipts credited six and three, for the correct balance of nine. The original failure logs and cold profiles are retained.

The follow-up compares the original immutable batch with its own receipt and separately reconciles every eligible source and value claim held at the boundary. It measures the original age and holds the view, movement acknowledgement and grant identity while the stall persists. It verifies each resumed remote batch against the original outbox and recipient application on cold readback.

## R193 exact writer retest

Pinned cold import and the stamped Windows Dev export passed. The separate local and guest issuance refusals held at 5.024317 and 5.019417 seconds after first eligibility. In the guest-issue arm both views held tick 204. The inspected host capture shows three pending common and the guest capture shows nine. The original six-common signed grant and the later three-common signed grant each applied and acknowledged under its own key. Both cold wallets held nine, with the host ledger containing only its ordinary credits. The guest confirmed movement acknowledgement three after repair and presented tick 228. The local-refusal arm held six common, committed the same batch after repair and cold-reopened with six per profile.

The role reversal control on the production-identical `fe98174` build reopened the two original earned grants, applied 15 common to the original guest and preserved the same application and acknowledgement receipts through another connection. The final guest balance was 21. The prior source profiles remained unchanged.

The normal Windows custody witness passed on `edad67d`. In headless and rendered runs, separate native processes reopened the original signer, certificate and ticket at generation one. The exclusive profile lease refused a concurrent open. An unavailable protection provider still allowed solo entry. These results complement the original application custody fault cases and the cold pairing and role reversal used in the settlement matrix. [Windows custody disposition](WP23-platform-provider.md#r43-provider-integration-on-dev)

Reproduce with `.qa-evidence/R189/build_candidate.py` in `dispatch-only` mode and `.qa-evidence/R189/verify_candidate.py` with `currency-deadline-by-recipient`, `currency-original-reconnect` and `profile-custody`. Repeat `currency-split-repair`, `currency-recipient-commit`, `currency-issuer-commit` and `terminal-commit` against R190. Challenge the distinction between the aggregate pending display and each immutable receipt. Review the full WP23 acceptance alongside the R190 disposition. Original-host recovery remains on WP24.

## Retained evidence

The paths below are relative to `.qa-evidence/`. The R190 settlement reservation `46e1c5ceda4d44278a9e76f864bcb741` and R193 repeat reservation `3ea898548892498eba7b477f3afd1de9` retain the original failed check and native data. The first passing individual control uses job `9271df64693048babdaa527dd78cf673`.

| Evidence | SHA-256 |
|---|---|
| `R190/settlement-controls/native-results.json` | `e942a8beb9879a57742ca1cc296e6a9cdf699de09f0244f70ee6d2686655cf6d` |
| `R190/settlement-controls/terminal-commit/terminal-victory.json` | `1a69a21645c12b082e364731298bc8c26e66036f57f449a86fad9687fed7ad5b` |
| `R190/settlement-controls/currency-split-repair/partial-currency-repair.json` | `d210b90dbca2fdbbb273f02a2f45bce82e5e30306d1c9048395be099ef73ce36` |
| `R190/settlement-controls/currency-recipient-commit/guest-commit-crash.json` | `f5c87d8c3ae2845d71f23ffcfc1fbf3067f8cf07f32e00a26fe024e29ec7beda` |
| `R190/settlement-controls/currency-issuer-commit/issuer-commit-crash.json` | `b7fbdbbcec8c1bb46695a717a9fc33ce2ba89f4426250fd6488c86b4e0b3e5b8` |
| `R190/settlement-controls/currency-individual-deadlines/deadline/bob/host.log` | `b72528048094834e25f20ee8441b0f0c72cc162556df9446177b16e35bdbe463` |
| `R193/fe98174/dispatch-source.json` | `1492480fa8182a55148868e62a9ff8f626fd2a54b46571e92c289b7125e569b1` |
| `R193/native/currency-deadline-by-recipient/deadline-seat-reconciliation.json` | `1634375ced022ec072979efb99ac60d2c61f9813eda24e13dcba0b591bda74fd` |
| `R193/package-regression/currency-deadline-by-recipient/deadline/bob/host.log` | `197d4550cc1d88f707c27dd007c60580f50eaa11968f73810c5bb40b03e02645` |
| `R193/package-regression/currency-deadline-by-recipient/deadline/bob/guest-cold.log` | `21d8dd0f36aba2b7a43084e0a3bd73c7a928383f404e8587920db8681d6d43be` |
| `R193/package-regression/currency-deadline-by-recipient/driver.log` | `bbe880eb1803399cf870b95b3e91e9746e9d043152168cd0aefc302ac1083d47` |
| `R193/package-regression/currency-original-reconnect/earned-reconnect.json` | `a834d3073141e3b4192117b59eb2b8cfcd86fdec31cc05ebcaf04abbd442b781` |
| `R193/edad67d/dispatch-source.json` | `b35a53473d93f9ae2b404427c39c1d84d94dfe1ef4bc0fa5c85d56bcf75396f6` |
| `R193/verify_deadline.py` | `1570692c55cbf8240df2456746415b51838a98c4afa67b04e770ea88ef63598d` |
| `R193/exact-deadline/currency-deadline-by-recipient/deadline-seat-reconciliation.json` | `5dee385866c1ca1459ca237c1fe2c006f6678fff43324e55d2e8603e089e651f` |
| `R193/exact-deadline/currency-deadline-by-recipient/deadline/bob/host-held.png` | `aa01b79daee22373ad7485088c626b1e42430db2b5bd6e902ba8f36b8e85bdf2` |
| `R193/exact-deadline/currency-deadline-by-recipient/deadline/bob/guest-held.png` | `b70c78c6747e7d98702f8bb22e3f4b3df21fbcef55df25f4f8752bc6159c621d` |
| `R193/verify_custody.py` | `e7f8422ca3f43f7e02876e95f065a983eaeb2592f2a361c14093dcfe565b52ee` |
| `R193/custody-regression/profile-custody/normal-profile/platform-profile.json` | `c5713151c04ba84b65d1c9598829ddb15da17d0ee9524af4510ebfb75aba9135` |
| `R193/custody-regression/profile-custody/normal-profile/rendered/reopen.png` | `5ff65e1e98c1d65e3afc1a0f611a798cb6937e1d40fde3ecf9151b533d1535c8` |

Exact R193 deadline and Windows custody inputs are under managed jobs `7442a88e7cae474586e7187d366bf563` and `c5d9ac289cec4701af000d826da9139a`.
