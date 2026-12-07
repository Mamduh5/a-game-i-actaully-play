# R190 Guest movement continuity and active recipe inspection

**R190 INTEGRATED** at `794dd4de`, closing `WP23-R179-F1` and `WP21-R186-F1` on `dev`. Antigravity/Gemini independently verified clean-archive 837/837 GUT, 2/2 adversarial `ROOM_STATE`/fallback/recovery checks, and all six native loopback suites on `6cabcda2`. [Independent disposition](REVIEW-2026-12-07-antigravity.md#m4-room-and-settlement-dispositions) · [R205 integration](DEV-INTEGRATION-R205.md)

**Writer handoff.** Codex releases `3517247acfe6b829d3bd299e95f93bc1132cb64e..6cabcda271939a56946db0ae0c486899c3d42be7` (tree `0b94778bd6a2cde6b1763a36d2da070cd42c4d09`) on `work/r190-m4-native-room-findings` to Antigravity/Gemini. The checkout is `.qa-evidence/R190/room-worktree`. The candidate composes with the integrated Blade scopes. Review the movement and recipient view cut, active and downed personal recipe inspection, and the original host departure boundary. [Independent findings](REVIEW-2026-12-07.md#two-native-integration-findings)

## Movement publication

The stamped diagnostic `335ef208b916b23ad4da00bc98f8f6ea6c273b08` reproduced WP23-R179-F1. The host sent acknowledgement two from tick 18 and closed at 55. The reversed guest applied movement states through tick 12, presented view tick 18 and reached the exit check with acknowledgement zero. The first fixture correction ordered the exit after a guest acknowledgement. In `05fd7a5` the reversed guest confirmed acknowledgement two in a full baseline at tick 27 and then rendered view tick 78 while movement remained at 27.

The shared room treats a lead greater than four scheduled snapshot periods as a missing movement update. The guest pauses voluntary prediction and requests the full cut on the existing reliable retry path. Prediction resumes when movement catches up or the new baseline arrives. The fixture records both guest frontiers before departure and requires the actual host end notice. Settled terminal witnesses use their existing final-cut and resync controls. The first fixture correction incorrectly required an active movement observation after the terminal hook had already awaited host departure. The later revision confines this check to active rooms.

`f8fa1e9` matched guest movement and view before all four ordinary exits, and the active and downed recipe and shared victory witnesses passed. Its reversed circle arm confirmed contact but failed to continue after expiry. The same-scope recovery took the focus-loss path that queues a zero-axis command. The latest revision requests a fresh baseline and preserves the accepted destination, movement and key releases already queued for the visit. It discards pending discrete actions.

`12ac8c3` passed all 836 GUT cases, four exits, active and downed recipe inspection and shared victory. The reversed circle arm still missed its held-contact observation and the first Wildborn guest missed its rendezvous. `6cabcda` carries the movement and view of each ordinary closed tick in one sequenced message when both fit the existing packet budget. Guest decode verifies the matching epoch, baseline and tick before applying the cut. The oversized fallback carries the full view using the existing messages and recovery path. Baselines and terminal results use reliable delivery.

## Personal recipe inspection

The R186 production sidebar stays bound to the opened original profile. The diagnostic reproduced both active learner assignments successfully on one stamped export and recorded each guest before opening, after opening, after further view ticks and on return to the frozen offer. The correction keeps those observations in the Dev fixture. It orders ordinary host departure after the guest completes its observation and checks cold knowledge and the original acknowledgement. The controlled recipe and XP pacing keep their R186 scope.

The active diagnostic passed and storage finalization rejected its shared staging hardlink. Its native profiles remain available in job `7eb92ca626f64262877ad13c3f60ffd8`. The current driver uses managed copies.

## Exact writer retest

Pinned Godot 4.7 import, **837/837 GUT across 82 scripts with 50,861 assertions**, and the **369-file Windows Player** exclusion audit and isolated boot passed. The added unit case applies a sequenced room cut, rejects a reliable envelope for it, and rejects mixed ticks and a wrong realm. It checks the existing packet boundary and matching acknowledgement. The recovery controls preserve a queued destination and clear pending discrete input.

- Both host assignments completed both exit orders with guest acknowledgement two. Movement and view matched at ticks 21, 15, 27 and 24. The host-first arms recorded the guest's cut before departure and the guest received the end notice.
- Both formation caster assignments held a confirmed contact and crossed after actual expiry. Placement at ticks one and six expired at 181 and 186. The guests confirmed contact at ticks 39 and 42. Both ordinary Wildborn rooms completed with authenticated guests, advancing movement, visible directional warnings and spines. Their authority ledgers posted 365 and 685 Wildborn XP.
- Both active learner assignments showed the offered recipe only after personal settlement and reopened the original frozen offer after passive inspection. The captured learner frame shows Spectral Lance and Force as requirements for the verified recipe. The observer's panel was empty and both cold profiles matched their personal receipts. Both downed guests retained the recipe and resynced the final defeat. Both controlled victory guests resynced tick 90,601 and cold reopen retained 173 common and five rare per profile with the original issuer acknowledgements.

Use `.qa-evidence/R189/build_candidate.py` and `.qa-evidence/R189/verify_candidate.py` on the exact checkout. Run both room exit orders with `AGIP_R190_EXIT_WITNESS=1`, then the active and downed recipe, shared-victory, live-circle and Wildborn cases. Challenge the return from a missed movement sample, a reliable scope replacement during active input, and a full-size fallback view. The native runs used two Windows peers with the same Dev export on private loopback. Package closure and original-host recovery retain their own gates. Native profiles are retained under managed job `176ad1886ceb4f1fa89d57ec7b391bd2`.

| Evidence under `.qa-evidence/R190/` | SHA-256 |
|---|---|
| `335ef20/dispatch-source.json` | `7ff5597de2a2e36d56d155e3a74edfefd0ca5337c1535815c0f7d8bc0b4d7b43` |
| `before/room-exit/bob-host.log` | `18abfa777af71592b85c694ba01941d71bdf3aa7456e1333476001a670707163` |
| `before/room-exit/bob-guest.log` | `3a8b104cae40056fe5778ee0904d2729cc172950e500fce49c9c1fba8cc07d7f` |
| `before-active/active-recipe/recipe-sidebar.json` | `b3761796e663e32396270bbd2c375bedefa1e337d33500bb0e2ca03aad4161ed` |
| `after/room-exit/play-review.json` | `024e87919bcf7e507fe7669f08f31028fc4de1bba16661f590859f2f4a3222b9` |
| `after/downed-recipe/alice-hosts/guest.log` | `23fb4238f8f711a7dd533c0b202db1e1938ffbb644ff4e443a5d1828d6037b97` |
| `after/shared-victory/alice-hosts/guest.log` | `fa55430c49bda924e0fa4b0775a4e950a2f320c41831d0101e92a8491a35ed3d` |
| `after/shared-circles/bob-guest.log` | `6791dbf35692651f79dbb752ee90182abf0c9f9c25ffa99f45866415381d4243` |
| `12ac8c3/dispatch-source.json` | `8261eae15864b8305d5c7e23e1210dfc716a789a92c9ab0f76d4a2dfc12190f9` |
| `12ac8c3/gut.xml` | `9bf9fb73206d7a2867d661c513522fb0c0bb2406db847440a6e8c529a45f1408` |
| `final-preserved-movement/native-results.json` | `b0038f38e590c02da99c0c7744dcf7d86633b27c1ce2c2306687a00215d3a33e` |
| `final-preserved-movement/shared-circles/bob-guest.log` | `f1378b3daa9699e85eafc3c7a0bf5b6daab977710d3d87a35537666b46360d43` |
| `final-preserved-movement/shared-wildborn/wildborn-room/alice-guest.log` | `d94b5ea863f771ab283979f14f6cfd1c39a9fdaf1153a5062be3876d21c04b9e` |
| `6cabcda/dispatch-source.json` | `c871ec3589dee3c58a9764c477040312451b5c5498fa21ea396bd7c657837f38` |
| `6cabcda/gut.xml` | `10f6d94e3d5be8a2ffee47ee29239a6383e4b05f42d9c1adbee1b1f019753ca5` |
| `6cabcda/player-manifest.txt` | `5af1f02f013b48b9504e7c261aa2a5ec3f6166842dbf0a4cf77846eb0d537aba` |
| `paired-native/shared-circles/circles-review.json` | `1664b670a24abdc7a45de8fc13bc3d41f9c72988cec3f4f9f27ae5449abe56e6` |
| `paired-native/shared-wildborn/wildborn-room.json` | `a4391f4fc9ff693b47861ecfb510f2f6e6207af3494d0435b0e4091fa36aceba` |
| `paired-native/room-exit/play-review.json` | `8e3abf92a8ab9944572b1557e4d6aa22eede4e5d2acf569c6f8798249d2f554e` |
| `paired-native/room-exit-crossed/play-review.json` | `6e5f96cffd088bd446ffd1b0f7bd39738aed73da82333d2aa096f4125c005bd4` |
| `paired-native/active-recipe-frontiers/active-recipe-frontiers.json` | `6574c775bf9c59f6a4e0ab5913cbf32d1a85622069b6304ccf721729964b9b31` |
| `paired-native/active-recipe-frontiers/guest-recipe/guest-recipe-final.png` | `bbc702b8d2f5cb2636d6e59caaa1d729ac353ca36c8ac8005d14745065e87055` |
| `paired-native/active-recipe-frontiers/guest-recipe/host-recipe-final.png` | `ca50e5bc76ce12deb6ee3e011c61a4175dd97f331145111e1b037bce795f9aca` |
| `paired-native/downed-recipe/downed-recipe-sidebar.json` | `4f3652859cc457ab8582ac6450e82491627c8dd3317cc6db418af42c110e17c0` |
| `paired-native/shared-victory/victory-room.json` | `7e8608d691f0066690dd6b8071ab33bd42c2d4da0464be592b3d72b64844d134` |

Storage job closed 7eb92ca626f64262877ad13c3f60ffd8 failed
