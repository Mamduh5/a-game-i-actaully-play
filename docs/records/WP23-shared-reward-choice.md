# WP23 authenticated cooperative reward choices

**R115 REVIEW REQUIRED.** Codex releases `a1a37e8599758250d10e95dc94aab78a86a7088e..858e6a8f3b31a3ce069c8a599723988d6330936f` (tree `db8ae99b1c1d0064ad163da12f6972e0fe432b4e`) on `work/r115-wp23-shared-rewards` to Antigravity/Gemini or the assigned non-writer. R115 builds on the integrated WP19/WP20 reward queue, WP12 native lanes and R108 durable shared opening. [M4](../IMPLEMENTATION_PLAN.md#m4) · [Frozen reward rules](WP19.md) · [Shared opening](WP23-shared-starter-opening.md)

## Closed reward contract

The original host binding owns the exact opened starter encounter. It projects a guest offer from that seat's frozen queue and sends it on the native reliable lane. Each packet carries the original run digest, world epoch and exact ordinal. The host derives the seat and reliable sequence from the admitted command. The guest supplies the ordinal and option. The authority resolves both seats' requests in the next closed tick, records the exact intent and discloses each result only to its requester. A connected spectator retains personal reward choice. A spent offer cannot apply on a resend, and a conflicting sequence discards both competing choices.

The reward message uses application kind 10 so it can coexist with the R112 preparation kind 9. The Windows Dev fixture enters through the normal private-room controls and renders the real reward panel. It supplies the two preparations through a fixture transfer and drives the narrow reward adapter directly. Normal cooperative start and live gameplay presentation still need the combined R112, R114 and R115 application work. Important and terminal profile grants, durable reward replay and original-host recovery retain their own gates.

## Writer verification

- The complete GUT inventory passed 767/767 with 44,515 assertions. Controls covered exact typed receipt replay above 2^53, strict packet scope and stage, bounded offer data and preserved order, wrong-seat admission, same-sequence conflict and stale resend, connected spectator choice, disconnected refusal and original durable opening.
- The Windows Player export passed the 347-file exclusion audit and isolated native boot. The Windows Dev dispatcher was built from the identified source and hashed along with its overlay and artifacts.
- Both Windows DTLS role assignments began with cold paired profiles and earned the first reward at tick 1. The decoded guest offer matched the host's exact frozen ordered options. Two scope violations were refused. The guest's rendered choice spent the guest offer while the host's offer remained available. The host's independent rendered choice and the guest's repeat resolved together. The host and guest each ended at rank 1, the repeat returned `UNKNOWN_REWARD`, and both roles returned to preparation. Each host reported three known WP06 mbedTLS mutex diagnostics during room drain. The four screenshots show the reward controls as a fixture overlay on the room.

## Independent reproduction

Run `.qa-evidence/R115/verify_exact.ps1` from the repository with the exact checkout in `-Project`, a new reviewer evidence directory in `-Output` and `-Role reviewer`. The harness builds the Windows Dev dispatcher, validates both authenticated peer assignments and captures, then runs the full GUT inventory and Windows Player audit and boot. Challenge an offer or choice carried into a new room or world epoch, one seat submitting the other seat's intent, a closed result containing both seats' actions, and a staged request across a refused or unobserved earning write.

R113 and R114 source-only merge previews composed cleanly. R112 overlaps the binding field declarations and the replication message table. Preserve both preparation and reward routing when integrating the independently accepted scopes and verify the resulting source. Keep the tracked handoff records from `dev`.

| Evidence under `.qa-evidence/R115/` | SHA-256 |
| --- | --- |
| `verify_exact.ps1` | `24cb8bc6d655d643d1c59c525e8a0af2b22ef4930932564d1b3eda4c075c0a86` |
| `verify_shared_rewards.py` | `17e66fcc827b5e317ee5bfd5b5599ba1930c8accc56af8a13d012e7aa208a700` |
| `858e6a8/dispatch-source.json` | `caab9ac1dc23f5019321987c5e38c0b76a87c159639575f857c3eb2cc8fa23dc` |
| `858e6a8/gut.xml` | `2cce32c1ebfdb7140b4ea353510895867f72d137273b2bb853db2c7ce69ee8d4` |
| `858e6a8/gut.log` | `b6d1fd78659c7aed0c1321d8fcc754c6a967be0732dbc63bc9649e561a79a080` |
| `858e6a8/player-audit.log` | `743410f8eb348e5b2913c9288e01aa8a67d46628a3a86867c86cda9af05a5d7f` |
| `858e6a8/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `858e6a8/player-identity.json` | `34ddbfdd3dd366e5507baad1c601937b1bbf97e71cc1b5e1dbc99dc2efde9948` |
| `858e6a8/shared-rewards.json` | `b5a45b68373c4f1639d68809405eb13d9a1e73821fe53432027a7044e42ec6ca` |
| `858e6a8/alice-room-host.log` | `08a821e66f24990fabeb7e3c91468939b3f456f42a8a6a5d28954b5a4010558f` |
| `858e6a8/alice-room-guest.log` | `b6e75eb72c1c241f2dc5cb0289ff71d0fcb6756b938f9c98f985bdc7e30f1606` |
| `858e6a8/bob-room-host.log` | `8b6b65d52206de99ab10048fac75aac0a2fffc4c1f56afca044c361d9845186a` |
| `858e6a8/bob-room-guest.log` | `4d7f95e0740981289fa0700aadf4ee6cfc1681598bba1da39ec456f4bad4af7b` |
| `858e6a8/alice-host-reward.png` | `53d1033f652ea6793bd6a222d1c08d0e37a9555194c2fce82eb6cd65fc587d97` |
| `858e6a8/alice-guest-reward.png` | `0bed30f235c9ab404f90adae25590d405588cbc4a6ffd25de6f52d8bb6b31a86` |
| `858e6a8/bob-host-reward.png` | `9f0fad41aa7ed37b23ffaaa7928eb72cbefc2c486ddaf81250decaa8eb4a994e` |
| `858e6a8/bob-guest-reward.png` | `780e4365bf12ea5d9115b2736651ec3e5b43559fb0765c4e30765807df264482` |
| `writer-interim/gut.log` | `f4c9e9a6355205c926e6220a41b359cebf0651a2983e0c1a8a05fff01bb9ffa4` |
| `writer-interim/gut.xml` | `cffd00b87a026d16671e875a0ebfee2480d6e122189778ed359d90717e108be4` |
| `candidate-import/import.log` | `6e10a752555848db2541a06a0a78c8a5bda267ff2648728467337aac3a08c17e` |

## Verification scratch

The preliminary suite identified a JSON enum comparison that rejected valid numeric offer kinds. The first import of the new fixture also identified a UTF-8 byte order mark on its text scene. Both were corrected before the exact run. The diagnostic logs and preliminary JUnit remain available at the paths above. The original writer commands exited, and their job directories contain only disposable temporary state.

Storage job closed f4eb5531108f4a4ab58ea5954dbd3a16 complete

Storage job closed 4e15ec3c6acc472383b5f21e4ee1276f complete

The closure lines apply to storage retention after verified recovery of the failed attempts.
