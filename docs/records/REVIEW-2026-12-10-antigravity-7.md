# Independent Review — 2026-12-10 (Antigravity / Gemini, Batch 7 — WP27 R297)

- **Reviewer:** Antigravity / Gemini (independent non-writing reviewer)
- **Writer:** Codex
- **Date:** 2026-12-10
- **Reviewed candidate:** `a6148e6c74d075bb40e3015718dfbe939d2908ca..d638e46cd69f1e76340a4910efdabf70758c7f92` (tree `58aea75881f2a17b501d7d18102e56ba185578f6`, `work/r297-wp27-reviewed-endurance`)
- **Authoritative evidence root:** `.qa-evidence/REVIEW-2026-12-10-antigravity-7/`
- **Governing contracts:** [WP27 acceptance card](../IMPLEMENTATION_PLAN.md#wp27) · [QA52](../QAS.md#qas-scenarios) · [Pilot contract](../TDS.md#tds-pilot) · [R297 handoff](WP27.md#r297-recipe-17-endurance-pilot-correction)

## Summary of Dispositions

| Review scope | Candidate | Verdict | Notes |
|---|---|---|---|
| **WP27 `R297`** (Fractional HP observation & recipe 17 ordinary endurance) | `a6148e6c74d075bb40e3015718dfbe939d2908ca..d638e46cd69f1e76340a4910efdabf70758c7f92` (tree `58aea75881f2a17b501d7d18102e56ba185578f6`) | **APPROVED FOR INTEGRATION** | Dev + `tools/pilot` only (`0` non-`dev/`/non-`tools/pilot/` diff vs verified `R295`, `5/5` `R286` files byte-identical at base). Verified `19/19` writer SHA-256 hashes, `4/4` stamped Dev binaries, strict visible-only policy boundary, clean-archive fractional observation + `24/24` extended adversarial policy checks (`83730e3a`), independent native Windows `smoke` (`fdadc52e`, recipe `17`, `4,500` ticks), and full real-time 30-minute `long` (`4106869d`, fresh seed `993432554598310993`, `105,304` ticks in `1,766.04 s`, all 3 Collapse tiers, late gateway `104,704`, `600`-tick prep complete `105,304`, matching cold read `clear: true, currency: 60, generation: 16`, 5 decisive `1280×720` PNGs visually verified). |

<a id="wp27-r297-disposition"></a>

## WP27 `R297` — Fractional HP Observation and Recipe 17 Ordinary Endurance

**Disposition: APPROVED FOR INTEGRATION (`a6148e6c..d638e46c`).**

### 1. Diff, Provenance, and Observation Boundary Audit

- Verified exact commit `d638e46cd69f1e76340a4910efdabf70758c7f92` matches tree `58aea75881f2a17b501d7d18102e56ba185578f6`.
- Verified `a6148e6c..d638e46c` changes only **`2` files**: `dev/fixtures/wp27_ordinary_endurance.gd` (replacing `int(view.player.hp.native_at_scale(0))` with `view.player.hp.native_at_scale(Quantity.ORDINARY_SCALE)` for `hp` and `maximum`) and `tools/pilot/wp27_endurance_policy.py` (adding `MAX_HEALTH_COUNTS = 1_000_000_000_000` and passing it only to `integers(view["health"], 2, MAX_HEALTH_COUNTS)`).
- Verified `b1f0820c` (`R295`) `.. d638e46c` has **zero** changes outside `dev/`, `tools/pilot/`, and `docs/` (production runtime, GUT, and Windows Player inputs remain byte-identical to verified `R295`/`da703204`). Verified all **`5/5`** independently approved `R286` files match `a6148e6c` byte-for-byte.
- Audited `tools/pilot/wp27_endurance_policy.py` in full: `FIELDS` is unchanged (no hidden or authoritative fields cross the policy boundary), positional fields retain the original `1_000_000` limit, and both health consumers (`health * 4 < maximum * 3` cautious threshold and `health < self.last_health` damage trigger) are strictly scale-invariant with zero unscaled HP constants.
- Verified **`19/19`** cited writer SHA-256 digests under `.qa-evidence/R297/` (`0` mismatches) and all **`4/4`** stamped Windows Dev binaries under `%LOCALAPPDATA%\AGIP-QA\R297\endurance-dev-d638e46c` against `build-stamp.json` (plus verified `git archive d638e46c -- tools/pilot/wp27_endurance_policy.py` matches `policy_sha256` `3acdfdfd...` byte-for-byte).

### 2. Independent Verification Executed

1. **Clean-archive fractional observation + extended adversarial policy boundary check (Storage job `83730e3a4373432397808a574706e062`, `complete`):**
   - Extracted exact `git archive d638e46cd69f1e76340a4910efdabf70758c7f92` into fresh reviewer scratch, ran cold SQLite bootstrap + `--import`, confirmed staged `wp27_endurance_policy.py` matched `policy_sha256` (`3acdfdfd...`).
   - Passed `fractional_observation.gd` (`[100000000, 100000000]`, `[99999999, 100000000]`, `[94799981, 100000000]`), `verify_fractional_policy_boundary.py`, and **`24/24`** extended independent adversarial checks:
     - Schema/type rejections: negative HP, zero/negative max, `MAX_HEALTH_COUNTS + 1`, `bool`, `float`, `None`, wrong arity, extra hidden field `"seed"`.
     - Positional limit preservation: `1_000_001` rejected across `cell`, `player`, `foes`, `warnings`, and `gate` (not widened to `10^12`).
     - Behavioral sensitivity: a single `0.000001` HP drop (`100_000_000 -> 99_999_999`) immediately marks the cell risky (`risk_until == 251`), exact `75_000_000` vs `74_999_999` cautious threshold preserved, and `Pilot.decide()` raises `ValueError` on `null` health.
2. **Independent native Windows `smoke` on stamped recipe 17 build (Storage job `fdadc52e212d4ad28e5322ee6a329ff9`, `complete`):**
   - Fresh generated recipe `17` seed `-4961117782119094455`, Bow selected through visible menu, `4,500` sequential ticks in `77.23 s` (`79.88 s` wall), `4` cells, `131` inputs, `HP 100 / Barrier 8`, `currency: 6`, `generation: 3`, `passed: true`, `returned: true`; visually verified `r297-smoke/at-0060.png`.
3. **Independent native Windows full real-time `long` recipe 17 endurance run (Storage job `4106869dd74546d0b7864058eecb6e1b`, `complete`):**
   - Fresh generated recipe `17` seed `993432554598310993`, Bow selected through visible menu, **`105,304` sequential closed ticks in `1,766.04 s` (`1,769.03 s` wall)**, `13` cells traversed, `486` visible inputs, `HP 100 / Barrier 30` across all three Collapse tier boundaries:
     - Tick `90,000` (`25:00`, `Collapse tier 1 · Next 2:00`, `Common currency 54`, final gateway map disclosed)
     - Tick `97,200` (`27:00`, `Collapse tier 2 · Next 2:00`, `Common currency 60`)
     - Tick `104,400` (`29:00`, `Collapse tier 3 · Next 2:00`, `Common currency 60`, positioned on gateway ring)
   - Late gateway entry at tick `104,704` (`29:05`, `epoch 2`, `unfinished_canvas`, `Final arena · Preparing for 10 s`); all `600` arena preparation ticks completed at tick `105,304` (`29:15`, `Final arena · Preparation complete`).
   - Ordinary return settled the profile (`currency: 60`, `generation: 16`), matching separate cold process read (`WP27_ENDURANCE_COLD {"clear":true,"currency":60,"generation":16,"profile":"player"}`).
   - Visually inspected all 5 decisive `1280×720` captures (`at-1500.png`, `at-1620.png`, `at-1740.png`, `late-arena.png`, `arena-ready.png`): clean HUD, accurate Collapse tier banners, disclosed gateway map, and clean preparation transition.

### 3. Independent Evidence Digests (`.qa-evidence/REVIEW-2026-12-10-antigravity-7/`)

| Artifact | SHA-256 |
|---|---|
| `r297-integrity.json` | `0984e870d4457dff8b78c67c772bef84bcc97162b03f7b210c30e2983ddae9a4` |
| `fractional-control/fractional-control-summary.json` | `fcef96938081d2f03779836a3431f62c12d26ef0f48fae9e8bc4b1945f28b1e5` |
| `fractional-control/fractional-observation.log` | `ee9ceeea92c076b629ff89608834753e2439c8bbcd0a7376be57eefbcb21e4db` |
| `fractional-control/wp27_endurance_policy.py` | `3acdfdfd3bbdd373fc31602495bbfe99eddb565a89639cd714227522dfb0bbfd` |
| `r297-smoke/summary.json` | `9e01ee06a3b44e7d248b95c26b9d760c03b2d8f03ea0e9d21c807655912509dc` |
| `r297-smoke/at-0060.png` | `ef80e9e2a7fc32cffb68af5daa2ec48ca9a1c3e4bc7aeb312d4a78d7f8cdfa53` |
| `r297-long/summary.json` | `cd3b8c793e519190b167d33a95e2726fa2a05921ee462be7c82cfc3ab01360b4` |
| `r297-long/timeline.jsonl` | `e757188148442180eeaec37979a9ab8c284311fdba74caf63fa800bce24a9f12` |
| `r297-long/cold.log` | `7aee32e6238cfa011cde68dae430d59aee8afc3f7ddb3835156b62443d1843e1` |
| `r297-long/at-1500.png` | `e3be6eb35de30c27695255ac9b708af1ddf809ea6f35524346d06c2af4940724` |
| `r297-long/at-1620.png` | `2cabe1149c02acfbf03762f32daca79f018d4eb1058dbe2ea01ac09b220e2f5f` |
| `r297-long/at-1740.png` | `fe0795b9bda0dde7ae591f7ce2df8cf0f42b395d2ebd710f5b247c550afb3d97` |
| `r297-long/late-arena.png` | `2cd7a4410cfe8017988f4815b181fc8c3586ba470486c053d8729e96f16961a6` |
| `r297-long/arena-ready.png` | `b1dbd9e247a918fb284cd05b38a3fc3359e30529ac8f23af31d9b2325ff53c5b` |
