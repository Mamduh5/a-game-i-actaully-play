# R19 independent checkpoint review

Temporary independent Codex reviewer, 2026-11-30. The owner's temporary non-writing reviewer assignment applies. The local review queue was discovered on `dev` at `1290cfd1fda7267fce38cce45f539ae392c4db7b`. [Temporary assignment](../IMPLEMENTATION_PLAN.md#temporary-independent-reviewer)

Completed **9 of 27 exact checkpoint dispositions**. **2 approved**, **6 approved with non-blocking limitations**, **1 require changes**, **0 have incomplete verification**. Rehearsal dispositions are recorded separately in the relevant checkpoint. Each parent package retains its acceptance and qualification gates.

Fresh source archives used pinned Windows Godot 4.7.stable.official.5b4e0cb0f, isolated profile and cache data, the repository's SQLite bootstrap, the exact GUT test inventory, Player pack exclusions and normal Player boot. Release-path checks exported Windows Dev with only the named fixture entry changed in each scratch copy. Native peer runs used distinct authenticated loopback processes. Ordinary profile outcomes were checked in new processes.

Reviewer evidence is under `.qa-evidence/r19-codex-review/`. The `through-9.sha256` manifest lists 484 files and hashes to `dc601df5799c045491585370851fddc86f45d8cdad548fb1c5315c221734d71d`. The review verified all 3,115 entries in 38 published writer manifests. The comparison results and source hashes live in `writer-manifests.json` and each candidate's `cold.json`.

## Exact dispositions

| Checkpoint | Base → head | Disposition |
|---|---|---|
| [WP25-GT2 atomic gateway binding](#gt2) | `0912981c74ec8bbf22bd10c4a573ed5d49836efb` → `46442908233713b4b72af3fa381114cc8afd4349` | **APPROVED** |
| [C08-ES2 one paid Sword Echo](#es2) | `aa302934d27ed2fec00883468704898e43ae42e6` → `0674748253741aedf6fd2dded707716157c9b700` | **APPROVED** |
| [C08 Battle Tempo and Spinning Blade rotation](#blade) | `972304dbe8b8533687b4d68bf28478389592d0a7` → `30382d3bacde36aa46726d2c23623eb6f8adf318` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP18 two rescuers across three native seats](#rescue) | `c2847b324c7a3d25da044ff4dc3fa1f45a6be6fa` → `cd4bcb323dc581ee78a1ec6dfb535393e6313d96` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C08 rank-five Peak Performance](#peak) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `c688d9e887ed9f5643db812cc761b91478581d00` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C24 wave impulse order on the live frontier](#wave) | `2ec79657b609c4fcd2ee4a435d254e000002d1b2` → `57292203525b641a88bf51fa36365762193b95fb` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP25 playable normal solo gateway](#gate) | `fa6f7147a4df3ccc15d60542763c1f7b83219d98` → `b527552eb8c74051d4aa9021420b5557fb49dd40` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Tempo retention from Lingering Essence](#retain) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `bbdce9015a6a559ffb0c6bff2380bfd46145e02e` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 replayable solo opening](#opening) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `4cc214e997eeb5a08528be29e12d7107395d5f6d` | **CHANGES REQUIRED** |

<a id="gt2"></a>

### WP25-GT2 atomic gateway binding

In the original counterexample a different same-run party was refused and neither live route lost its ability to register. A new late-failure control first reserved the foreign east conduit, allowed the attempt to reserve the preceding approaches, then exercised the rollback. The existing east reservation was retained, the attempt's west reservation was released, and both adapters registered for the real party. The GT1 foreign trial remained refused. A fresh native normal run held the trial on the refused write and recorded exactly one reset at 90,000 on reopen. [Owning record](WP25-gateway-trials.md)

Cold import, **491/491 GUT**, Player exclusions and normal boot passed.

Rehearsal `e3cac87c92a0542b2e454c60178824cfb72fc427` from `46442908233713b4b72af3fa381114cc8afd4349` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 534/534 GUT and Player audit passed. Four fresh native countdown runs matched across render modes. Rendered early and ordinary entry kept the staged trial until the one durable reset at tick 8 or 90,000. Compose with the reviewed playable shell and retest both routes.

- `gt2/gateway_partial.log` · SHA-256 `d59cd558f2b93218ca41fafd433763b95fc767db5d080b51e4754b660cfe7dcf`
- `gt2/gateway_binding.log` · SHA-256 `ec5b253677c47fc085d3615c1aca576ef4372cb9b375d6f9da15e895148e77dc`
- `gt2/trial_review.log` · SHA-256 `f5f0d201842bc1b77413fc379e9e22f413a846043c1b3a34327cabac47230d08`
- `gt2/normal/host.log` · SHA-256 `02b23d4fe490661814b0933aa8d7b6a8828c9dcd6177beaddf3752894f63f1b0`
- `gt2c/countdown/early-rendered/receipt.json` · SHA-256 `f067124260d3ac82fdaf00fc6812223bc8430d6cf6a85e7778139f6db823668d`
- `gt2c/normal/receipt.json` · SHA-256 `0b46c7d512d653d0d83c250048719aa0f55c34a3502c2126d8f29f226d42072c`

<a id="es2"></a>

### C08-ES2 one paid Sword Echo

Repeated the original independent two-release case in both the exact source and the combined tree. The first release keeps six mana after an original two-mana payment and one copy payment. Duplicate reserve and release both return empty. Exact GUT covers alternate delivery parts, two body contacts, refused cost and a later eligible parent. Three fresh native pairs exercised owner death, compression and new cover. The living enemy lost ten HP from the committed copy at tick 25 after the caster died at tick 2. [Owning record](C08-echo-strike.md)

Cold import, **494/494 GUT**, Player exclusions and normal boot passed.

Rehearsal `9b0384ac066d0737bdd6c1aad134b39607b7324e` from `eac1a408ddcb8e654de7c0a47ffdd76a5ca78d42` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 551/551 GUT and Player audit passed. The original replay was refused on this exact tree. The rendered and headless dead, duo and Tempo-only receipts matched. The copied hit left the direct Sword timing at tick 59 in both loadouts.

- `es2/echo_replay.xml` · SHA-256 `bd475fb3da6e1335e5f6e05244aa145ba3f24c9f17550556f79ee0e6794d12a5`
- `es2/review-native.json` · SHA-256 `5f5a4b045f62a62f2ddbb1a888d7cab0df5de84bf0ab5f7d5ed49a7c849838ca`
- `es2c/echo_replay.log` · SHA-256 `fa1cafc3e18583711fb1544c381068aa0faebf04f735ca5d2303a812cb238e17`
- `es2c/review-native.json` · SHA-256 `1f0e3c595d7233ff00588237636bdc248c021e43faecebc7152276edfdca1f4b`

<a id="blade"></a>

### C08 Battle Tempo and Spinning Blade rotation

The exact implementation carries fractional phase at 10,000 subunits, with Razor Momentum applied independently. Native Tempo, Twin and covered controls matched in both modes. In the learned orbit the first two samples advanced from 6.0 to 12.3 degrees with the 5% Tempo beat. All observed repeated target contacts remained at least 24 steps apart, both blades stayed opposite and the phase was 185.1 degrees after Tempo expired. GUT verifies two revolutions debit two named units. Ordinary mixed-build acquisition and independent peers retain their scope. [Owning record](C08-blade-tempo.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

- `blade/review-native.json` · SHA-256 `359a733dbfa4b992947d2a40e05020b51b125c2c1652cb341a07f2df7f8a22df`
- `critical-runtime-oracles.json` · SHA-256 `939ceea758d606ffd9b6ea662a2041409a65a6057dbedaf234783472047cf4d6`

<a id="rescue"></a>

### WP18 two rescuers across three native seats

Fresh host-plus-two-guest runs completed all four join-order and render combinations on private loopback. Both guests observed the same body down and restored exactly where it fell. Verified shared progress at 301, 302, 321, 322, 326, 327 and 381 by adding four or six units per applicable step, retaining progress when the guest left. The meter reached 474 at tick 381 and the next six-unit step reached the 480-unit threshold. The body revived at tick 382 on life two with six HP. Both roles left orderly. Authored rescue, dense host and NF-04 remain open. [Owning record](WP18-two-native-rescuers.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

- `rescue/review-native.json` · SHA-256 `b8a4cb0d9d6639e383cce459b3f11a2ebcb499e967400e7b1cc570a568491344`
- `rescue/reverse-rendered/receipt.json` · SHA-256 `994e6b75038818fd795b6b6d728153997502c68f2fa02df7893129df51aa426d`
- `rescue/forward-rendered/body/rescue-382.png` · SHA-256 `0bb61d414ef8f00a0dbdb18c1727e8a4902ac643e6743a845bf1c8143b7562cd`
- `critical-runtime-oracles.json` · SHA-256 `939ceea758d606ffd9b6ea662a2041409a65a6057dbedaf234783472047cf4d6`

<a id="peak"></a>

### C08 rank-five Peak Performance

The exact offense category is separate from prepared damage, manual cadence and existing rune inheritance. Fresh rank-five Sword/Familiar and Lance pairs matched, with fourth-rank control intact. An independent calculation converted 8 and 12 damage to 9.6 and 14.4 during Peak and confirmed ordinary base damage returned after decay. Flight stayed at 12 and 15 units per step. GUT preserves the commitment values across Bow flight, Mine arming and paid Blade revolutions, and checks a manual pulse. [Owning record](C08-peak-performance.md)

Cold import, **547/547 GUT**, Player exclusions and normal boot passed.

Rehearsal `317ab541f5ff11667ea56d8ec6d0cacbde4f9fdc` from `441f91656403271049062c7e27429299f0d6d12a` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 548/548 GUT and Player audit passed. Native Peak, Lance and physical Tempo orbit pairs passed on the same tree. Further delivery forms, ordinary access and separate peers retain their gates.

- `peak/review-native.json` · SHA-256 `3c615e225d70683e543ca00472abbff3101c8d5368997d73ae3bbbb65c6ef4d2`
- `peakc/review-native.json` · SHA-256 `113cf227081225880ebad69ff64c13b49e0d9cf25c746ce7d2bc338ef690d7be`
- `critical-runtime-oracles.json` · SHA-256 `939ceea758d606ffd9b6ea662a2041409a65a6057dbedaf234783472047cf4d6`

<a id="wave"></a>

### C24 wave impulse order on the live frontier

The source drains the earliest comparable due time and gives an already queued impulse priority at a certified tie. An independent case submitted a three-quarter-step impulse before a quarter-step impulse with a combat hit between them. The published combat receipt saw the first impulse only. The input phase saw twice that motion potential, with the crate still at its original pose and neither impulse pending. Fresh pillar, screened pillar, Force-only, tip-impact and rescue-route pairs agreed across modes. Full multi-body motion ordering, creature HP/control and pickup settlement remain separate. [Owning record](C24-wave-impulse-order.md)

Cold import, **545/545 GUT**, Player exclusions and normal boot passed.

- `wave/wave_pair.xml` · SHA-256 `0ea4a580029fb8e444ce6b87d04fdb1e85c11e8fa62e1f465d9a13407774e1b5`
- `wave/wave_pair.log` · SHA-256 `2b53dbbec4f391a5a54271e794ab31ed39d16fba192f066be55779a4eec18a57`
- `wave/review-native.json` · SHA-256 `0600119f1ff699f011b97a4de3c3bbc57bd9a46fabbc4dc5bfcb8caf8af717c3`

<a id="gate"></a>

### WP25 playable normal solo gateway

Two fresh ordinary profile runs reached the gate via generated modules. The fixture stages the clock at the last pre-Collapse tick. Actual movement and pointer input refused early and far interaction. Both arrivals advanced to epoch two, preserved the six-hundred-step inclusive deadline and reported [1, 0, 0] at its three relevant samples. Cold readback matched settled currency and reported a clear activity marker. Source and GUT checks cover the held write, retirement of a pending old projectile and the new arena movement envelope. [Owning record](WP25-live-normal-gateway.md)

Cold import, **546/546 GUT**, Player exclusions and normal boot passed.

Compose with the approved trial binding and replayable opening only after their applicable findings and regressions. Full elapsed entry, authored arena and Creator outcomes, cooperative playable entry and the original-host recovery path retain their gates.

- `gate/review-native.json` · SHA-256 `c4873a3c1d2bff2ae0e2a302cb5f2f60a82e797cd8cac55ef1909885a473c668`
- `gate/rendered/runtime.log` · SHA-256 `f2beb9c3818573f8bbbb667f3bd53daeaa2b2c45502ecc6075c5bb035b13c432`
- `critical-runtime-oracles.json` · SHA-256 `939ceea758d606ffd9b6ea662a2041409a65a6057dbedaf234783472047cf4d6`

<a id="retain"></a>

### C10 Tempo retention from Lingering Essence

Three fresh native pairs ended the full bonus at 150, 172 and 195 after the last hit at 60, giving the expected 90, 112 and 135-step windows. Independent arithmetic and closed observations agreed at the one-step and 30-step progressive-decay boundaries. The base, rank-one and rank-two arms kept the same movement and launch samples. The exact test covers a rank change between hits, a duplicate and a new life. [Owning record](C10-tempo-retention.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

Rehearsal `57cc527991b66842f8cc6d4d0cfcdaf9550e41be` from `317ab541f5ff11667ea56d8ec6d0cacbde4f9fdc` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 550/550 GUT and Player audit passed. The rank-two retention and Peak native pairs passed together on the physical orbit branch. Preserve the commitment and expiry sequence when integrating the approved sources.

- `retain/review-native.json` · SHA-256 `cc6e9cbb305e309e1519b0a17e4192d11ed287bdf7537062e0703c21594bfa02`
- `retainc/review-native.json` · SHA-256 `04d6937e31df71b6b48890acd9eee53d8b433778039fe4516e25da2a760929c4`
- `critical-runtime-oracles.json` · SHA-256 `939ceea758d606ffd9b6ea662a2041409a65a6057dbedaf234783472047cf4d6`

<a id="opening"></a>

### WP21 replayable solo opening

Two fresh Windows solo opens, one rendered, rebuilt the same seed, tick-zero image and authority state from a separate cold process. Both duplicate signatures were refused on the ordinary cold rebuild. An independent local two-authority control assembled the same canonical opening twice. Authority A's first write rolled back, leaving its prepared operation in memory. Authority B then recorded the same opening at generation one. Authority A's retry treated B's receipt as its own success. Both authorities accepted the opening and closed tick one while the store remained at generation one. This also reproduced on the combined progression source. [Owning record](WP21-solo-opening-frontier.md)

Cold import, **545/545 GUT**, Player exclusions and normal boot passed.

WP21-SO1 requires one authority to own a committed opening through ambiguous and refused-write retries. Keep the legitimate retry that resolves the first authority's own lost acknowledgement. Verify competing staging, a winner and loser, cold readback and the corresponding input and settlement fence before enabling signed discovery issuance.

Rehearsal `273cbf3fe864e0c161f1e39d64b9d059dd0689ed` from `43e7a431546bdca4182a3d0477961bda6b88bec0` · **CHANGES REQUIRED**. Cold import, 552/552 GUT and Player audit passed. The independent test reproduced both authority publications on the rehearsal. The other discovery producers retain their own exact scopes.

- `opening/review-native.json` · SHA-256 `378b4783d47b3e4997f55011f12ebffd91ba855507db26ca8af8fd1814740697`
- `opening/opening_owners.log` · SHA-256 `7b9c3b7fafb40abdd0cd802ba33c1db475720b940e475632cdddd87fdcffcaf5`
- `opening/opening_owners.xml` · SHA-256 `8cd9c7888576ae064fe62a797771aa87902b0da236d9df5ce9ae71d88862fc00`
- `openingc/opening_owners.log` · SHA-256 `2484ce088846558a0f7de8f38f4d8b4ce97c6828ce84c51422477e4b69f59e97`

## Remaining review and package gates

18 assigned exact checkpoints still await disposition in the current plan. Approved results below the package level preserve their stated scopes.
