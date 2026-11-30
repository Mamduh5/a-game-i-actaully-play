# R17–R18 independent checkpoint review

Temporary Codex reviewer, 2026-11-30. The owner authorized a separate, non-writing Codex reviewer while the regular Gemini/Antigravity reviewer is unavailable. This record covers the R17 and R18 assignments discovered on local `dev` at `14fddb050372b156ec8dd40d607d45806d00d78e`. [Temporary assignment](../IMPLEMENTATION_PLAN.md#temporary-independent-reviewer)

Recorded dispositions for **20 of 20** assigned checkpoints. **3 APPROVED**, **14 APPROVED WITH NON-BLOCKING LIMITATIONS**, **3 CHANGES REQUIRED**, **0 BLOCKED — VERIFICATION INCOMPLETE**. These are exact checkpoint dispositions. Parent package completion and technical gates retain their plan criteria.

The candidate archives used pinned Windows Godot `4.7.stable.official.5b4e0cb0f`, isolated profiles and `GODOT_MCP_RUNTIME=off`. Cold checks used the repository SQLite bootstrap, the declared GUT inventory, Player pack exclusions and the normal Player boot. Native witness runs used Windows Dev exports with the named disposable fixture entries. Peer runs used separate authenticated loopback processes. The return-trace correction changes a Python verifier and was checked through exact-source unit tests and archived native inputs.

The independent evidence root is `.qa-evidence/r17-r18-codex-review/`. Its `evidence.sha256` lists 1474 reviewed files and hashes to `603d8be2ab3ee5ac95d2f3d6c4e3e10c5cd332f4bd85970c157655b938d672cb`. The per-candidate `cold.json` records archive and Player/GUT digests. Reproduction drivers and added probes are in the evidence root. The review checked all 2,446 entries across 23 published writer manifests and matched their cited digests. See `writer-manifests.json` for the paths and counts.

## Exact dispositions

| Checkpoint | Exact base → head | Disposition |
|---|---|---|
| [Tied creature contact order](#ties) | `3315394b099b386de28c0452bf0f24a5aae1e86e` → `f51dad86a2400e4abb91a8ceec976a70c2e3ba58` | **APPROVED** |
| [Living walk-return receipt and PNG verification](#return) | `f51dad86a2400e4abb91a8ceec976a70c2e3ba58` → `76cef4957723a0a5b4977537171fe4fc68e614bc` | **APPROVED** |
| [Gateway trial party binding](#trials) | `c1885d15b1f90696a389bfb0b22090e9f24e3cef` → `0912981c74ec8bbf22bd10c4a573ed5d49836efb` | **CHANGES REQUIRED** |
| [Cinder Transfer peer observation and drain](#cinder) | `e432e46d22f5a112a1ef7305c6ca18244a9e57a6` → `f27faf2cd7668a4cf4218e1268ee9ef04a9b7234` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Guest READY across the poll deadline](#guest) | `548eed76468c0b351ed44010b739be275589533c` → `8cee83795e88ca59f3d0b4f0cf26206c87b5de74` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Living Formation checkpoint restore](#formation) | `2965728439c22119dacc4ca2d1d0009262d3e6b6` → `aa067c84dcaaf720b00734a485caed40858ab66c` | **CHANGES REQUIRED** |
| [Shared byte cap for optional recipient cues](#cues) | `22de94e05005fd3f9765dc2dee4a2875605fde5f` → `32b7b9bef8f10bb1e6e9686cc63129b260717402` | **APPROVED** |
| [Scheduled Sword Echo and one paid copy](#echo) | `feeaf5af9906757ba9820d8a868c8722a8162443` → `aa302934d27ed2fec00883468704898e43ae42e6` | **CHANGES REQUIRED** |
| [Lingering Essence Bleed across native seats](#bleed) | `90fc04aa9ea23abe6b5f2239b53dd536fde70f69` → `e4f29b926b95f241e0449064352fa993b2005c9f` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Catalytic Reaction snapshot budget](#catalyst) | `9cfd8f4ce026c120712cb2129d93e7e625470f13` → `5289febd759478d47895edd662280e5a4bf201de` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Spinning Blade snapshot budget](#orbit) | `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb` → `bc82c14c827491841f93916b2bc414513f5d9000` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Collision Burst snapshot budget](#collision) | `887eac7ddf037b03d598819e55f131dae22c2058` → `4ca92e3b194230107a5c62c3cb364bd08d91583d` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Thermal Shock cooldown and owned pre-state](#thermal) | `37af781bc05884fa8d59701c22b19bf2a84b05e6` → `f959270e9a85cb2cb4200084020b1dc0cb1e68c7` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Ordinary Lance and Piercing Mastery route](#piercing) | `c8fe4c889a49688d65275ec16815b89463f24531` → `168c6b9436f6854151ed31f87d44b6a2a4b77a8b` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Frozen Wounds resistance and Chill expiry](#frozen) | `6245c991b9349b4191e6eb83e5aba0f1ed6b810e` → `0b424b65218b0776e82cdbb740069e528ea6a214` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Flashfire and Conductive Rime over native peers](#lightning) | `781869b11cd1e89e177010633ede8518078160e1` → `ebb28a1cf006556fe3ae64361f522e9982a9b968` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Generated-realm rescue and Silent Garden role fence](#rescue) | `61d6a560661435b85cb220827cfb10be73a643da` → `de6222fea30dcf6d56b33eb0c1c7967a2da0c7c7` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Detached certified movable-object preview](#motion) | `a5baf3da6b4429af3b2126d1d67e58004993ef04` → `0f479e62dc8183b9884e5de96b0a456caa74271a` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Native final-arena preparation deadlines](#countdown) | `74ffc121d2245ca79e7b5ef9b2ebc679682c29d3` → `0ed044d8e8fb8641416c50ba56ec1c2a7a394ef2` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Battle Tempo Unbroken Rhythm and rank-four cadence](#tempo) | `21104daa724a41acbf524542c038b44ed99c4d56` → `a7dafea6e2af28cd37226ffed7d970431a94dcea` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |

<a id="ties"></a>

### Tied creature contact order

The exact base ran 524 passes and one failure in the settled compound-contact test. The correction passed all 525 declared cases and the Player audit and boot. An independent analytic contact at time 0.5 produced `alpha`, then `zeta` with either shape insertion or enumeration order. Alpha kept the stronger tied normal. The base returned `zeta`, then `alpha` on both permutations. Fresh Glacial Impact creature and tangent trials matched across both render modes. C24 maintains its separate certified receipt ordering. [Owning record](DEV-INTEGRATION-R13-R16.md)

Cold import, **525/525 GUT**, Player exclusions and the normal boot passed.

- `ties-base/strong_ties.log` · SHA-256 `c031c0241082ae3cacb01122ba5b4a58a1adbf2d6f21e1f525b5aab5d4d8fcea`
- `ties/strong_ties.log` · SHA-256 `19e1ec039de960b7056a109512adff26051002136a0b414d7ecfbcbdbe16f4ed`
- `ties/guest-creature-rendered/receipt.json` · SHA-256 `10756f43f897869d38003370c0ee4db14127a5ecf5011088c9baf09ae9fd5a18`

<a id="return"></a>

### Living walk-return receipt and PNG verification

All six exact Python cases passed. The verifier accepted 16 saved native return runs from the writer and R9 and rejected the five saved contrary inputs. Independent Hall of Echoes controls kept the original reports and recomputed the host digest after changing guest life, HP or barrier. All three were refused. A zero-byte image and an altered PNG IDAT checksum were refused. The untouched copy passed. ImageMagick 7.1.2-36 performed the decode. This verifier replay covers the four generated routes and carries no fresh offscreen performance claim. [Owning record](WP18-return-trace.md)

- `return/unit.log` · SHA-256 `318d61082aacd5fbfe19b54154e083928baca3a12a424256d0b0b6518b31f610`
- `return/review-replay.json` · SHA-256 `426023ed09e79b3b19ad2b27aa05883ce0c2ca8b6fd4e6d381fa246fd4088d9b`

<a id="trials"></a>

### Gateway trial party binding

The original WP25-GT1 opposing trial was refused. The legitimate authority crossed at epoch 2, and the two fresh normal-gateway receipts matched in both render modes. The new `bind_gateway_party` call precedes route reservation in the two adapters. In the independent control, an Observatory reservation already held by another party instance with the same run and epoch refused that adapter's assembly. Binding survived the failed assembly, so both normal and early registration for the live party failed. The same adverse setup on `c1885d1` refused the foreign assembly and allowed both live registrations. [Owning record](WP25-gateway-trials.md)

Cold import, **489/489 GUT**, Player exclusions and the normal boot passed.

WP25-GT2 requires atomic party binding and approach reservation. Preserve successful same-party registration through both adapters and retain the GT1 foreign-trial check. Retest assembly failure, an ordinary retry and both held-settlement paths.

- `trials/trial_review.log` · SHA-256 `f5f0d201842bc1b77413fc379e9e22f413a846043c1b3a34327cabac47230d08`
- `trials/gateway_binding.log` · SHA-256 `12cba5488d7e834a0ebcacb1cd54f1bdfc2613957dbc140b4d21b11254416112`
- `trials-base/gateway_binding.log` · SHA-256 `ec5b253677c47fc085d3615c1aca576ef4372cb9b375d6f9da15e895148e77dc`
- `trials/gateway-rendered/receipt.json` · SHA-256 `2303816a870cbefa0cdc01b7262b0d87be1b90cece8336d39cf2d58f33c93ca7`

<a id="cinder"></a>

### Cinder Transfer peer observation and drain

Eight fresh headless and rendered runs covered guest clear, tangent and Force-only and host clear. The clear receiver reached 96.5 HP and posted its one Burn at tick 121. Tangency and Force-only kept 100 HP. Rendered guest retries delayed by 0.25 and 2.65 seconds matched the ordinary guest receipt and completed one orderly departure. A low-level control launched after the original admission window and recorded zero admissions and no samples. The separate observation and drain clocks preserve the invitation boundary. This Dev witness uses prepared runes on loopback. [Owning record](C07-cinder-peers.md)

Cold import, **489/489 GUT**, Player exclusions and the normal boot passed.

- `cinder/guest-clear-delay-2.65/receipt.json` · SHA-256 `f168549f64c252c5d66d113ff81dc5652da8cd0d4efe4260314850281b7f2546`
- `cinder/guest-clear-rendered/cinder-121.png` · SHA-256 `41e4a131c5a504ae6307e529adb4be0c09673938ab053d57dda6049e0b915827`
- `cinder/admission-control.json` · SHA-256 `5fa8f7ba6795e825463cbacd08887884d6e8f78d0f2abab6e539d28b1d9bdd71`

<a id="guest"></a>

### Guest READY across the poll deadline

The original poll returned 120 ms after a 60 ms deadline and was refused. A separate same-poll READY plus reliable-data case delivered one frame before the deadline and zero after the deadline. A connection admitted in time stayed ready after its admission clock expired. Five Windows Dev exchange arms passed, including both host assignments, manual and scheduled owned guest modes, and raw control. Durable credential storage, original-host recovery and production co-op entry remain WP23/WP24 work. [Owning record](WP23-guest-socket.md)

Cold import, **490/490 GUT**, Player exclusions and the normal boot passed.

- `guest/guest_review.log` · SHA-256 `1ab40a317058df48deb45313f579a61e7f585070813a91bd609c286eab0973cb`
- `guest/ready_and_data.log` · SHA-256 `f13ba62553a61c2cd1a48b77c8b416319254641963d867287c58f6ab2d61029f`
- `guest/scheduled/receipt.json` · SHA-256 `2281222cbf67532cf834260d9274b20257705f677ac595cbd14d484e7e358cf4`

<a id="formation"></a>

### Living Formation checkpoint restore

The original altered-expiry and vaultability copies were refused. A separate sparse image preserved a destroyed member's absence, a survivor at 33 durability, and retirement at tick 181. A copy with that member's originally authored 40 durability changed to 41 reopened and retained 41. The formation-specific reader currently checks durability presence, radius, category, shape count and owner. The generic solid reader accepts the supplied positive quantity. Four native placement, refusal, rescue-route and recast pairs matched in both render modes. [Owning record](C05-living-formation.md)

Cold import, **488/488 GUT**, Player exclusions and the normal boot passed.

C05-LF2 requires enforcing the authored maximum on every surviving checkpoint member while preserving legitimate partial damage and destroyed members. Retest an exact maximum, a representable fractional excess and existing expiry and vaultability controls.

- `formation/formation_review.log` · SHA-256 `d9fd80fae0f2edd4513def2ec200d583de40b299d853749027ea4799faaa0fd3`
- `formation/formation_extra.log` · SHA-256 `57d37b548d3b4ee11f23007bff0b00ae7401e8bd407d110971feee2643aa92ea`
- `formation/fixture-native-summary.json` · SHA-256 `aede913a870e9d6ec6570a48c68fe0a49f84b53ff7d321dc77840e883193fb76`

<a id="cues"></a>

### Shared byte cap for optional recipient cues

The exact encoder's serialized-byte delta matches the compact JSON representation. An independent mixed-row control covered 218 consecutive budgets from 595 to 812 bytes, preserving both required cues, the warning, lance position, optional prefix and source view. The required-data overflow refused. The three corrected feature archives separately passed the prior near-cap probes. Compose the reviewed classifiers and repeat all three packet tests on the eventual integrated encoder. [Owning record](recipient-optional-cue-budget.md)

Cold import, **527/527 GUT**, Player exclusions and the normal boot passed.

- `cues/cue_prefix.log` · SHA-256 `265ea2abf6a3fd60e6425e18cf235b13e4ca484ede7803eae63be575eb3a156f`
- `cues/cue_prefix.xml` · SHA-256 `505b1d75954f938146952a0650aef859269d996b8476d090b199ec9a4a97e3ec`
- `catalyst/catalyst_packet_review.log` · SHA-256 `e5531a51a26bf62f7c3be7aef3d8e4d18e990e7390695e89c2bb0537a2956579`
- `orbit/orbit_review.log` · SHA-256 `9ca704b98ac3bd41dc14032c8b17ade7b708d3ec7e1312c13200d8d54b503026`
- `collision/collision_packet_review.log` · SHA-256 `e5531a51a26bf62f7c3be7aef3d8e4d18e990e7390695e89c2bb0537a2956579`

<a id="echo"></a>

### Scheduled Sword Echo and one paid copy

The C08-ES1 death retest passed. A fresh native receipt shows the owner die at tick 2 and the scheduled copy reduce its target from 380 to 370 at tick 25. A separate kernel-boundary test released the original paid copy at tick 25 while the parent receipt was still current. Re-submitting that exact parent and action produced the same commitment key, and a second release debited another two mana. Balance reached four with six expected. This reproduced on `aa302934d27ed2fec00883468704898e43ae42e6` and rehearsal `3316615e00614a6908c22e52dc3fcd696203e5ae..58b9096189ca47710d4ffcd03ca8a9cb11c6e57b`. The normal StarterCombat producer reserved once in the native run. The duplicate is in the new kernel reservation boundary. [Owning record](C08-echo-strike.md)

Cold import, **492/492 GUT**, Player exclusions and the normal boot passed.

C08-ES2 requires single consumption of the exact published parent across reserve, release and settlement, including a refused payment. Retest same-life death, replaced life, compression, cover, W06 and P05/H06 isolation on the composed source.

- `echo/echo_replay.log` · SHA-256 `d5f1109312c7e499e9165128c9492ad5d14da1cd7866f5d1c4105ab5741054cb`
- `echo-composition/echo_replay.log` · SHA-256 `d0807df61acb596b57ee1f346730c0f5c1360929c84539e0428cb145f5724da1`
- `echo/fixture-dead-rendered/review-receipt.json` · SHA-256 `1716d5183bd06c0afeee40f802ae82f8df7cfe63caced2b5ac8035d6f01dcadc`
- `echo-composition/fixture-duo-headless/review-receipt.json` · SHA-256 `9c44a313bad96f8fca9354cff369181b7b2bfa3abe2726149a2bf8bb624a886b`

<a id="bleed"></a>

### Lingering Essence Bleed across native seats

Twelve fresh Bleed cases matched between headless and rendered. All twelve Burn/Chill regression cases also matched. For both caster roles the last owned stack retired at closed tick 181, 226 or 271. The expiry posting was inclusive at rank zero. Rank one extended the stack without adding a pulse. Rank two added a three-HP pulse at 241. The independently calculated final HP values were 171, 171 and 168. The false early stack retirement and false extra pulse inputs were refused. Ordinary acquisition, later ranks, mixed-owner stacks and the remaining P16 families retain their gates. [Owning record](C10-lingering-bleed-peers.md)

Cold import, **525/525 GUT**, Player exclusions and the normal boot passed.

- `bleed/bleed-live/matrix.json` · SHA-256 `fa6fa682a285796b52ca50d39d622dd85e771fd9c623dab52faa7c0066ac6214`
- `bleed/burn-chill-live/matrix.json` · SHA-256 `eba1bb36a1d945337061ab7df371b495bcb664d5de62e3724229deda8b3aadbc`
- `bleed/offline/shortened_owned_stack/receipt.json` · SHA-256 `6c6ea27d994bd88fb5db170aeb16a0ece576c9918be76b99c98ca9b61a6abae1`
- `review-peer-facts.json` · SHA-256 `b6b48871515f75c2e07180759444cbe997861374b87a7f16f0284df523c102f4`

<a id="catalyst"></a>

### Catalytic Reaction snapshot budget

The original 4,033-byte packet remains available with the Catalytic cue in the submitted view. Independent zero-potency and eligible-reaction controls passed. Fresh Catalytic, single-status and Thermal Shock native receipts matched in both render modes. Candidate integration must keep the combined optional list and H08 ownership. Ordinary acquisition and remaining C05 qualification retain their gates. [Owning record](C05-catalytic-reaction.md)

Cold import, **464/464 GUT**, Player exclusions and the normal boot passed.

- `catalyst/catalyst_packet_review.log` · SHA-256 `e5531a51a26bf62f7c3be7aef3d8e4d18e990e7390695e89c2bb0537a2956579`
- `catalyst/catalyst_review_probe.xml` · SHA-256 `5358a5520370d8832de89e0fd69bda89899bb85bd1e4327839393c3681abfeb4`
- `catalyst/fixture-native-summary.json` · SHA-256 `f6490f5c67797dfd5b28516c3ce2720b7095addd28710c28004f1bcf1d35b451`

<a id="orbit"></a>

### Spinning Blade snapshot budget

The original 4,093-byte packet remains available with the Blade cue in the submitted view. The empty, Twin, covered and Momentum controls matched in both render modes. The rendered Twin view showed both blades and the real Sword sector. Rerun the caps with all integrated classifiers. Weapon and rune inheritance, the Sword third-attack counter, the Tempo bridge, evolutions and independent peers remain separate. [Owning record](C08-spinning-blade.md)

Cold import, **491/491 GUT**, Player exclusions and the normal boot passed.

- `orbit/orbit_review.log` · SHA-256 `9ca704b98ac3bd41dc14032c8b17ade7b708d3ec7e1312c13200d8d54b503026`
- `orbit/fixture-native-summary.json` · SHA-256 `d5717ef879aa921b3e0c71aa1a56a18979f3a6f543422bbb5eaf18f108a05346`
- `orbit/fixture-twin-rendered/orbit.png` · SHA-256 `f9932548bed806e20fa43c591c172f022ba5861cc7789ca9d0db6f80343b1c20`

<a id="collision"></a>

### Collision Burst snapshot budget

The original 4,093-byte packet remains available with the impact cue in the submitted view. Independent tied-contact controls passed. The solid, creature, tangent and unearned cases matched in both render modes. The Glacial Impact creature and tangent controls also matched. Rerun the caps and the tied-contact consumers when combining the reviewed classifiers. Ordinary rank access and independent peer play retain their gates. [Owning record](C09-collision-burst.md)

Cold import, **491/491 GUT**, Player exclusions and the normal boot passed.

- `collision/collision_packet_review.log` · SHA-256 `e5531a51a26bf62f7c3be7aef3d8e4d18e990e7390695e89c2bb0537a2956579`
- `collision/collision_review.log` · SHA-256 `8912874168e977c50258b3e9693de7819ea6b67edaa6c62334ada77c70aebe68`
- `collision/fixture-native-summary.json` · SHA-256 `4404aa2f360372a5ee4620c77310f9b4bb5e8aeda06f6e6154498f1caf100f90`
- `collision/glacial-native-summary.json` · SHA-256 `36459115cbdef401e4894d00267cccf7a02fa09fcb78595e28606acf0b100b99`

<a id="thermal"></a>

### Thermal Shock cooldown and owned pre-state

Fresh paired, Flame-only and teammate-Chill cases matched across render modes. Shock posted twice at ticks 61 and 181. Those two 12-HP debits accounted for the 24-HP difference from Flame-only, with the same three Burn postings. The teammate-owned Chill arm delivered no Shock. Missing closing samples and a synthetic acknowledged guest action in the host-caster control were refused. The verified writer evidence also covered the other caster assignments and both C10 matrices. This closes the prepared RP10 native witness scope. [Owning record](C07-thermal-peers.md)

Cold import, **525/525 GUT**, Player exclusions and the normal boot passed.

- `thermal/guest-paired-rendered/receipt.json` · SHA-256 `5408ec172a3682f2d46b2f1202bfe5cbce6a82e396f36960be0e7a43d1533cd0`
- `thermal/host-foreign-rendered/receipt.json` · SHA-256 `719979b2b937da0f77a433c09a70899a216bf74c2a71b828ba2b69f0773b7df5`
- `thermal/offline/missing_final/receipt.json` · SHA-256 `350b9ae9756ad9e8de2ff809094ca8f8dcf931f3508f58e9930dfc624e96b162`

<a id="piercing"></a>

### Ordinary Lance and Piercing Mastery route

Four fresh ordinary sequences covered selecting and skipping Lance in headless and rendered modes. The learned cases posted distinct front and rear damage contacts attributed to one Lance activation and produced one W04 eligibility fact. The skip cases cleared both fights with zero such facts. A separate cold process confirmed the clear run marker and recorded balance for each sequence. Learned sequences could return after other first offers, adding three common per earlier return before the 12-common complete route. Independent geometry certification across 64 generated seeds covered east, south and west seams with zero blocked lanes. This scope ends at eligibility and ordinary currency. Signed production issuance, replayable recovery and cold purchase remain open. [Owning record](WP21-ordinary-piercing.md)

Cold import, **525/525 GUT**, Player exclusions and the normal boot passed.

- `piercing/ordinary-live/receipt.json` · SHA-256 `53ba063d259dc82a367b9cf242117333ed69f22212de3e65dd9a5854c9286285`
- `piercing/ordinary_seams.log` · SHA-256 `b2d8d050a44377041d6cbcbbcd4551b5c4ac0516c66062928d502ce4e840757e`
- `piercing/ordinary-live/learn-lance-rendered/earned-lance.png` · SHA-256 `d2f9d2c15421fc537eab2243609059ea9da9e47ebb01350a3a7369506ccc0dc0`

<a id="frozen"></a>

### Frozen Wounds resistance and Chill expiry

Fresh full, half, immune and Bleed-only runs matched in both render modes with both caster roles represented. From the owner-specific 30% Chill cap and resistance, the first two pulses independently calculated to 390, 345, 300 and 300 hundredths. The tick-181 pulse was 300 in every arm. Chill was visible through 121 in the rune-pair cases, then cleared at 122. The copied receipt with a wrong caster or shifted sample clock was refused. Ordinary acquisition and separate package acceptance remain due. [Owning record](C07-frozen-peers.md)

Cold import, **525/525 GUT**, Player exclusions and the normal boot passed.

- `frozen/guest-half-rendered/receipt.json` · SHA-256 `0a1e70721b03c380ad12e1c7d4b6b566607a1007aaa8f47e7b8c087404729e27`
- `frozen/guest-immune-rendered/receipt.json` · SHA-256 `44919f3fb43a925092d9993eb9c920e67d7dbb8bd6418b58625479fbb2a5cd76`
- `frozen/offline/shifted_recipient_clock/receipt.json` · SHA-256 `8b397c30e5d32714841156971cbc476bfe0b15a80e5f0aa8685c76257cb640bf`

<a id="lightning"></a>

### Flashfire and Conductive Rime over native peers

Six fresh headless and rendered pairs covered Flashfire, Rime, Lightning alone, cover and both teammate-owned status controls. Flashfire produced one Beta burst. Two Rime arcs ended at the same Third marker and reduced its HP to 88. Cover preserved Third at 100 and hid it from the guest caster. The foreign Burn and Chill cases produced the base contacts with zero added reaction. The exact verifier refused wrong acknowledgements and a claimed lost peer. Inspected the tick-2 effect and cover samples. Rune acquisition and other C07 qualification retain their gates. [Owning record](C07-lightning-pair-peers.md)

Cold import, **525/525 GUT**, Player exclusions and the normal boot passed.

- `lightning/host-flashfire-rendered/receipt.json` · SHA-256 `b36d8d616eedade8d0056e763e2c21cb1dea85fe019684f475dd098daf504748`
- `lightning/guest-rime-rendered/receipt.json` · SHA-256 `3a3cb451029afa9195b0435bca04470392ea17e418b19a65261ab318b3994d23`
- `lightning/guest-rime-cover-rendered/receipt.json` · SHA-256 `209d3e3c1e29dd1b47444556f5ed642169350e4df6dab686e341450c2ecd9b6f`

<a id="rescue"></a>

### Generated-realm rescue and Silent Garden role fence

The generated-realm fixture range is `61d6a560661435b85cb220827cfb10be73a643da..71ba70c97194686f98d3b6c7614fb9ed1d9a60b9`. The exact role correction is `ec4b8eab8d80d909f19372b4d0248aa8e8875019..de6222fea30dcf6d56b33eb0c1c7967a2da0c7c7`. Five fresh headless and rendered pairs covered the four optional realms, both rescuers and interruption. The exact body was private during split scope, far interaction was refused, and revival restored 6 HP at that body on life 2. The interrupted Archive arm retained progress and completed at 553 instead of 541. Reversed fixtures under the guest-rescue flag completed the exchanges and were refused in Silent Garden and Hall of Echoes. All 12 saved scopes and 24 independent wrong-role or shifted-body controls agreed. Merge the approved return checker and rescue role correction with a shared-driver retest. Multi-helper, authored and dense-host rescue and NF-04 remain open. [Owning record](WP18-rescue-realms.md)

Cold import, **526/526 GUT**, Player exclusions and the normal boot passed.

- `rescue/archive-interrupted-rendered/receipt.json` · SHA-256 `b146fc3195d54f9f423609cbb590275544dd6e920e6eedefff0d6d7cf89ef6c8`
- `rescue/hall-host-rendered/receipt.json` · SHA-256 `6aedae424ddbd6b692cb84dccb8433cbb850ae36ffcab1e7ba639985c9cc6023`
- `rescue/wrong-direction-silent_garden/receipt.json` · SHA-256 `a002d8e34e7463b138a887e82ef910999f1f37cc68e707364c66665a5e4f12d9`
- `rescue/review-role-controls.json` · SHA-256 `5a05b0c9133aa8f3df024813ae30c02e4783252b7e95af8d5bbebf5cc5181b5b`

<a id="motion"></a>

### Detached certified movable-object preview

An independent equal and opposite second impulse with a distinct occurrence removed the first preview contact. The new preview neither moved the body nor transferred momentum. Mutating its returned finish did not alter the commit, which stayed at the original pose with zero impacts. The same step could settle only once. Both pillar tip-impact and protected-route native pairs matched, as did the exposed and tip-screened W05 controls. This enables the scheduled live host contact work. Chronological interleaving, creature HP/control, finite pickups and scale qualification retain their gates. [Owning record](C24-motion-preview.md)

Cold import, **526/526 GUT**, Player exclusions and the normal boot passed.

- `motion/motion_restart.log` · SHA-256 `b24697928e33ccfc004f9e28b35baf8c6be044a56d86fdcc81cb6a8840ecca65`
- `motion/fixture-native-summary.json` · SHA-256 `42bdc6d28549875429d63025761b49ad42c3742300598145c40da439961ad52c`
- `motion/hammer-native-summary.json` · SHA-256 `531ebcfdde7d38cfda82f69ee374d39aa2874487df2b69ac81aac1b76a1f853c`
- `motion/fixture-route-rendered/stopped.png` · SHA-256 `926018f9bf4ca8e23b9c6bae2a6f1fba7814adb429328ecacccf31245e07fb4e`

<a id="countdown"></a>

### Native final-arena preparation deadlines

Four fresh peer runs matched across both render modes. The early path entered at tick 8, reaching zero at 608. The ordinary path entered at 90,000, reaching zero at 90,600. The host reported one step remaining at offset 599 and zero at 600 and 601. The guest decoded stable live and downed seats across the boundary. The failed currency write held the transfer, and retry posted 17 common once while retaining the body's wait. The verifier refused skipped inclusive, moved corpse and replaced body-clock controls. Scope covers the staged native gateway witness. Playable assembly, guest timer presentation, authored arena outcomes, Creator activation and the trial-binding correction retain their gates. [Owning record](WP25-arena-native-countdown.md)

Cold import, **526/526 GUT**, Player exclusions and the normal boot passed.

- `countdown/countdown-live/early-rendered/receipt.json` · SHA-256 `f067124260d3ac82fdaf00fc6812223bc8430d6cf6a85e7778139f6db823668d`
- `countdown/countdown-live/normal-rendered/receipt.json` · SHA-256 `e64c5e01367ae422fef896a82d90b097fe47388a7a9c868cce1da0a077b28a73`
- `countdown/offline/skipped_tick/receipt.json` · SHA-256 `e7aac65404a47fa16d96977857cbff792468a43980b390abe7d6bc6274638649`
- `countdown/countdown-live/normal-rendered/deadline.png` · SHA-256 `0f3f5e45397ea8d189795857876c45f35ea359483dc00ae996eee7f6f58ca1c0`

<a id="tempo"></a>

### Battle Tempo Unbroken Rhythm and rank-four cadence

Six fresh native pairs confirmed ranks one through four and the unlearned and covered controls. An independent integer-credit calculation reproduced Sword and Familiar steps 1, 54, 101 and 148 at rank three and 1, 52, 96 and 139 at rank four. Both ranks kept the sampled dart at 12 movement units per step. Exact GUT cases cover a hit on a decay step, duplicate contacts, rank selection at both sides of lower-rank expiry and a replaced life. Peak Performance damage, Spinning Blade integration, evolutions, ordinary rank access and independent peers remain open. [Owning record](C08-tempo-rank-milestones.md)

Cold import, **528/528 GUT**, Player exclusions and the normal boot passed.

- `tempo/review-clock.json` · SHA-256 `caa46fe4873644333c9605e3018655e950d372fccdd7ffcf9468c27cc296c5c9`
- `tempo/fixture-native-summary.json` · SHA-256 `75d0c5cf6a55d2a364651ede0dfb9b3c6cb7996fd58e93dc2b61ca54be80a520`

## Remaining review queue and gates

Every exact assignment in R17 and R18 has a recorded disposition. Return WP25-GT2, C05-LF2 and C08-ES2 to their implementation owners. Each corrected head needs a fresh independent disposition and the corresponding integration retest.

The R17 guest deadline, return verifier and shared optional cue source can advance through integration. Compose one encoder with the three approved cue classifiers and retest the near-cap packets and the feature receipts on the combined tree. The WP18 rescue verifier, WP25 countdown, C07 witnesses, C10 Bleed, ordinary Lance route, C24 motion preview and Battle Tempo may be used within their accepted scopes after applicable integration checks. Tied creature order was already present in the reviewed `dev` history.

WP18 NF-04 and dense-host qualification remain open. Keep event advancement disabled and WP27/C27 gated. Authored rescue and multi-rescuer evidence remain due. WP23/WP24 still require durable credential custody and full original-host recovery. WP21 still requires the signed production progression frontier and cold purchase. WP25 retains playable composition, authored outcomes and final-arena/victory gates. C24 retains chronological scheduling and creature/pickup work. C05, C07, C08, C09 and C10 retain the remaining catalog, ordinary acquisition and peer scenarios in their cards.

Recommend cross-model re-audit of the combined recipient cap, C24 certified ordering and motion scheduling, WP23 authenticated socket boundary, and WP18 trace and rescue validators when the regular reviewer returns.
