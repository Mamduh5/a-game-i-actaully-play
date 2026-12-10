# Independent Review Disposition — 2026-12-10 Batch 2 (Antigravity / Gemini)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Repository head at review close:** `6ab235a7` (`dev`, clean working tree)
- **Scope:** Five pending `REVIEW REQUIRED` scopes across `WP24`, `WP21`, `WP27`, and `C10`:
  - `WP24` `R281` (`462918d6..e6838251`, Production + Dev, resolving `WP24-R271-F1`)
  - `WP21` `R288` (`cdd21611..e19ae977`, Dev-only)
  - `WP27` `R285` (`074c8e98..f22d4736`, Production + Tests + GDS + Dev)
  - `C10` `R287` (`6f3ef9c6..9bb79837`, Production + Tests + GDS + Dev + `tools/qualification`)
  - `WP27` `R290` (`3becaa74..bfa25def`, Dev-only)
- **Independent reviewer evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity-2/`
- **Previous batch:** [2026-12-10 Review](REVIEW-2026-12-10-antigravity.md)

## Summary disposition

| Scope | Package | Candidate range | Tree SHA | Classification | Disposition | Key findings / notes |
|---|---|---|---|---|---|---|
| `R281` | WP24 | `462918d6..e6838251` | `2eba90589143...` | Production + Dev | **APPROVED FOR INTEGRATION** | **Resolves `WP24-R271-F1`.** Clean-archive `870/870` GUT (`0` failures), `4/4` adversarial (`25 ms` `_current()` stall past deadline), native `at` (`180,000 ms` accept) & `after` (`180,001 ms` refuse) both roles |
| `R288` | WP21 | `cdd21611..e19ae977` | `1e66862ebdfe...` | Dev-only | **APPROVED FOR INTEGRATION** | Zero non-`dev/` diff; `4/4` native career arms (`host`/`guest` × headless/rendered) passed from byte-verified `R275` copies with 225-tick Bleed & verified PNGs |
| `R285` | WP27 | `074c8e98..f22d4736` | `0f42e767d3b6...` | Production + Tests + GDS + Dev | **APPROVED FOR INTEGRATION** | Clean-archive `873/873` GUT (`0` failures), `4/4` adversarial (mid-warning death, Tier-5 allowance 3 + reanimation refusal, invalid configs, arena retirement), Player boot & matching native headless/rendered runs |
| `R287` | C10 | `6f3ef9c6..9bb79837` | `49a92dee588a...` | Production + Tests + GDS + Dev + `tools/qualification` | **APPROVED FOR INTEGRATION** | Clean-archive `872/872` GUT (`0` failures), `4/4` adversarial (compound interior/outer-edge dedup, zero Echo/Resonant Current, anchored/out-of-reach, direct rejections), Player boot & 16 native peer runs |
| `R290` | WP27 | `3becaa74..bfa25def` | `f06653249446...` | Dev-only | **APPROVED FOR INTEGRATION** | Zero non-`dev/` diff; headless and rendered native pairs matched identically across ticks `89,999..90,001` in Overworld Foundry and Silent Garden with verified PNGs |

**Provenance audit across all 5 scopes (`queue-integrity-all6.json`):** `5/5` exact `merge-base` and tree SHAs verified, `5/5` clean writer worktrees verified, **`81/81` cited writer SHA-256 hashes matched (`0` mismatches)** across these five scopes (`98/98` including `R286`), and **all stamped Windows binaries verified 100% SHA-256** against their tracked build stamps.

Remaining `REVIEW REQUIRED` scopes queued for the next review wave: `WP27` `R286` (`6d318486`), `WP24` `R291` (`3f0bd1bb`), and `WP24` `R292` (`e0a57f92`).

<a id="wp24-r281-disposition"></a>

## WP24 `R281` disposition

### `R281` — Validated original proof timestamp at the exact return deadline (`462918d6..e6838251`)

- **Disposition:** **APPROVED FOR INTEGRATION** (supersedes `R271` and resolves **`WP24-R271-F1`**).
- **Provenance and source audit:**
  - Verified exact range `462918d6e33fd308ace6c3b85f329aa0e202feb2..e68382517ce0c985d6ce86a7440af355239104f8` (tree `2eba9058914336fc5a2e2baf336a52cbcc8634ce`), clean worktree, `23/23` writer hashes, and `3/3` dispatch binaries (`game.exe`, `game.pck`, `libgdsqlite.windows.template_debug.x86_64.dll`).
  - Audited both changed files (`src/app/shared_starter_opening.gd`, `dev/fixtures/wp24_live_link_probe.gd`):
    - Production change (`ParkedRoom.confirm_reclaim`) captures `var proof_arrived_at := Time.get_ticks_msec()` at callback entry (after native admission has already verified the original guest's proof, before the local SQLite `_current()` ownership read) and passes `proof_arrived_at` into `_return_window.authenticated_return(proof_arrived_at)`. Short-circuiting preserves zero window mutation when `_current()` is false, anchors `_sync_due = proof_arrived_at + 30_000`, and retains the post-fence `_within_window()` live check.
    - Dev witness corrects both `WP24-R271-F1` root causes: adds a `2.8 s` controlled guest-side receive pause after writing `BEFORE_LOSS` so the original host declares loss first and the surviving guest keeps `> 1.2 s` of margin past the host's `180,000 ms` cutoff, and launches the fresh host early enough (`~10–12 s` remaining) to dispatch the verified proof at exact `180,000 ms` (`at`) or `180,001 ms` (`after`).
- **Clean-archive GUT and independent adversarial verification (`r281-gut/gut.xml`, `r281-gut/test_adv_r281.xml`, job `101d6f4d`):**
  - Exported a fresh `git archive` of `e68382517ce0c985d6ce86a7440af355239104f8`, ran cold SQLite bootstrap + `--import`, and passed **`870/870` GUT tests (`0` failures, `0` errors)**.
  - Passed **`4/4` independent adversarial tests (`0` failures, `0` errors)**:
    1. `RunRecoveryWindow.from_retained_deadline`: inclusive accept at `180,000 ms` (`+30,000 ms` sync inclusive, `+30,001 ms` refused) and permanent refusal at `180,001 ms` (`_sync_due == 0`, `_expired == true`).
    2. `ParkedRoom.confirm_reclaim` short-circuits when `_current() == false` without arming `_sync_due` or expiring a live `_return_window`.
    3. `ParkedRoom.confirm_reclaim` refuses a proof arriving `1 ms` past `_return_due`, marks `_return_window._expired = true`, and leaves `_fenced == false`.
    4. Exact production-fix witness: with `10 ms` left at callback entry and a `25 ms` simulated `_current()` SQLite stall pushing wall clock past `_return_due`, `confirm_reclaim()` succeeds using `proof_arrived_at` and anchors `_sync_due <= entry + 10 + 30_000` (not post-stall time).
- **Independent native Windows verification (`r281-at`, job `6ed6d2a2`; `r281-after`, job `8a066a7c`):**
  - **`at` (`180,000 ms` exact accept, first attempt pass in both roles):**
    - `alice` hosting: sealed `pid 25056` at tick `71`, armed with `10,286 ms` remaining, proof dispatched & checked at `180,000 ms` (`dispatch_offset_usec: 6`, `accepted: true`, `fenced: true`), guest baseline arrived at `178,779 ms` (`~1.22 s` guest margin), new host `pid 5212` resumed generation `2` (`71→96`, `ack: 4`) and settled the original `/open`→`/settled` session; guest moved `72→87` (`ack: 4`).
    - `bob` hosting: sealed `pid 2184` at tick `64`, armed with `12,577 ms` remaining, proof dispatched & checked at `180,000 ms` (`dispatch_offset_usec: 0`, `accepted: true`, `fenced: true`), guest baseline arrived at `178,441 ms` (`~1.56 s` guest margin), new host `pid 17188` resumed generation `2` (`64→80`, `ack: 4`) and settled the original session; guest moved `65→72` (`ack: 4`).
    - Visually inspected `alice-guest-cold-resumed.png` and `bob-guest-cold-resumed.png`: clean resumed active co-op frames (`HP 100 / 100`, `Run time 0:01`, `Leave run`, active combat).
  - **`after` (`180,001 ms` exact refusal, first attempt pass in both roles):**
    - `alice` hosting: sealed `pid 17324` at tick `64`, armed with `10,946 ms` remaining, proof dispatched & checked at `180,001 ms` (`dispatch_offset_usec: 0`, `accepted: false`, `fenced: false`, `reserved: false`, `victory: false`, generation `1` held at `64`); surviving guest reached independent expiry at `180,026 ms` holding view tick `27`.
    - `bob` hosting: sealed `pid 6744` at tick `86`, armed with `9,746 ms` remaining, proof dispatched & checked at `180,001 ms` (`dispatch_offset_usec: 0`, `accepted: false`, `fenced: false`, `reserved: false`, `victory: false`, generation `1` held at `86`); surviving guest reached independent expiry at `180,024 ms` holding view tick `69`.
    - Visually inspected `alice-guest-interrupted.png` and `bob-guest-interrupted.png`: clear `"Run interrupted. The original connection could not be restored."` notice and `Return to preparation` control.

<a id="wp21-r288-disposition"></a>

## WP21 `R288` disposition

### `R288` — Ordinary Lingering Essence (`P16`) purchase and first use (`cdd21611..e19ae977`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `cdd2161112844ea44bac780fd9c809a683f1b0a7..e19ae977b20188c048a85be6183b95b66f5c29cf` (tree `1e66862ebdfe81016f40b75d87c69d8f4f3084e2`), clean worktree, **zero non-`dev/` diff** (3 files under `dev/fixtures/wp21_enduring_influence_career_probe.*`), `14/14` writer hashes, and `4/4` Dev export binaries matching `build-stamp.json`.
  - Audited `wp21_enduring_influence_career_probe.gd`: exercises the real solo shell UI (`%OpenProfile`, `%WeaponChoice`, `%OpenEquipment`, `%ChooseCandidates`, `%StartSolo`, reward card click, `%FirstRune` Bleed) without injecting currency or advancing the reward queue directly, and preserves the source `R275` SQLite databases byte-for-byte.
- **Independent native Windows verification (`r288-career`, job `d9f94e4f`):**
  - Passed all **`4/4` native arms** (`host-headless`, `host-rendered`, `guest-headless`, `guest-rendered`) continuing byte-verified copies of the retained `R275` host (`432866bf...`) and signed-guest (`a0a9cad6...`) discovery databases:
    - Observer `bob` remained `LOCKED` (`access: 1`, `balance: 6`) and unable to nominate `P16` in all 4 arms.
    - Learner `alice` started at `9` common, refused purchase below `30` without mutating the checkpoint, funded `9→30` across 7 distinct ordinary starter runs (`+3` each), purchased `P16` once (`30→0`, generation `36` host / `29` guest, immediate repeat disabled), reopened cold as `OWNED`, nominated `P16` with `R01` Bleed, earned and applied `Lingering Essence · Rank 1` on fresh draws (attempts `1, 2, 5, 2`), and applied exact **225-tick Bleed** (`at: 61`, `through: 286`) on `starter/second`.
    - Visually inspected `host-rendered/purchase/owned.png` (byte-identical to writer capture: `Owned`, `Common 0`, disabled `Buy equipment`, `"Equipment unlocked."`), `guest-rendered/purchase/insufficient.png` (byte-identical to writer capture: `Discovered`, `30 common currency`, `Common 9`, `"Insufficient common currency."`), and `guest-rendered/learn/extended-bleed.png` (live Sword arc hitting `starter/second` at `Run time 0:01`).

<a id="wp27-r285-r290-dispositions"></a>

## WP27 `R285` and `R290` dispositions

### `R285` — Warned Hunter arrivals and finite allowances (`074c8e98..f22d4736`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `074c8e982b5549a25e024f8f58ce907086d0efcf..f22d4736cfbcb8783f2b6eda3aaa38f568c9454f` (tree `0f42e767d3b664ff9db83dffb920ea6fd76a0741`), clean worktree, `18/18` writer hashes, and `11/11` binaries across both `build-f22d4736` (`dev` + `player`) and `hunter-dev-f22d4736`.
  - Audited all 8 changed files (`src/world/world_activity.gd`, `src/run/starter_encounter.gd`, `tests/unit/test_world_activity.gd`, `docs/GDS.md`, `docs/records/WP27.md`, and `dev/fixtures/wp27_hunter_arrivals_probe.*`):
    - Typed `HunterKind` (`UNRAVELLING`, `ERASURE`) with fixed `3 s` (`180`-tick) warnings, core-anchor-only clear footprints (`module in WorldTopology.ANCHORS` + blocker-free snapshot), Overworld-only admission, Collapse-only Erasure warning (`first_tick - warning_ticks >= 90,000`), independent living allowances (`Unravelling` `1→2` at `15:00`; `Erasure` `1→2→3` at tiers `1/3/5`), escalating cadences (`Unravelling` `6:00→4:00→3:00`; `Erasure` `3:30` minus `30 s`/tier to `90 s` floor), reanimation cap guard in `WorldActivity.reanimate`, and rejection of untyped Hunter sites in `StarterEncounter.schedule_reinforcement`.
    - `OWNER-T04` provisional Hunter schedule registered cleanly in `docs/GDS.md` §23.4.
- **Clean-archive GUT and independent adversarial verification (`r285-gut/gut.xml`, `r285-gut/test_adv_r285.xml`, job `eff2e227`):**
  - Exported a fresh `git archive` of `f22d4736cfbcb8783f2b6eda3aaa38f568c9454f`, ran cold SQLite bootstrap + `--import`, and passed **`873/873` GUT tests (`0` failures, `0` errors)**.
  - Passed **`4/4` independent adversarial tests (`0` failures, `0` errors)**:
    1. Mid-warning death safety & slot release: killing a living Unravelling at tick `50,301` after its `50,220` warning was skipped for capacity produces zero unwarned spawn at `50,400` (`&"no_clearance"`), consumes the opportunity, and spawns a fresh distinct ID (`spawn/18:hunter/unravelling/72000`) after warning at `71,820`.
    2. Erasure Tier-5 allowance 3 alongside saturated ordinary population (`base_living = maximum_living = 1`) and reanimation cap refusal: reaches `3/3` living Erasures across Tiers 1/4/5 (`90,180`, `113,580`, `120,780`), refuses 4th at `126,180` (`&"full"`), replaces defeated `e1` with `e4` at `131,580`, and rejects `world.reanimate(e1, ...)` while `3/3` live.
    3. Configuration tamper rejections: `SourcePressure` on a Hunter, non-`180` warning ticks, non-Overworld realm, swapped `hunter/erasure` ID on `UNRAVELLING`, `rules.hunter == false`, and late registration at `tick > 0` all rejected.
    4. Ordinary `SoloStarterRun` opening rejects untyped Hunter site on `schedule_reinforcement`, admits Erasure at `90,180`, and cleanly retires `_activity._sites` and living Hunters upon normal gateway `INTERACT` to `unfinished_canvas` epoch `2`.
- **Independent native Windows verification (`r285-native`, job `761743d5`):**
  - Clean stock Player boot (`flavor=player has_dev_fixtures=false has_gut=false has_mcp_runtime=false has_tests=false`).
  - Headless and rendered Dev outputs matched identically (and matched writer's `summary.json` and all 4 PNGs byte-for-byte): Unravelling warned at `28,620` / arrived at `28,800` (`[640, 80]`, max `722.88`), Erasure warned at `90,000` / arrived at `90,180` (`[128, 80]`, max `2,520.0`), retained Unravelling HP `702.88` across Collapse as its cap scaled to `2,520.0`, and ordinary gateway entry reached `unfinished_canvas` epoch `2` at tick `90,181`.
  - Visually inspected `unravelling-warning.png`, `unravelling-arrival.png`, `erasure-warning.png` (showing Erasure warning ring, Foundry Vent ring, and green gateway beacon), and `erasure-arrival.png`.

### `R290` — Native split-realm Collapse boundary (`3becaa74..bfa25def`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `3becaa7458584c91b9fc64d7eded6c3af38e21c9..bfa25def6b5bfb2d155968c1bac9b5c559d1a131` (tree `f06653249446ffccca9bd7529aa728d53c2db018`), clean worktree, **zero non-`dev/` diff** (3 files under `dev/fixtures/wp27_split_collapse_probe.*`), `12/12` writer hashes, and `3/3` dispatch binaries.
  - Audited `wp27_split_collapse_probe.gd`: uses real optional passage (`silent_garden`), movement acknowledgement `2`, stale baseline refusal, and feeds cross-realm subjects into `RecipientView.pack` specifically as a filter control verifying cross-realm actors are stripped before transmission.
- **Independent native Windows verification (`r290-split`, job `f01becab`):**
  - Headless and rendered native pairs matched identically (and matched writer's `summary.json` and both PNGs byte-for-byte) across ticks `89,999`, `90,000`, and `90,001`:
    - Host (`overworld`, Ancient Foundry): `Run time 24:59` tier `0` → `Run time 25:00` `Collapse tier 1 · Next 2:00`; wounded resident held `17` HP as maximum rose `112.498333→157.5`; fresh arrival `spawn/21:split-foundry-arrival/90000` entered at full `157.5`; actors strictly local.
    - Guest (`silent_garden`): `Run time 24:59` tier `0` → `Run time 25:00` `Collapse tier 1 · Next 2:00`; wounded resident held `13` HP as maximum rose `107.998400→151.2`; fresh arrival `spawn/20:split-garden-arrival/90000` entered at full `151.2`; actors strictly local (`host` and foundry actors absent).
    - Visually inspected `rendered/host/collapse.png` and `rendered/guest/collapse.png`: distinct module topologies (Foundry vs Silent Garden), clear `Run time 25:00` / `Collapse tier 1 · Next 2:00` HUD, and both local enemies flanking each seat.

<a id="c10-r287-disposition"></a>

## C10 `R287` disposition

### `R287` — Arcane Tether Final Resonance on Recipe 17 (`6f3ef9c6..9bb79837`)

- **Disposition:** **APPROVED FOR INTEGRATION**.
- **Provenance and source audit:**
  - Verified exact range `6f3ef9c6174d06f1eef383e8a99d5a6c810d56cc..9bb7983756c713b928a5215a17ceb16704b5aaec` (tree `49a92dee588a8cd83158886dfeea5afba6a5baa9`), clean worktree, `14/14` writer hashes, and `7/7` binaries (`dev` + `player`).
  - Audited all 13 changed files (`src/combat/combat_kernel.gd`, `src/delivery/arcane_tether.gd`, `src/delivery/combat_tether.gd`, `src/run/starter_encounter.gd`, `src/app/solo_starter_run.gd`, `src/app/shared_starter_opening.gd`, `docs/GDS.md`, `docs/records/C10-lingering-deployments.md`, `tests/unit/test_lingering_essence.gd`, `tests/unit/test_solo_opening_frontier.gd`, `tools/qualification/verify_c10_tether_lifetime_peers.py`, and two `dev/fixtures/c10_*.gd` files):
    - `CombatTether.activate` records `_resonance_visit = actor.realm_visit` only when `resonate` (`_resonance_enabled and lingering == 5`) is enabled at commitment; `CombatTether.due_through` attaches `Expiry` on `NATURAL_EXPIRY`; `CombatTether.settle` stages the expiry via `CombatKernel.stage_tether_expiry` (`delivery_part == 0`, distinct from ordinary pulse parts) before finishing delivery.
    - `CombatKernel._resonate_tethers` runs in the natural-expiry phase **after** ordinary waves settle, checks live caster (`same life`, `same realm`, `same realm_visit`), resolves current live/anchored endpoints against post-wave `group.geometry` and cover (`CombatTether.trace_pulse`), deduplicates compound shapes per `target.id`, applies `_outer_edge_action` (125% ties-to-even) only when outside `_interior`, and emits a clean `CombatBurn.FINAL_RESONANCE` action with zero `resonant_interval` and zero weapon Echo qualification.
    - Opening recipe `17` enables `tether_resonance` for fresh solo and private-room runs while preserving recipes `10–16` unchanged; `OWNER-T04` provisional rule recorded in `docs/GDS.md`.
- **Clean-archive GUT and independent adversarial verification (`r287-gut/gut.xml`, `r287-gut/test_adv_r287.xml`, job `d7b2c27d`):**
  - Exported a fresh `git archive` of `9bb7983756c713b928a5215a17ceb16704b5aaec`, ran cold SQLite bootstrap + `--import`, and passed **`872/872` GUT tests (`0` failures, `0` errors)**.
  - Passed **`4/4` independent adversarial tests (`0` failures, `0` errors)**:
    1. Compound multi-shape Outer Edge deduplication & same-tick evasion: compound target with shape 0 in interior and shape 1 in outer edge received interior damage (`6.977778`) exactly once; pure outer-edge target received exact ties-to-even `8.722222`; target moved out at tick `158` received `0`.
    2. Combined rank-5 `Arcane Tether` + rank-5 `Lingering Essence` + rank-5 `Echo Strike`: target eliminated by an ordinary hit on exact tick `158` was skipped by Final Resonance, and ticks `159..210` produced zero weapon Echoes (`_pending_echoes.is_empty()`) and zero extra Resonant Current hits.
    3. Anchored single-enemy endpoint fires Final Resonance cleanly, while an out-of-reach endpoint (`x = 240`) at tick `158` suppresses cleanly with `0` hits and `_fault == &""`.
    4. `OPENING_VERSION == 17` and direct `stage_tether_expiry` tamper guards reject unknown keys, mismatched realms, `now == committed_at`, and duplicate staging.
- **Independent native Windows verification (`r287-native`, job `fde21475`):**
  - Clean stock Player boot (`flavor=player has_dev_fixtures=false has_gut=false has_mcp_runtime=false has_tests=false`, byte-identical to writer `player.log`).
  - All **`16` authenticated native peer runs** (`8` case pairs across `host`/`guest` casters × `fifth`/`fifth-screened`/`fifth-legacy`/`fifth-late` × headless/rendered) matched identically: clear `fifth` dealt exact `6.977778` Final Resonance at tick `158` (`120→113.022222`) on both targets, while `fifth-screened`, `fifth-legacy`, and `fifth-late` retained `120` HP.
  - Visually inspected `rendered-guest-fifth/tether-lifetime-158.png` (byte-identical to writer capture: dual golden concentric Final Resonance rings), `rendered-guest-fifth-screened/tether-lifetime-158.png` (byte-identical: zero rings under dynamic cover), and `rendered-host-fifth/tether-lifetime-158.png` (dual golden rings for host caster).

<a id="reviewer-evidence-and-storage-reconciliation"></a>

## Reviewer evidence and Storage-01 reconciliation

### Retained reviewer evidence SHA-256 index (`.qa-evidence/REVIEW-2026-12-10-antigravity-2/`)

| Artifact relative to `.qa-evidence/REVIEW-2026-12-10-antigravity-2/` | SHA-256 |
|---|---|
| `queue-integrity-all6.json` | `24af26b8901f65e17f2cc940faddb088af84a55c8f8efb41703b3f7bd61e2d00` |
| `r288-career/summary.json` | `a29a25d891dabd7bcf087cf0bd0d5a2662eafb810a5a94f0a6a7f50239149098` |
| `r288-career/host-rendered/purchase/owned.png` | `3d96f9dfa707235c07b38cc8aafdbe5eaa5aeb221dd702522820fddb8d5f119b` |
| `r288-career/guest-rendered/purchase/insufficient.png` | `2c06350733b45544bca5d861ffcda9f5483f208c6f6c54de8dd9a620539950d7` |
| `r288-career/guest-rendered/learn/extended-bleed.png` | `898428bbdb21133adc967bbb27d790a391549aca4a3d15146e6cfd30af95f68b` |
| `r290-split/summary.json` | `13977e7f2acec7fd04e489ef12e04d1e6551daacfa74e137da6d584c24371144` |
| `r290-split/rendered/host/collapse.png` | `ff4d4a4773834af933439dedb214cddaa6bab3c1d177c5dc85aa9ede26226e33` |
| `r290-split/rendered/guest/collapse.png` | `d508ca63b5ce5cde2f16ed4d667115f3e37384c1f27571371b7aea261e78b0eb` |
| `r285-gut/gut.xml` | `581a36e68b5f112bc2090a206f04050bc619bab0bcb9555f1114e6924711865b` |
| `r285-gut/test_adv_r285.xml` | `8e6dd3d0c172c151254338a7a1e04fdc66912b89935180eacb8787ab9bed41ce` |
| `r285-native/summary.json` | `805b0a9b23aeb7ac4bde2ce81531fb1b75781a71e7c9da737f05ae666915d102` |
| `r285-native/rendered/unravelling-warning.png` | `07d2e867d7c28a783c6b587cfcf5769a62dab885137f5bfb87856b8aabe98d1d` |
| `r285-native/rendered/unravelling-arrival.png` | `e7be687bfd297410a597387215d1db46aebaf287618350fdf6a0c45b9b648f63` |
| `r285-native/rendered/erasure-warning.png` | `3c0f060e7bbc9fce564f8d9f444802aff5d46db448352199a9a82714a85fe8c3` |
| `r285-native/rendered/erasure-arrival.png` | `5be8e6cd2479a04fab1a2341ecf3a2196b8f9e73df374cebfe0112df14c712fe` |
| `r287-gut/gut.xml` | `a73b77ca48816803f2079661376fede939dcb599a61cf777ea87c91d03bde23a` |
| `r287-gut/test_adv_r287.xml` | `0f065660423c675b4ead54860df4e50882b6c488cfd56d89f46a5d6ec70c29ff` |
| `r287-native/player.log` | `150bd02025bc1b327f915c5215b6091ba953106ccfadee74008d89162364a3ff` |
| `r287-native/peers/matrix.json` | `8dbed46e6c5e4df21a673dab3d53823e5504cb2f1df65297212cf16b2ace2003` |
| `r287-native/peers/rendered-guest-fifth/tether-lifetime-158.png` | `2f5cb9eadebc8cdcacb1263dcd2c208014ccbf72700a03730928f7cd05ec8b49` |
| `r287-native/peers/rendered-guest-fifth-screened/tether-lifetime-158.png` | `206a7c28cb7c8117a95ad734e09a216bda950d1d71b49c5317e44e4043178199` |
| `r287-native/peers/rendered-host-fifth/tether-lifetime-158.png` | `e35a229eca32a2b41de3dd06ca79ac454149c6ebd07a148711c18d9f58d7993d` |
| `r281-gut/gut.xml` | `056256adaee45cefaebb134b12b11a6d60972cca47f9ab847f9895a407ae7bc8` |
| `r281-gut/test_adv_r281.xml` | `bb86b700349f1dd534891493a3b9f52a35bd78b112b250b19ee3d8dfcf90cf64` |
| `r281-at/return-cutoff.json` | `b3feceb8c2cfd5b044662dfe7a73c72202464a8d74e49610fb88654740220d73` |
| `r281-at/alice-guest-cold-resumed.png` | `333f52947d86dc62b0fcd65acec43578fb08ad916fab48ffa67b0a224ddda106` |
| `r281-at/bob-guest-cold-resumed.png` | `5b416fca0abc09babf775e5a96391661a76d4eb540a1ce1934d28cb2f05f240b` |
| `r281-after/return-cutoff.json` | `2e0f3d59144ea14b6c6f7402e8781f215f102d81cf9e7472c22a524d44eabe0a` |
| `r281-after/alice-guest-interrupted.png` | `63e297917773ed45bea7c1a295578d77d11629d6499d9684858eef9c0ff0f944` |
| `r281-after/bob-guest-interrupted.png` | `5f5a5c98dea30d07a0d0332559072811f89fcf753c95367c06a359dbbb674980` |

### Storage-01 reviewer jobs

| Job ID | Task | State | Notes |
|---|---|---|---|
| `d9f94e4f24284232902a36ba2cb6d1f8` | `REVIEW-2026-12-10-R288` | `complete` | Retained (`required-evidence`: `4/4` native `R288` career arms) |
| `f01becabf9c84a63904e3c3b5af79f61` | `REVIEW-2026-12-10-R290` | `complete` | Retained (`required-evidence`: `R290` headless & rendered split-realm Collapse) |
| `cc3c96e91c634a9eb7a18b70c4cf1498` | `REVIEW-2026-12-10-R285-GUT` | `failed` | Clean-archive `873/873` GUT passed (`0` failures); reviewer adversarial helper placed attacker in `silent_garden` instead of `overworld`; superseded by `eff2e227` |
| `34291c2d29474eb98d7867e4ea176a87` | `REVIEW-2026-12-10-R285-ADV` | `failed` | Reviewer helper used already-closed tick `50,300` for kill; superseded by `eff2e227` |
| `02d8aaec930946f28b65808f00f6be3a` | `REVIEW-2026-12-10-R285-ADV2` | `failed` | Reviewer helper still used closed tick `50,300` before fix to `50,301`; superseded by `eff2e227` |
| `eff2e227ea514dc1852c4257d14dbab8` | `REVIEW-2026-12-10-R285-ADV3` | `complete` | Retained (`required-evidence`: `4/4` independent `R285` adversarial tests) |
| `13167337e1644fb097e3f5fccc40f522` | `REVIEW-2026-12-10-R285-NATIVE` | `failed` | Reviewer passed relative output path to `verify_hunter_arrivals.py`; superseded by `761743d5` |
| `761743d5785a4deba4a3d52d569d672d` | `REVIEW-2026-12-10-R285-NATIVE2` | `complete` | Retained (`required-evidence`: `R285` Player boot + headless/rendered native witness) |
| `57247801093f4e66a169e1ea398da40d` | `REVIEW-2026-12-10-R287-GUT` | `failed` | Clean-archive `872/872` GUT passed (`0` failures); reviewer script called `fault()` instead of field `_fault`; superseded by `d7b2c27d` |
| `d7b2c27da02c44a1a151580c37170926` | `REVIEW-2026-12-10-R287-ADV` | `complete` | Retained (`required-evidence`: `4/4` independent `R287` adversarial tests) |
| `fde2147578fb4843849159558a0ebee3` | `REVIEW-2026-12-10-R287-NATIVE` | `complete` | Retained (`required-evidence`: `R287` Player boot + 16 authenticated native peer runs) |
| `5e27bb18112a4f71a1d20d6033fa7ef6` | `REVIEW-2026-12-10-R281-GUT` | `failed` | Clean-archive `870/870` GUT passed (`0` failures); reviewer script used `assert_le` instead of `assert_lte`; superseded by `101d6f4d` |
| `101d6f4de5f74fa9b4a94a1543f3686e` | `REVIEW-2026-12-10-R281-ADV` | `complete` | Retained (`required-evidence`: `4/4` independent `R281` adversarial tests) |
| `6ed6d2a2e5dc4ad7b81a917644027c14` | `REVIEW-2026-12-10-R281-AT` | `complete` | Retained (`required-evidence`: `R281` native `at` `180,000 ms` both roles) |
| `8a066a7cd28b45c8b45adc5680909680` | `REVIEW-2026-12-10-R281-AFTER` | `complete` | Retained (`required-evidence`: `R281` native `after` `180,001 ms` both roles) |

All active reviewer jobs closed cleanly (`0` active reservations; `D:\` free `50.44 GiB` / margin `52.01 GB`, `C:\` free `26.02 GiB` / margin `24.71 GB`).
