# R17–R18 independent checkpoint review

Temporary Codex reviewer, 2026-11-30. The owner authorized a separate, non-writing Codex reviewer while the regular Gemini/Antigravity reviewer is unavailable. This record covers the R17 and R18 assignments discovered on local `dev` at `14fddb050372b156ec8dd40d607d45806d00d78e`. [Temporary assignment](../IMPLEMENTATION_PLAN.md#temporary-independent-reviewer)

Recorded dispositions for **10 of 20** assigned checkpoints. **3 APPROVED**, **4 APPROVED WITH NON-BLOCKING LIMITATIONS**, **3 CHANGES REQUIRED**, **0 BLOCKED — VERIFICATION INCOMPLETE**. These are exact checkpoint dispositions. Parent package completion and technical gates retain their plan criteria.

The candidate archives used pinned Windows Godot `4.7.stable.official.5b4e0cb0f`, isolated profiles and `GODOT_MCP_RUNTIME=off`. Cold checks used the repository SQLite bootstrap, the declared GUT inventory, Player pack exclusions and the normal Player boot. Native witness runs used Windows Dev exports with the named disposable fixture entries. Peer runs used separate authenticated loopback processes. The return-trace correction changes a Python verifier and was checked through exact-source unit tests and archived native inputs.

The independent evidence root is `.qa-evidence/r17-r18-codex-review/`. Its `first-review.sha256` lists 529 reviewed files and hashes to `3e1c08cf382a4ac17b52691d2671d099d2d4f0352a55defeec4ac96aaeb5a8b8`. The per-candidate `cold.json` records archive and Player/GUT digests. Reproduction drivers and added probes are in the evidence root. The review checked all 2,446 entries across 23 published writer manifests and matched their cited digests. See `writer-manifests.json` for the paths and counts.

## Exact dispositions

| Checkpoint | Exact base → head | Disposition |
|---|---|---|
| [Tied creature contact order](#ties) | `3315394b099b386de28c0452bf0f24a5aae1e86e` → `f51dad86a2400e4abb91a8ceec976a70c2e3ba58` | **APPROVED** |
| [Living walk-return receipt and PNG verification](#return) | `f51dad86a2400e4abb91a8ceec976a70c2e3ba58` → `76cef4957723a0a5b4977537171fe4fc68e614bc` | **APPROVED** |
| [Gateway trial party binding](#trials) | `c1885d15b1f90696a389bfb0b22090e9f24e3cef` → `0912981c74ec8bbf22bd10c4a573ed5d49836efb` | **CHANGES REQUIRED** |
| [Guest READY across the poll deadline](#guest) | `548eed76468c0b351ed44010b739be275589533c` → `8cee83795e88ca59f3d0b4f0cf26206c87b5de74` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Living Formation checkpoint restore](#formation) | `2965728439c22119dacc4ca2d1d0009262d3e6b6` → `aa067c84dcaaf720b00734a485caed40858ab66c` | **CHANGES REQUIRED** |
| [Shared byte cap for optional recipient cues](#cues) | `22de94e05005fd3f9765dc2dee4a2875605fde5f` → `32b7b9bef8f10bb1e6e9686cc63129b260717402` | **APPROVED** |
| [Scheduled Sword Echo and one paid copy](#echo) | `feeaf5af9906757ba9820d8a868c8722a8162443` → `aa302934d27ed2fec00883468704898e43ae42e6` | **CHANGES REQUIRED** |
| [Catalytic Reaction snapshot budget](#catalyst) | `9cfd8f4ce026c120712cb2129d93e7e625470f13` → `5289febd759478d47895edd662280e5a4bf201de` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Spinning Blade snapshot budget](#orbit) | `9c7a1ffdf00636387a2e0c7089ef0336ad0740cb` → `bc82c14c827491841f93916b2bc414513f5d9000` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |
| [Collision Burst snapshot budget](#collision) | `887eac7ddf037b03d598819e55f131dae22c2058` → `4ca92e3b194230107a5c62c3cb364bd08d91583d` | **APPROVED WITH NON-BLOCKING LIMITATIONS** |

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

## Remaining review queue and gates

Native verification continues on the remaining exact assignments. Their plan rows still show the assigned review. NF-04, parent acceptance and the existing integration gates remain open.
