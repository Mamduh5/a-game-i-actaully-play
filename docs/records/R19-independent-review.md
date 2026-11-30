# R19 independent checkpoint review

Temporary independent Codex reviewer, 2026-11-30. The owner's temporary non-writing reviewer assignment applies. The local review queue was discovered on `dev` at `1290cfd1fda7267fce38cce45f539ae392c4db7b`. [Temporary assignment](../IMPLEMENTATION_PLAN.md#temporary-independent-reviewer)

Completed **27 of 27 exact checkpoint dispositions**. **2 approved**, **23 approved with non-blocking limitations**, **2 require changes**, **0 have incomplete verification**. Rehearsal dispositions are recorded separately in the relevant checkpoint. Each parent package retains its acceptance and qualification gates.

Fresh source archives used pinned Windows Godot 4.7.stable.official.5b4e0cb0f, isolated profile and cache data, the repository's SQLite bootstrap, the exact GUT test inventory, Player pack exclusions and normal Player boot. Release-path checks exported Windows Dev with only the named fixture entry changed in each scratch copy. Native peer runs used distinct authenticated loopback processes. Ordinary profile outcomes were checked in new processes.

Reviewer evidence is under `.qa-evidence/r19-codex-review/`. The `evidence.sha256` manifest lists 1438 files and hashes to `a28d0cb1dae0f3d5136feffcdb5180b985df167de462ad02272be2bb897fa85e`. The review verified all 3,115 entries in 38 published writer manifests. The comparison results and source hashes live in `writer-manifests.json` and each candidate's `cold.json`.

## Exact dispositions

| Checkpoint | Base → head | Disposition |
|---|---|---|
| [WP25-GT2 atomic gateway binding](#gt2) | `0912981c74ec8bbf22bd10c4a573ed5d49836efb` → `46442908233713b4b72af3fa381114cc8afd4349` | **APPROVED** |
| [C05-LF2 Living Formation durability restore](#lf2) | `aa067c84dcaaf720b00734a485caed40858ab66c` → `75cbb5822fe2393edb51a24429af4adc7ffdb79c` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C08-ES2 one paid Sword Echo](#es2) | `aa302934d27ed2fec00883468704898e43ae42e6` → `0674748253741aedf6fd2dded707716157c9b700` | **APPROVED** |
| [C08 Battle Tempo and Spinning Blade rotation](#blade) | `972304dbe8b8533687b4d68bf28478389592d0a7` → `30382d3bacde36aa46726d2c23623eb6f8adf318` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP18 two rescuers across three native seats](#rescue) | `c2847b324c7a3d25da044ff4dc3fa1f45a6be6fa` → `cd4bcb323dc581ee78a1ec6dfb535393e6313d96` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C08 rank-five Peak Performance](#peak) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `c688d9e887ed9f5643db812cc761b91478581d00` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C24 wave impulse order on the live frontier](#wave) | `2ec79657b609c4fcd2ee4a435d254e000002d1b2` → `57292203525b641a88bf51fa36365762193b95fb` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP25 playable normal solo gateway](#gate) | `fa6f7147a4df3ccc15d60542763c1f7b83219d98` → `b527552eb8c74051d4aa9021420b5557fb49dd40` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 ordinary Familiar and Relentless Rhythm](#rhythm) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `c1293abf6877a83c2a7312840510febbef7d0e05` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 paid Blade revolutions for Relentless Rhythm](#orbit) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `c3d9a11431dac91608e35cfa27791b8c83594b16` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Tempo retention from Lingering Essence](#retain) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `bbdce9015a6a559ffb0c6bff2380bfd46145e02e` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Bloodfire duration and native peer witness](#fire) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `89f552c9c80e323a5b664e7ed0e00cdabc881f21` | **CHANGES REQUIRED** |
| [C04 Manifest Guardian](#guardian) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `27c237d743f313d6820c96477b769a767c90bd1b` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 Sketch Familiar Companion Mastery](#companion) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `caeac282bc32e3ca88e199f2a4123159ff24d513` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C05 Transmutation field and Catalyst Marks](#trans) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `8784c7017d28a5929c1b33d16c6a5a862774e186` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Spatial Reach for Sword and Staff](#reach) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `e1eb70174c6811d65c90101e35202a5e9ccd6045` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Ricochet Shard on fixed surfaces](#ricochet) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `5123e57b9d7e31e870ba665652b545a4f898e1ec` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 Geometry of Impact from starter Force](#impact) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `2dda12d88463873b624221c3158ca38803b1555e` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Momentum Charge from settled ground travel](#momentum) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `708a5297a2154f71ed47ef5fbda923e44cae5d64` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C10 Converging Strikes from independent sources](#converge) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `a3e3abadb6b263bdd90ce5ec08be21e828cd4a81` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 replayable solo opening](#opening) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `4cc214e997eeb5a08528be29e12d7107395d5f6d` | **CHANGES REQUIRED** |
| [C09 Collision Burst across native seats](#collision) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `bc26086fcdc15210952307fd7b84ccc59e0be30b` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 Enduring Influence from continuous owned Bleed](#enduring) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `d4745c69fa24702352c7908be2b0aa8e84544ac0` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 Unbroken Motion from held-strike evasions](#motion) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `6343ced964a65899b988ba9445a8519c5b22460f` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C08 Convergent Aim for original Twin Quill](#aim) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `503f2eb432eff232bc9f2625efba9f67f73a5e8d` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [WP21 Beyond the Boundary across native seats](#boundary) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `8160244a5a609ec839e23371ec853a47fe3f4ad6` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [C09 rank-five Bloom Convergence](#bloom) | `43e7a431546bdca4182a3d0477961bda6b88bec0` → `e61904ba2f94b0b952b6912f9a479693ee56cb42` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |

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

<a id="lf2"></a>

### C05-LF2 Living Formation durability restore

The original sparse formation probe retained the missing member and 33 durability on its survivor through the real expiry. The independent exact quantity comparison accepted 39.999 and 40, and rejected 40.001 on both the exact correction and the rehearsal. Two fresh native formation and recast pairs matched. This accepts the durability correction on its isolated head. [Owning record](C05-living-formation.md)

Cold import, **488/488 GUT**, Player exclusions and normal boot passed.

C05-LF3 blocks integration of the current rehearsal. Starting the exact rehearsal directly in the Fallen Pillar fixture emits Godot script compilation errors while loading world_objects.tres, in both headless and rendered Windows Dev. It still prints passed=true. The exact pre-formation source completed the same route run without those errors. The same errors are present in the writer's hashed headless Pillar logs. Require a warning-free compilation and successful Pillar route and impact, formation and ordinary Player start on the composed tree.

Rehearsal `de958873948531321f6545506295fbaa453edd9b` from `5558d8643a1f2e094b89128e14b0fd04b5108a69` · **CHANGES REQUIRED**. Cold import, 546/546 GUT and Player audit passed. The formation arms and exact stock check passed. The Pillar entry returned a passing fixture receipt with real load errors, including StarterEncounter's failed preload of world_objects.tres.

- `lf2/formation_fractional.log` · SHA-256 `c1138077cb0f9e5edc90c4541af9f4e1561a0960b1e6e5c2a2cb42cbb0e124c5`
- `lf2/formation_extra.log` · SHA-256 `411c2eeb3cf1bde2df95f0cbbe20d7a43f84267d19a24dfd6d7bc9287f72d205`
- `lf2/review-native.json` · SHA-256 `28919085e53f6db5b1f9d6ef9208b5904aaaaa4807781279266a62d2174e7e0a`
- `lf2ctrl/route-h/runtime.log` · SHA-256 `ba43f300fa8d4e14398ae4d6931829742ce95e0d3adf7cd27f5d3c583bc1981e`
- `lf2c/c24_pillar-route-headless/runtime.log` · SHA-256 `3ebb0f5f0dae6565f5508bbef54c8dfd5d69dfd131de647094dc223de9ccdab3`
- `lf2c/pillar-rendered-recheck/runtime.log` · SHA-256 `3fad4f1f2d5f85e52667d071ab07bb620997923ab9dd392d1b89afc6f19313f1`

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

<a id="rhythm"></a>

### WP21 ordinary Familiar and Relentless Rhythm

Four fresh headless and rendered starts exercised selecting and skipping the earned P02 offer. The learned fact contained four paid sources with distinct slot and activation keys inside the 90-step window, each with a closed damage contact. Substituting a repeated Familiar contact failed the independent interpretation. Both unlearned routes produced zero facts. All four new processes confirmed settled ordinary currency, clear activity and W06 still locked. Production signed issue and purchase remain open. [Owning record](WP21-ordinary-rhythm.md)

Cold import, **543/543 GUT**, Player exclusions and normal boot passed.

- `rhythm/review-native.json` · SHA-256 `ab61495230b816a37bd246d1920dbe479bc135b311b4f8e4da9af65f227a727b`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="orbit"></a>

### WP21 paid Blade revolutions for Relentless Rhythm

The source extends the approved W06 source set by original P01 slot 9. Native Twin Blade, Sword-only and full-cover pairs agreed across display modes. The qualifying row contains two actual paid Blade activations, at 1 and 61, plus the two Sword actuations. Intermediate Blade contacts at 27 and 57 did not add proof entries. Both opposing lanes earned zero facts. Ordinary Blade access, separate peer evidence, signed W06 issue and purchase remain due. [Owning record](WP21-rhythm-orbit.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

- `orbit/review-native.json` · SHA-256 `2614bada3b8cad7e835d9a92a2ee86627b0a7cef3d66f32a7bb6397b4d3ed798`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="retain"></a>

### C10 Tempo retention from Lingering Essence

Three fresh native pairs ended the full bonus at 150, 172 and 195 after the last hit at 60, giving the expected 90, 112 and 135-step windows. Independent arithmetic and closed observations agreed at the one-step and 30-step progressive-decay boundaries. The base, rank-one and rank-two arms kept the same movement and launch samples. The exact test covers a rank change between hits, a duplicate and a new life. [Owning record](C10-tempo-retention.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

Rehearsal `57cc527991b66842f8cc6d4d0cfcdaf9550e41be` from `317ab541f5ff11667ea56d8ec6d0cacbde4f9fdc` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 550/550 GUT and Player audit passed. The rank-two retention and Peak native pairs passed together on the physical orbit branch. Preserve the commitment and expiry sequence when integrating the approved sources.

- `retain/review-native.json` · SHA-256 `cc6e9cbb305e309e1519b0a17e4192d11ed287bdf7537062e0703c21594bfa02`
- `retainc/review-native.json` · SHA-256 `04d6937e31df71b6b48890acd9eee53d8b433778039fe4516e25da2a760929c4`
- `critical-runtime-oracles.json` · SHA-256 `939ceea758d606ffd9b6ea662a2041409a65a6057dbedaf234783472047cf4d6`

<a id="fire"></a>

### C10 Bloodfire duration and native peer witness

Fresh baseline, rank-two and Flame-only pairs matched in both modes. The rank-two field held to 196 and added the expected tick-181 posting. Its observed target settled at 80 HP. A no-delay rendered Flame-only run passed through tick 197. A 1.5-second pause before guest launch put launch 2.937 seconds after the host launch, inside the seven-second admission budget. Both peers reached tick 197 and the host logged one orderly departure, but the host reported failure. A 2.15-second pause admitted the guest and then stopped both gameplay traces at 156. The fixture inherits a single startup deadline across admission, observation and drain. The combined H08 rehearsal also reproduced the rendered teardown failure at tick 197. [Owning record](C10-bloodfire-duration.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

C10-BF1 requires separate bounded post-admission observation and teardown windows for this Dev witness, keeping the original invitation/session boundary. Repeat both roles, all duration and Flame-only controls and delays on the exact correction and on the combined field release. The isolated field-duration mechanics and the previously approved RP04 baseline have passing scoped evidence.

- `fire/review-native.json` · SHA-256 `68160388e95e3fe0b2f36798b5db20d3e5b50623c63b27dcbb37169411cde612`
- `fire/review-delay.json` · SHA-256 `58095cfff0bcc08fa1b01a34f822f5f3cf2f3c5ae7c84f91a5baadf914ad794c`
- `fire/host-flame-two-reviewdelay-1.5/receipt.json` · SHA-256 `76317a4d9a33ff3341a3dc43cc64a2a341cb7fd681b7f845fc8d4458a2cac04c`
- `transc/review-delay.json` · SHA-256 `0c3b1923575e6eea57202cf6eca93a555e617d89ee8ed61145f41fb0f7e6570c`

<a id="guardian"></a>

### C04 Manifest Guardian

The exact path creates a distinct companion and evaluates its forward shape on the existing obstruction and certified contact order. Three fresh native front, flank and area pairs passed. Front left player and Guardian at 100 and 54 HP. Flank and ordinary area left them at 84 and 70. Guardian strikes and the independently paid Familiar hit were separate. Focused tests cover blocked placement, a paid retry, expiry, a retired body, and Lingering Essence captured at the cast. Independent peers, authored enemies and normal H06 acquisition retain their gates. [Owning record](C04-manifest-guardian.md)

Cold import, **547/547 GUT**, Player exclusions and normal boot passed.

- `guardian/review-native.json` · SHA-256 `138b29f305c08d387b6ecfa6d90f0ec7689743c277e71852536431985482afaf`
- `guardian/gut.xml` · SHA-256 `04952f4a2f9b42baeeb768bd4ff5de5defdcb911f722ca5abaa870a311093951`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="companion"></a>

### WP21 Sketch Familiar Companion Mastery

Fresh learned and unlearned native pairs matched between render modes. The qualifying row matches three distinct actors, activation IDs 1, 61 and 121, and certified contact ticks 7, 71 and 133. Publication followed at closed steps 8, 71 and 134. The next distinct kill left one fact. Without a learned Familiar no fact appeared. The exact tests exercise repeated targets, multiple darts and foreign or copied slots. Ordinary offer access, evolved forms and durable H06 settlement remain separate. [Owning record](WP21-companion-mastery.md)

Cold import, **545/545 GUT**, Player exclusions and normal boot passed.

Rehearsal `f64567b8052a1e85fb351cd214480e53246e7356` from `27c237d743f313d6820c96477b769a767c90bd1b` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 549/549 GUT and Player audit passed. Fresh learned and Guardian front receipts reproduced on both forms of the rehearsal entry. The paid Familiar remains distinct from the Guardian strike.

- `companion/review-native.json` · SHA-256 `ad059bac15aa6107f6f0a57a787db28036b2094e75b767cdfd01a3ec48719e03`
- `companionc/review-native.json` · SHA-256 `f7a5d39e2317b7d94244886a7802b682abd14d9bbb1f1afb5f90a2e751e96037`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="trans"></a>

### C05 Transmutation field and Catalyst Marks

The code samples donors before applying copies and tags recipients against same-field propagation. Fresh spread, paired and lone controls matched across both modes. The screened spread trace kept donor pulses at 61 and 121 and added only the one receiver pulse at 92. The isolated paired target took pulses at 32, 62 and 92. Flame alone yielded zero Transmutation damage. The field and eligible marks retired at the frozen expiry. The source and probes cover different-owner status, cover, and prior defensive resistance. Further recipe combinations, independent H08 peers, discovery and durable acquisition remain open. [Owning record](C05-transmutation.md)

Cold import, **546/546 GUT**, Player exclusions and normal boot passed.

Rehearsal `e140453bba9ccde6eac2658e1ad188f391d5899e` from `8784c7017d28a5929c1b33d16c6a5a862774e186` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 547/547 GUT and Player audit passed. Fresh native spread and isolated paired receipts matched under the shared combat kernel. Treat Bloodfire runtime and teardown evidence according to its separate exact witness disposition.

- `trans/review-native.json` · SHA-256 `990f145a3c5f29660fea1c53457ebeb35900eec656514a45d5bfcf46a6f563b0`
- `transc/review-native.json` · SHA-256 `f214157f281cf5a14720bab115d58987726461f91774ff7f5709790d0bbb2943`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="reach"></a>

### C10 Spatial Reach for Sword and Staff

Four exact native pairs exercised base Sword, added reach, a screened outer target and the in-flight Staff rank change. The independent geometry check validated a 90-unit reach, 55-degree half-angle and the exact extra target removed by the screen. Rank change left the placed Staff at radius 65 with an ordinary tick-25 hit. Locked roster use and rank-one geometry are covered by the exact test suite. Other properties, later ranks, signed acquisition and independent peers remain due. [Owning record](C10-spatial-reach.md)

Cold import, **545/545 GUT**, Player exclusions and normal boot passed.

- `reach/review-native.json` · SHA-256 `1a72b3617fd0d0cadd8b0645771852ef013064292cb9de23ca3f4aa9d67d766a`
- `ricochetc/review-native.json` · SHA-256 `33904a63190d1decf07a7ae63dcb4375722ac7ceb58de81f19c31f1681707418`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="ricochet"></a>

### C10 Ricochet Shard on fixed surfaces

Four fresh native pairs matched. For the 2:1 incoming direction, an independent reflection calculation reverses only the horizontal component and predicts the 12-unit outbound step. The observed radius-two projectile stopped at (154,174) on step 9 and hit the distinct return target afterward. Open and mutable-wall controls had only outbound contacts and the unlearned arm launched none. The exact tests cover same-life intervals, tied faces, overlap, contact caps and paid flight after death. Dynamic surfaces, higher ranks and independently authenticated play remain separate. [Owning record](C10-ricochet-shard.md)

Cold import, **549/549 GUT**, Player exclusions and normal boot passed.

Rehearsal `19a8e217b509df82b737e16ac5757b3add03d1c0` from `e1eb70174c6811d65c90101e35202a5e9ccd6045` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 551/551 GUT and Player audit passed. Reproduced the wall and pending Staff pair with both catalog entries. Re-run affected producers when integrating the final shared roster.

- `ricochet/review-native.json` · SHA-256 `3a742658aca032691a82f622e66771678f96902080df24e8ec9f68d7ebbd06af`
- `ricochetc/review-native.json` · SHA-256 `33904a63190d1decf07a7ae63dcb4375722ac7ceb58de81f19c31f1681707418`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="impact"></a>

### WP21 Geometry of Impact from starter Force

All five fresh arms passed in both modes. Independently compared the signed approach and distinct targets instead of using only the final position. The Force arm reached x132 from x119 on both original activations at 1 and 61, with 13 units of inward travel. A resting arm printed identical final contact positions and earned zero facts. Unruned, open and braced arms also produced zero facts. The exact GUT tests also cover Bow, Staff and contact receipts that should carry no credit. Other discovery routes, signed status and purchase remain due. [Owning record](WP21-geometry-of-impact.md)

Cold import, **546/546 GUT**, Player exclusions and normal boot passed.

- `impact/review-native.json` · SHA-256 `e6d87f5e269102cdf902c62c7d6542b714ec894567b3adece386af7fc042fd76`
- `impact/gut.xml` · SHA-256 `dca1c97b21458b89c41d75fe5b70214422a9da70220aea8411f84b1274f814df`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="momentum"></a>

### C10 Momentum Charge from settled ground travel

Four fresh native pairs covered both ranks, hostile movement and partial idle decay. Ranked arms filled at 37 and 29 and each consumed a stored charge once at the paid Sword swing at 45. The force-only control moved to y207 with zero meter and no wave. Partial charge stayed constant in the grace period, then fell to zero. Source and exact tests further cover unpaid refusal, a paid miss, same-life contact de-duplication and solid cover winning a tie. Vault travel, later milestones, ordinary acquisition and independent peers remain due. [Owning record](C10-momentum-charge.md)

Cold import, **546/546 GUT**, Player exclusions and normal boot passed.

- `momentum/review-native.json` · SHA-256 `e03c0a7d1d5abf9486e4332bb55cc4d62beef00374c6838ccef4e1c4828b6239`
- `basesc/review-native.json` · SHA-256 `9ce7562952cdda5dfeee9c1e7dcfd4d26b119c1334f38011588fb69982e637d2`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="converge"></a>

### C10 Converging Strikes from independent sources

Fresh rank-two, Sword-only, unlearned and covered pairs matched. The two-source arm posted both bursts at 5 and 127. The intermediate Familiar damage at 67 remained inside the previous cooldown. Independent damage reconciliation gives 400 − 60 Sword − 24 Familiar − 32 supplemental = 284 HP. Each opposing case had zero supplemental damage. Source and exact GUT inspect closed-group rank snapshots, different owner, wrong slot, repeated source, target life and cooldown. Other power families, upgrades and independent peers remain due. [Owning record](C10-converging-strikes.md)

Cold import, **546/546 GUT**, Player exclusions and normal boot passed.

Rehearsal `29152fe9534189e895e2f4c6df34ed04a0bc0e79` from `43e7a431546bdca4182a3d0477961bda6b88bec0` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 557/557 GUT and Player audit passed. The selected rank-two and forced movement pairs matched the isolated checks with all four entries in the compiled roster.

- `converge/review-native.json` · SHA-256 `92955219546d4a770c67f19af55191f82670c9bf272e9c7ab4cbacfbe6c0d50b`
- `basesc/review-native.json` · SHA-256 `9ce7562952cdda5dfeee9c1e7dcfd4d26b119c1334f38011588fb69982e637d2`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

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

<a id="collision"></a>

### C09 Collision Burst across native seats

All twelve fresh native cases, including both render modes, passed. The qualifying hit put the target at x131 and 32 HP. The 28-damage reaction cue appeared at (139,128) with radius 44 and expired at tick 71. The opposite recipient had neither the target nor its cue. The unlearned control had the same displacement, 60 HP and no burst. The exact driver refused an independently altered caster, missing acknowledgement and leaked target sample. The inspected renders show the shared ring and the screened lane. Ordinary acquisition and broader peer play retain their gates. [Owning record](C09-collision-peers.md)

Cold import, **543/543 GUT**, Player exclusions and normal boot passed.

- `collision/matrix/matrix.json` · SHA-256 `cb0e04a2c6c53c11845e1bb9388a1d541ddeede0a2bb90023c957a0708a3a088`
- `collision/offline/leaked_opposing_scope/receipt.json` · SHA-256 `15b411ce7b6ac2033e714f0549873e2c3aad5aa6ed26bc531fe2cc6b5ffeb738`
- `collision/matrix/rendered-guest-shared/collision-61.png` · SHA-256 `7719cc5ac74b785a709858775120d1e38ad874b257a3e13cd97cc39fa207c6e1`

<a id="enduring"></a>

### WP21 Enduring Influence from continuous owned Bleed

Four fresh matched pairs produced the single steady fact at 211 from the owned status started at 1. The original gap arm posted its last earlier pulse at 181 and hit again at 217, yielding zero fact instead of bridging expiry. The 149-maximum-HP and unruned controls also yielded none. The exact checks challenge fractional age, foreign owner and last-stack consumption. Dense authored target availability, signed P16 settlement and independent peers remain open. [Owning record](WP21-enduring-influence.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

- `enduring/review-native.json` · SHA-256 `19638187348c333136af59f2dd42d517c5ba5189469f90c22962f10adc12d229`
- `enduring/gut.xml` · SHA-256 `b05a59d8bb4d7cb0feee78292d455d9cf00c878068d08a4944df5dd494182563`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="motion"></a>

### WP21 Unbroken Motion from held-strike evasions

Five fresh native pairs exercised qualifying Acrobat, stationary, covered, Vault and no-damage cases. Acrobat closed two distinct paid Sword hits and two 30-step windups with evasions, recording 94,172 ground quanta at 91. The four opposing native runs earned zero facts. The verified writer record covers both other starter heroes and the safe-travel case. The source and exact tests cover overlapping intervals, forced shifts, target life and close-call isolation. Authored routes, ordinary signed issue and separate authenticated play remain open. [Owning record](WP21-unbroken-motion.md)

Cold import, **546/546 GUT**, Player exclusions and normal boot passed.

- `motion/review-native.json` · SHA-256 `2b8af47e70efe58db0246b7fe3a626a3edc275318c4df510e5dce0fcfceee629`
- `motion/gut.xml` · SHA-256 `ecd96ee6bc34f3f0b11f948033850044ca0c0bbdd7ae9bcce377509ca56d697f`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="aim"></a>

### C08 Convergent Aim for original Twin Quill

Four fresh native pairs covered split, screened, reversing-target and rank-four cases. The independent vector check confirmed unit-length paths to opposite bearings. The screen left the one eligible target and both darts used its heading. Reversal left the committed directions fixed and the far target evaded. Exact tests cover tied selection, target path screening and one paid volley. Guided Flight, copied or evolved volleys, ordinary acquisition and authenticated native seats remain due. [Owning record](C08-convergent-aim.md)

Cold import, **544/544 GUT**, Player exclusions and normal boot passed.

Rehearsal `23c226ae9d9805ef3a88983f4688b068971ec4ce` from `43e7a431546bdca4182a3d0477961bda6b88bec0` · **APPROVED WITH NON-BLOCKING LIMITATIONS**. Cold import, 546/546 GUT and Player audit passed. The split aim and convergent-kill Bloom pairs passed on the exact combined revision. Further mixed-build acquisition remains open.

- `aim/review-native.json` · SHA-256 `373beb8a047eb2a025d407b8c2cc147c85f0d8c6aca5ca9d20c7d75443345ad6`
- `aimbloomc/review-native.json` · SHA-256 `5d406047dcdc553e91c6891d7f96d2b2bab80d76988d98e8ffdc7a01ee114c69`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

<a id="boundary"></a>

### WP21 Beyond the Boundary across native seats

Twelve fresh Windows Dev runs completed both authenticated roles and render modes. Open Sword earned a fact for its caster and hit three targets. Screened Sword left the rear at 100 HP and awarded zero. Screened Staff dealt its two 24-HP debits to the rear and earned a fact from its actual first sigil impact while preserving recipient privacy. Guest-caster command acknowledgement and each render agreed. The exact verifier refused an altered owner, a missing acknowledgement and a leaked rear target. Production signed publication, purchase and ordinary acquisition remain due. [Owning record](WP21-boundary-peers.md)

Cold import, **543/543 GUT**, Player exclusions and normal boot passed.

- `boundary/matrix/matrix.json` · SHA-256 `67826929898bff84b39bb9b813497932f3f434cce7f829acc5522be7309d421a`
- `boundary/offline/hidden_staff_target_leaks/receipt.json` · SHA-256 `bd5c9863cabfb37a33841c63f6450e1c50f8c8838798b38202b91e5abf5d80d3`
- `boundary/matrix/rendered-guest-staff-screen/boundary-26.png` · SHA-256 `cd7d712f03ebbc9a810bcaaf0f5bf19b4742ae3c5b92adebbbc31ba19444a656`

<a id="bloom"></a>

### C09 rank-five Bloom Convergence

Five fresh native pairs covered open overlap, triple overlap, screen, rank control and a credited causal kill. The shared point was inside both certified source disks and had an additional eight HP debit. The triple control kept one added posting. Screen and rank four yielded none. The convergence kill produced one expected 46-unit descendant ring. Repeated the exact near-cap optional packet probe, preserving mandatory data while reporting the convergence cue only where it fits. Authenticated peers, ordinary availability and evolved forms remain separate. [Owning record](C09-bloom-convergence.md)

Cold import, **545/545 GUT**, Player exclusions and normal boot passed.

- `bloom/review-native.json` · SHA-256 `96c25fd8dba0b6b701c2ca172d2bbe3acbdd258ca18c2e68c16b8513a539c6be`
- `bloom/bloom_budget_probe.log` · SHA-256 `f4f557f7bca0ec0bf3b967317a9ca65c852e3ed6b709c490cbcccc2327ad6906`
- `aimbloomc/review-native.json` · SHA-256 `5d406047dcdc553e91c6891d7f96d2b2bab80d76988d98e8ffdc7a01ee114c69`
- `combat-and-discovery-oracles.json` · SHA-256 `d70b22d80afbb6d014639f59afefe73874c59ad83e0cb1d76f81be85162655c8`

## Remaining review and package gates

The R19 plan queue has a disposition for each listed checkpoint. Return WP21-SO1, C05-LF3 and C10-BF1 to their implementation owners. Review the corrected exact heads and their relevant composition cases. The prior C05-LF2 stock cap passed on the isolated candidate. The reviewed H08 Transmutation scope is eligible for separate integration checks.

WP25 can compose trial binding and the normal solo shell with the earlier Observatory work. The newly accepted C24 scope permits work on interleaving actual body movement with other due work. C07/C09 and WP21 controlled peer witnesses may be carried into the applicable integration tests. The reviewed C08 and C10 mechanics may continue within their stated delivery and roster scopes. Preserve normal weapon payment, status timing and the Player entry when combining candidates.

WP18 NF-04 still requires authored-world equivalence and dense native host capacity. The two closed timing experiments establish no speed adoption, and event advancement remains disabled. WP27 and C27 stay gated. Live signed WP21 issuance needs the corrected opening, accepted-input suffix and original signer. WP25 still needs full elapsed and authored gateways, final-arena outcomes and Creator activation. C24 still needs live chronological movement, creature responses and wallet consumers. No parent package met its complete acceptance criteria in this review.

Recommend a cross-model audit of the solo authority receipt fence, gateway persistence and transitions, C24's certified scheduler and resource load order, and the WP18 and C10 native timing boundaries when Gemini/Antigravity resumes.
