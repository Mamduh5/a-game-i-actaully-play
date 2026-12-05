# C10 weapon Bleed Final Resonance

**R116 REVIEW REQUIRED.** Codex releases `56b4a06a4de687da47511fc50f384a95dd199893..8847ff92db08839d707c00cb4ea87ff2f775e568` (tree `6d6c261a2b55e63f5c1408b877daadd9be075d25`) on `work/r116-c10-bleed-resonance` to Antigravity/Gemini or the assigned non-writer. The scope uses the independently accepted weapon Burn and Bloodfire Final Resonance contracts and adds the original weapon's Bleed. [C10](C10.md) · [P16](../GDS.md#catalog-p16) · [R110 integration](DEV-INTEGRATION-R110.md)

## Owner-delegated rule

An original seat weapon stack from a hostile HP or barrier debit can contribute at rank five. Its application snapshots the paid eligibility, both visits and original physical offense. The surviving eligible stacks contribute their own aged damage components to one physical hit at natural expiry. Each contribution scales its captured base by elapsed whole ticks over 180, with a twofold cap. The existing defense calculation applies to the resulting components. Exact-instant ordinary damage and refreshes settle before the natural expiry. Consumed stacks, a dead owner or changed visits remove eligibility. The hit uses the existing P16 cue and creates no new Bleed. The scale reuses the existing Final Resonance tuning and awaits owner playtesting.

## Writer verification

- The pinned Godot 4.7 cold import and exact GUT inventory passed 767/767 with 44,573 assertions. The new tests cover a yield before publication, a later rank gain, exact-instant refresh, partial consumption, independently aged components and the cap, death at expiry and both visit mismatches. The target-visit test changes the sampled visit directly because the starter hostile cannot cross realms. The source-visit control uses an actual round trip.
- Both authenticated caster assignments matched in headless and rendered mode at ranks four and five. They shared the same original Sword hit and five ordinary Bleed ticks. At rank four the target finished with 165 HP. Rank five posted one 5.25 HP hit at tick 316 and disclosed the P16 cue to the peer, ending at 159.75 HP. The rank-two Bleed and Burn/Chill controls also passed.
- The 343-file Windows Player exclusion audit and isolated boot passed. The Dev dispatcher source tree, overlay and binaries have recorded hashes. The rendered rank-four and rank-five frames at tick 316 show the expected cue difference.

## Independent reproduction

Run `.qa-evidence/R116/verify_exact.ps1` from the repository with the exact checkout in `-Project`, a fresh evidence directory in `-Output` and `-Role reviewer`. Challenge simultaneous Burn and Bleed expiry, a refreshed full stack set, a consumed stack at expiry and a visit or life replacement. R115 and R111 compose without source conflicts in merge previews. Retain the current records from `dev` when composing accepted scopes.

Enduring Potency still requires an authored hostile shortening or removal consumer. Other eligible fields and effects and the complete C10 package disposition retain their gates.

| Evidence under `.qa-evidence/R116/` | SHA-256 |
| --- | --- |
| `verify_exact.ps1` | `37cda158bf5d2e7cb88782e9a3f29dd513bf0609077b44f611ed45b36c8b42ea` |
| `verify_bleed_resonance.py` | `a45903e1b7ef4e4f6436719a7e39e767423a8b1a1b5b01212cc37b2741466af1` |
| `8847ff9/dispatch-source.json` | `814331c0558c1e9f9824616049eb5c5c2803d46294ab13cd65a11c7c7c5e4de8` |
| `8847ff9/gut.xml` | `7a6f2537a27d6e5bbf4f3fe820099030d446fb9d8af8930346ed5f6521162fe4` |
| `8847ff9/gut.log` | `6ccf1481a9040f8f4693bb9a17cffaf49b48a3e4bd19d602bd8b5f0073bf72de` |
| `8847ff9/player-audit.log` | `ada5c942f0ac380cc18c8f35c4c45e4ef381c3c651f559533a4855e836985f3c` |
| `8847ff9/player-identity.json` | `162f524949192c67e9ab2d304170f11587e5b6b4f79d516b24c0665a71e47bf1` |
| `8847ff9/player-boot.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `8847ff9/bleed-resonance.json` | `b175f7bdfe138989a0cd3d491ab4e34c25b05db91d8c8626cb3f7ef90f208e4e` |
| `8847ff9/peer-files.json` | `bb759bbe191021b973092b45da97d2971f9ad6cfbeb85dd2524d390a02ef9317` |
| `8847ff9/peers/host-rank-4/rendered/lingering-316.png` | `6d74c4c97fa6eea2c189455493b16c9e89a3bcb30e0aadaa7b9cf7e9b21b373f` |
| `8847ff9/peers/host-rank-5/rendered/lingering-316.png` | `afe2603906a73ee170b7f112f1d86a39d0adfe2d881a7f88e318a9ca4c298e60` |
| `8847ff9/peers/guest-rank-4/rendered/lingering-316.png` | `a32d9b000d2d4385aee8823c8d546ec10773e68780575bdf30da8ceefcb53ebb` |
| `8847ff9/peers/guest-rank-5/rendered/lingering-316.png` | `1b4ebd95df7cc4317ee4325b70e1568118a85801bafcd09d142e06ed1d0b73bd` |
