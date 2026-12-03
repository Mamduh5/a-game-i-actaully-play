# WP23 native entry composition

**REVIEW REQUIRED.** Codex releases `3d7e3405568defeb228d31702d7071c5a5b278f0..9bad50e813e0ee065d0e64612258fb6eccb285ca`, tree `cf5c366e3a1ea3281f3cc6a73a9c7069a2c0d366`, on `work/r49-wp23-native-entry`. The exact composition inputs from landed `c986060` are [peer selection](WP23-peer-pairing-entry.md), [invitation transfer](WP23-private-invitation.md), [reclaim custody](WP23-reclaim-custody.md) and [acknowledgement](WP23-reclaim-acknowledgement.md). Each input retains independent review, alongside review of this application connection owner.

Use the invitation's exact initial seat, original run and authority generation against the selected host certificate and guest signer. Make the socket available to application commands only after READY and confirmed local proposal retention. [Approved private transport](../TDS.md#tds-security)

## Writer verification

The rehearsed owner opens one private initial connection from a paired local profile and can export a short-lived invitation. The native holder fences commands until READY, verifies current profile ownership during every pump, retains the guest proposal under Windows protection and rechecks the profile and live attempt before ACK. Voluntary guest exit uses authenticated LEAVE. Pending retention retries at 250 ms while the 7-second admission deadline remains in effect. The 120-second invitation window governs only the initial offer.

- Cold import and **677/677 GUT** with 33,679 assertions passed at `c6f62614868765bf9f5a4959bdd3b73c0c2e2333`. The final commit adjusts only the disposable native witness's static reference type. The final exact 335-file Windows Player exclusion audit and isolated boot passed.
- The final Windows Dev split-process witness created and paired two distinct profiles through the normal profile scene, then used those cold profiles for both host assignments. The guest saved the exact socket proposal in its verified profile, read it back at READY and exchanged a reliable application message. The host observed one orderly guest departure. Scoped WP06 drain diagnostics occurred three times per host, with zero guest errors. The ordinary solo opening still settled and reopened with six currency.
- The current link owner hands ready sockets to the next application consumer. Host and Join controls, cooperative run assembly and game-state replication through the normal application, signed discovery and award closure, and whole-run recovery remain pending.

Independently test wrong pairing or certificate, lease loss during credential storage and initial offer expiry. Repeat both native profiles with `.qa-evidence/R49/run_private_entry.py` under the managed Windows Dev dispatcher. The first Dev export rejected an untyped fixture reference. Its diagnostic was retained at `.qa-evidence/R49/verification/dispatch-export.log`.

| Evidence under `.qa-evidence/R49/` | SHA-256 |
|---|---|
| `verification/gut.xml` | `0b288ea3142a89fc1c8305840a39aeff316b84734fee4958b23a8dc884cdfac6` |
| `native-corrected/player-manifest.txt` | `5f003394ed7bd3e88b6d25ab536ff4ad6cbe8877ff540f92ceda76dbae512e92` |
| `native-corrected/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native-corrected/dispatch-source.json` | `addeaff8af9932688a2f4309183552e3285dfed8dbac868d6bd84b583bbef6e9` |
| `native-corrected/private-entry.json` | `c8c3d2318dcdb612bad2cd2972654724e8394875e220c46c0727b1a1a23432e2` |
| `native-corrected/peer-pairing.json` | `ea848569727e37df73a7a90ed94990a26c10c38b800b2863372d34a9d8b69d70` |
| `native-corrected/native/ordinary-opening.json` | `d032c09dfad05951818b96956c11393583cfc85b344d6281f5b55ffe7899d336` |

Storage job closed 8a011ef6f7e34fc7927c38d2d517860b complete

<a id="independent-antigravity-disposition"></a>

## Independent Antigravity disposition (WP23 paired native entry stack: R44, R45, R47, R48, R49)

**APPROVED FOR INTEGRATION WITH NON-BLOCKING LIMITATIONS** across the composed head `3d7e3405568defeb228d31702d7071c5a5b278f0..9bad50e813e0ee065d0e64612258fb6eccb285ca` (tree `cf5c366e3a1ea3281f3cc6a73a9c7069a2c0d366`, branch `work/r49-wp23-native-entry`) and all four constituent scopes whose files match `9bad50e8` byte-for-byte with zero overlap diffs (`R44` `7027d1ce` 11/11, `R45` `270e4749` 7/7, `R47` `8da5c5df` 7/7, `R48` `d9f6f1cb` 5/5). Reviewed independently by Antigravity/Gemini on 2026-12-04.

- **Security, custody & lifecycle audit:** Audited all production modules (`src/profile/profile_peer_pairing.gd`, `src/profile/profile_identity_file.gd`, `src/profile/profile_local_identity.gd`, `src/profile/profile_guest_reclaim.gd`, `src/transport/native_session_invitation.gd`, `src/transport/native_session_guest.gd`, `src/app/private_cooperative_entry.gd`, `src/app/main.gd`). Confirmed canonical SHA-256 card/fingerprint verification and idempotent pin enrollment (`ProfilePeerPin` + `NativeHostPin`), strict canonical JSON/integer/hex and private-IP validation prior to socket creation, DPAPI-protected reclaim credential storage bound to `(profile, local_signer, host, run, seat, generation, sequence)` with readback verification and monotonic generation/sequence enforcement, hard command fencing (`host_socket()`/`guest_socket()` `null` until `ready()`), re-verification of profile ownership and live proposal identity before ACK, and credential zeroing on handoff/admission/close.
- **Independent clean-archive verification:** Verified all 35/35 writer SHA-256 hashes across `.qa-evidence/R44`, `R45`, `R47`, `R48` and `R49` and inspected rendered pairing UI (`alice-paired.png`). On a clean `git archive` checkout of `9bad50e8` in managed scratch (evidence under `.qa-evidence/antigravity-review-2026-12-03/wp23-entry-stack/`):
  - **Independent adversarial probe (`probe_wp23_entry_stack.gd`):** **65/65 checks passed** (`0` failures; only expected deliberate PEM/cert parse diagnostics and scoped WP06 drain mutex diagnostics):
    - *R44:* pre-published pins without SQLite commit refused on `reopen` and idempotently recovered on `enroll`; malformed/self/non-canonical/extra-field/private-key/bogus-cert cards with matching SHA-256 rejected; rotated peer key under old profile name preserves original binding; tampered host `.pin` file refused until restored.
    - *R45:* cross-peer host/guest replay, non-canonical integers, uppercase hex, public/wildcard IP and oversized input rejected before socket; `clear_credential()` zeroes bytes and empties text.
    - *R47:* conflicting simultaneous retainers on the same store/context resolve with exactly one winner; older generation refused after rotation; unreadable/corrupt payload blocks overwrite; mid-await profile close fails closed with zero commit.
    - *R48 & R49:* wrong host pairing and wrong guest identity refused before socket; expired offer returns `""`; hard command fence before `READY`; live loopback DPAPI retention + readback + single-use invitation cleared & replay refused + orderly `LEAVE` observed by host; async retention completing past live `_deadline` returns `ERR_TIMEOUT` with no ACK/`READY`; mid-retention profile lease loss aborts admission cleanly.
  - **Regression & Player boundary:** Cold import passed; full **677/677 GUT** (`0` failures, `0` errors) passed; 335-file Windows Player export, exclusion audit (`player-manifest.txt` `5f003394...`, exact match to writer) and isolated boot (`player-boot.log` `150bd020...`, exact match) passed.
  - **All five native Windows Dev drivers + R31 passed on one clean-archive dispatcher:** `R49/run_private_entry.py` (includes `R44/run_pairing_native.py` and both host/guest DPAPI-retained entry arms; `private-entry.json` `c8c3d231...`, exact match; inspected reviewer `alice-paired.png`), `R45/run_invitation_native.py` (`receipt.json` `3e36b3e1...`, exact match), `R47/run_reclaim_native.py` (four separate native processes across gen-1/gen-2 + crossed-run refusal), `R48/run_ack_native.py` (`receipt.json` `be550609...` and `retained-ack.json` `791da55f...`, exact matches), and `R31/run_opening_regression.py` (`ordinary-opening.json` `d032c09d...`, exact match).
- **Non-blocking limitations and retained gates:** Host/Join UI controls, cooperative run assembly and gameplay replication through the normal application, live signed discovery/grant closure (WP21/WP23), whole-run recovery/reclaim dial (WP24/WP33) and scoped WP06 host drain mutex cleanup retain their separate gates.

| Reviewer evidence under `.qa-evidence/antigravity-review-2026-12-03/wp23-entry-stack/` | SHA-256 |
|---|---|
| `probe_wp23_entry_stack.gd` | `6f74dd2656b705fe7e2cbf818d04aac83a94d7a85cda93383a1dfda45d4e4f34` |
| `adversarial.log` | `05dfe0cf9dddad86b91801897f61b2d578d09b2a599c6ab47557379a8b4f7c15` |
| `gut.xml` | `975b943091ffcf7351994d8819fa1cf9ce8f562808065ead75c5e3fd13b0d67b` |
| `player-manifest.txt` | `5f003394ed7bd3e88b6d25ab536ff4ad6cbe8877ff540f92ceda76dbae512e92` |
| `native/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `native/private-entry.json` | `c8c3d2318dcdb612bad2cd2972654724e8394875e220c46c0727b1a1a23432e2` |
| `native/peer-pairing.json` | `cb6a58e1c5ca8b510136c480a4584e640422de72e8c35e3763ca2ef620ad0c6d` |
| `native/alice-paired.png` | `461b072adb8b1223afa03cedc0227c8955aeac550b8ce4abccf40407e87160d3` |
| `native/native-invitation/receipt.json` | `3e36b3e1bd3ff3735171b06528cc0233bcf354d9c623aa5d7d9da86270b88f3f` |
| `native/reclaim-custody.json` | `f68b6dcce51f3ff44cff054a0b55de8fef5114fc4ff0cb03e660322a5551b061` |
| `native/native-ack/receipt.json` | `be55060919d04cad950fb241cb5bd9adb431dd6f5d1f73a30e59dc23861afecf` |
| `native/retained-ack.json` | `791da55f2ee22e54eac834f8f7fd1d22112ebaabba6ab83e0fa6a12d407b2adb` |
| `native/native/ordinary-opening.json` | `d032c09dfad05951818b96956c11393583cfc85b344d6281f5b55ffe7899d336` |

An earlier reviewer probe-harness typo (`hb.departed` vs `hb.departures`) was superseded by clean run `cae5e8a5bfdd4883beb4cc85fd6840f3` and holds no unique diagnostic evidence.

Storage job closed 2ecad814557b4307b8c9ab7c7beb281d complete

<a id="paired-entry-landed"></a>

## Paired entry integration on dev

**INTEGRATED.** The independently approved `9bad50e813e0ee065d0e64612258fb6eccb285ca` landed at `9fd4b9cbde618a70d6d937152cd91d68de35216d`, tree `c2608506a231c0ad021afc07624444ccf939af43`, with prior development head `8a16b005b5c06368edda3349830416d2e19364be`. The pre-merge tree and the realized tree matched. Every file outside `docs/` is byte-identical to the independent candidate, including project settings, dependency inputs, Dev fixtures and tests. The review's 677/677 GUT, 65/65 adversarial checks, 335-file Windows Player audit and five matching native drivers apply to those inputs.

Open a profile, set up or open its Windows identity and use **Pair a peer**. The normal profile now verifies and reopens the selected peer. The integrated connection owner authenticates the private invitation, keeps the application socket fenced until READY and retains the guest's proposal under Windows protection before acknowledging. Normal controls for starting and joining the shared run, cooperative gameplay, important grants and whole-run recovery still need their own acceptance. [Independent disposition](#independent-antigravity-disposition) · [M4 exit](../IMPLEMENTATION_PLAN.md#m4)

### Integrated worktree closure

The checked source branches remain reachable and the independent evidence remains in its separate reviewed directory. The five inactive linked checkouts have clean source, no outstanding ownership or storage lease and only regenerable cache files.

Storage worktree closed 7027d1ce39eb9d846c01d8db9c6a0ff4dc69289e D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R44\pairing-worktree

Storage worktree closed 270e474925959a28025f6765c4474cf44f926e6e D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R45\invitation-worktree

Storage worktree closed 8da5c5df281c1a47639efc488d9f800d4529e0de D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R47\reclaim-worktree

Storage worktree closed d9f6f1cbc8627ae90be01f610173c613b49635e4 D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R48\ack-worktree

Storage worktree closed 9bad50e813e0ee065d0e64612258fb6eccb285ca D:\Mamduh\Personal\a-game-i-actaully-play\.qa-evidence\R49\native-entry-worktree

The final checked `git worktree remove` retired all five and preserved their branches. D: free space rose by 6,676,480 bytes across the retirement while the separate R54 verification was active. Source and evidence remain available at the revisions and paths above.
