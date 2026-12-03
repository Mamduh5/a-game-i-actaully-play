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
