# A term for exposure in the cover score: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `4860348d` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** A design, not code, for a term in the cover score that prices what a candidate place is open to: every enemy the soldier and his squad can place, and how wide an arc the place screens against what is not known; priced for the finalists only, behind the dev switch for cover. Asked for: the quantities and how they are computed, the arc, how it enters the comparison, where it lives, failure modes, tests and benchmark measures, stages, open questions. The same brief as [Codex's design](exposure_term_codex.md).

---

## Design proposal: a term for exposure in the cover score

Base read: `master` @ `4860348d`. Read-only design; no project files changed, nothing run.

## Summary of what code reading established

Before the design, six facts established directly from `master`:

1. **`bcombat_dev_cover` does not yet exist on `master`.** [config.sqf](../../../addons/main/config.sqf#L961-L969) registers no dev feature (`// None at present`), and [test_settings_init.sqf](../../../tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf#L119-L129) asserts `87` settings and `_dev == []`. The switch `bcombat_dev_cover` was agreed in [blind_hold_return.md](../../../docs/plans/blind_hold_return.md#L110) and currently lives on unmerged branches ([workplan.md](../../../docs/workpad/workplan.md#L693)).
2. **The term name `"exposure"` is already taken.** [cover.sqf](../../../addons/main/lib/cover.sqf#L316-L332) already uses `"exposure"` in `bcombat_fnc_cover_terms` for the `> 14 m` incoming-travel surcharge (`-1.5` per metre past 14 m). The new terms must use distinct names so existing term-sum tests and decision-log readers stay clean.
3. **Finalist scoring today assumes every late term is a non-negative bonus.** `bcombat_fnc_cover_evaluate` ([cover.sqf](../../../addons/main/lib/cover.sqf#L1129-L1255)) bounds candidates with `path >= 0` and `engage >= 0`, stops at four candidates per budget, and lets unmeasured candidates keep `0`. A plain negative penalty priced only on the first four finalists would let unmeasured finalist #5 keep `0` and falsely beat penalized finalists #1–4.
4. **`Stay` dominance and the 1 s protected cache skip collection completely.** `bcombat_fnc_cover_choose` ([utility.sqf](../../../addons/main/lib/utility.sqf#L482-L488)) skips `bcombat_fnc_cover_pool` whenever `Stay` (`65` low, `75` full) meets `bcombat_fnc_cover_move_bound` (`63` in evade at drive `0`, up to `74` in fight at drive `1`). `bcombat_fnc_evasive_cover` ([suppression.sqf](../../../addons/main/lib/suppression.sqf#L176-L188)) caches `Stay`/`Continue` for 1 s against one `close_cover_probe` ray toward the single primary threat.
5. **Same-object reduction happens before finalists exist.** `bcombat_fnc_cover_eval_outdoor` ([cover.sqf](../../../addons/main/lib/cover.sqf#L828-L843)) discards all but the single highest cheap-score slot per object. For a wall approached near its end, that winner can be the exposed end slot (`_endMargin = 0.55 m` on `< 5 m` walls, or `_endASL` at [cover.sqf](../../../addons/main/lib/cover.sqf#L677-L682)). By contrast, `bcombat_fnc_cover_collect` already passes two slots per house (`full` and `_bestLow`, [cover.sqf](../../../addons/main/lib/cover.sqf#L1042-L1045)).
6. **Voluntary positioning uses a separate scale.** `bcombat_fnc_position_moves` ([position.sqf](../../../addons/main/lib/position.sqf#L131-L214)) calls `cover_collect` in raw-slot mode (`_slots = []`), bypasses `cover_score` and `cover_evaluate`, and scores on a 24 s engagement scale in `bcombat_fnc_position_value` ([position.sqf](../../../addons/main/lib/position.sqf#L35-L52)).

---

## Where I depart from the framing

1. **An outer building corner does not screen a wide arc; a wide face, an inner corner, or a room does.** Standing `0.35–0.55 m` inside the outer corner of a rectangular house (`0.85–1.3 m` behind the face) leaves everything past `+15°..+33°` on the open side completely unscreened—almost identical to the end of a thin wall. A building outperforms a thin wall end when (a) the soldier sits deeper along a broad face (`1.5–4 m` from the edge, screening `±60°..±78°`), (b) two faces wrap around him (an inner L-corner, alcove, courtyard, or interior room, screening `225°–360°`), or (c) an oblique threat angle lets the building's side depth catch flank rays that pass a thin `0.25 m` wall. **What to build instead:** measure the actual horizontal arc screened by geometry around the candidate spot, never an object-class bonus for buildings.
2. **Express the finalist term as a pessimistic prior plus a non-negative shelter refund, not a raw negative penalty.** Subtracting a penalty from only four finalists allows unmeasured candidate #5 to win with `0` penalty. Mirroring `bcombat_fnc_cover_path_term` ([cover.sqf](../../../addons/main/lib/cover.sqf#L336-L341)), deduct the maximum exposure `M` up front in finalist evaluation (`exposurePrior = -M`) and refund non-negative shelter credits (`knownShelter` and `arcShelter`, summing to `[0, +M]`) only for measured finalists. Net change is still strictly in `[-M, 0]`, `terms` always sum to `score`, early pruning is exact, and an unmeasured candidate can never beat a measured finalist.
3. **Price `Stay` and `Continue` as well as cover destinations.** Leaving `Stay` unpriced leaves a flanked soldier glued to compromised cover (`75 >= 63`) because `Stay` dominates before `cover_collect` even runs. Checking `Stay` against known squad threats first lets a flanked holder move, while keeping zero-ray fast dominance when no other enemy is known.
4. **Separate cross-object finalist scoring (Stage 1–2) from same-object slot retention (Stage 2b) and voluntary positioning (Stage 3).** Because `cover_eval_outdoor` drops every wall's centre slot whenever an end slot is closer, pure finalist scoring fixes wall-end vs building/other-wall choices first, and only fixes end-of-wall vs middle-of-same-wall if elongated walls also keep their centre slot into finalists.

---

## 1. What exposure is, precisely

Exposure at a candidate spot has two independent parts, both measured in `bcombat_fnc_cover_score` points and both strictly non-positive in net effect (zero for a fully screened spot, negative when open):

$$\text{Net exposure} = E_{\text{known}} + E_{\text{arc}} \in [-(W_{\text{known}} + W_{\text{arc}}),\ 0]$$

with proposed defaults $W_{\text{known}} = 18$ points and $W_{\text{arc}} = 10$ points (total cap $28$ points).

### 1.1 Known-threat exposure ($E_{\text{known}}$)

**What it measures:** Expected ballistic exposure at the candidate spot to every *other* living enemy that the soldier or his living local squadmates can place.

**Engine reads and commands (in a new helper `bcombat_fnc_squad_threats`):**

| Step | Command / helper | What is verified vs unverified |
| --- | --- | --- |
| Local living squadmates | `units group _unit` filtered by `local _x && { alive _x }` | Verified: `targetsQuery` retains dead squadmates' sight dates ([workplan.md](../../../docs/workpad/workplan.md#L538)), and `targetKnowledge` on a non-owner machine returns a different record ([holds_and_places.md](../../../docs/research/holds_and_places.md#L214)). |
| Known enemy list | `_unit targets [true, 0]` | Verified for infantry: lists group-known enemies and never unknown ones; retains 360 s-expired entries with both flags false ([holds_and_places.md](../../../docs/research/holds_and_places.md#L201-L210)). **Unverified:** whether the distance parameter in `targets [true, R]` filters by true or perceived distance, and exact `targetKnowledge` side/height for occupied or bailed-out vehicles (verify in Probe 1). Passing `0` avoids any true-distance leak; range filtering uses perceived `posASL`. |
| Per-enemy squad read | `_member targetKnowledge _e` | Verified: returns `[groupKnows, unitKnows, lastSeen, lastEndangered, side, error, posASL, ignored]`. Arma shares `posASL` and `error` across the group within 0.1 s, never shares `lastSeen`, and never ages `error` ([holds_and_places.md](../../../docs/research/holds_and_places.md#L194-L212); [engine_knowledge.md](../../../docs/research/engine_knowledge.md#L53-L119)). |
| Hostility & ignore gates | `alive _e`, `!captive _e`, `bcombat_fnc_is_enemy`, `!(_raw select 7)`, `(_raw select 0) \|\| (_raw select 1)`, perceived side `(_raw select 4)` hostile (`!= sideUnknown` and `getFriend < 0.6`) | `ignoreTarget` flag at index 7 verified in [predicates.sqf](../../../addons/main/lib/predicates.sqf#L261-L266). Note: checking `alive _e` matches existing `bcombat_fnc_perceived_contact` ([geometry.sqf](../../../addons/main/lib/geometry.sqf#L103)) and avoids scoring corpses; strictly speaking it reads ground-truth life for an out-of-view enemy (noted in Open Questions). |
| Perceived anchor | `bcombat_fnc_anchor_from_knowledge` ([geometry.sqf](../../../addons/main/lib/geometry.sqf#L84-L99)) | Rejects `age > 60`, empty/zero `posASL`, and coarse bearings (`error >= 15` unless `error < 75 && dist >= 25 && error/dist < 0.45`). Clamps `Z` to `max(posZ, getTerrainHeightASL + 1.5)`. |
| Primary threat exclusion | Exclude `_contact` when `_source == "knowledge"`. When `_source == "bearing"`, exclude threats within `12°` azimuth of `_threatASL`. | Avoids double-counting the primary threat already tested in `cover_collect` without reading `_shooter` identity on a fire-bearing solve. |
| Occlusion test | `bcombat_fnc_is_hard_occluded` ([geometry.sqf](../../../addons/main/lib/geometry.sqf#L341-L373)): `lineIntersectsSurfaces [_probeASL, _threatASL, _unit, _tObj, true, 4, "FIRE", "NONE"]`, skipping `CAManBase` and `\bush\`, plus `terrainIntersectASL` | Uses full line to `_tASL` (not `close_cover_probe` `<= 3 m`), so houses or hills 25 m away genuinely count as screening a known enemy behind them. |

**Squad clock and dating rule (same rule as blind hold):**
- Across all local living members of `group _unit`, take the newest positive personal sighting `_bestSeen = max(lastSeen)` (requiring `lastSeen > 0 && lastSeen <= time`) and the newest positive `_bestDanger = max(lastEndangered)`.
- Take `posASL` and `error` from the member holding `_bestSeen` (falling back to `_unit`'s record if danger-only).
- **Undated reports (`_bestSeen <= 0 && _bestDanger <= 0`) are dropped.** Because `error` never ages and flags last 360 s, an undated report (dead spotter or scripted `reveal` with no sighting) cannot be distinguished from a five-minute-old ghost.
- If `_bestSeen > 0`: `sightAge = (time - _bestSeen) max 0`, valid while `sightAge < 45` s.
- If `_bestSeen <= 0 && _bestDanger > 0` (endangered without sight): `dangerAge = (time - _bestDanger) max 0`, valid while `dangerAge < 20` s, at half weight (`0.5×`).
- **Why heard shots within ~50 m stay safe:** A heard shot sets `lastSeen` without sight, with `error ~ 35–55 m` ([holds_and_places.md](../../../docs/research/holds_and_places.md#L204)). At `<= 50 m`, `error / dist >= 0.70 >= 0.45`, so `anchor_from_knowledge` rejects it automatically as too vague for a ray. If a closer/sharper heard fix does pass `< 0.45`, `f_err` below discounts it to `0.40–0.65×`.

**How distance, age, and error radius enter each threat's weight $w_i \in (0, 1]$:**

1. **Range ($d_i = \text{unitASL distance2D } \text{threatASL}_i$, capped at $350\text{ m}$):**
   $$f_{\text{dist}}(d) = 1 - 0.75 \cdot \text{ramp}(d,\ 120,\ 350) \in [0.25,\ 1.0]$$
   Close flankers (`<= 120 m`) carry full weight (`1.0`); distant flankers fade to `0.25` at `350 m` and drop beyond `350 m`.
2. **Age ($a_i$, in seconds):**
   $$f_{\text{age}}(a) = 1 - \text{ramp}(a,\ 10,\ 45) \in [0,\ 1.0]$$
   Because Arma retests sight beyond `50 m` only when `dt + 10 * moved >= 20` (`AGENTS.md` §4, [sight_retest.md](../../../docs/research/sight_retest.md)), a `"seen now"` timestamp (`a = 0`) can already be up to `20 s` stale. Holding weight flat at `1.0` for `0..10 s` and decaying linearly to `0` at `45 s` tolerates retest lag while discarding genuinely old positions—even when reported `error` is still `0.02` ([engine_knowledge.md](../../../docs/research/engine_knowledge.md#L106-L119)).
3. **Position error radius ($e_i$, in metres, converted to angular uncertainty $e_i / \max(d_i, 1)$):**
   $$f_{\text{err}}(e, d) = 1 - 0.6 \cdot \text{ramp}\!\left(\frac{e}{\max(d, 1)},\ 0.05,\ 0.45\right) \in [0.40,\ 1.0]$$
   Tight fixes (`<= ~3°`) keep `1.0`; noisy fixes near `anchor_from_knowledge`'s `0.45` (`~24°`) cutoff fall to `0.40`. Angular spread around a tight or loose bearing (whether from error or movement) is priced separately by $E_{\text{arc}}$ so we do not cast three rays per enemy.
4. **Threat weight and angular clustering:**
   $$w_i = [\text{0.5 if danger-only, else 1.0}] \cdot f_{\text{dist}}(d_i) \cdot f_{\text{age}}(a_i) \cdot f_{\text{err}}(e_i, d_i)$$
   Sort threats by $w_i$ descending. Merge any threat within `12°` azimuth and `5°` elevation of an already-kept representative into that cluster, boosting the cluster's weight by `+0.25` per extra enemy up to `min(1.5, w_rep + 0.25 * (n - 1))` while keeping the highest-elevation / closest representative point. Cap at **`4` threat clusters** per solve. This collapses an entire opposing 8-man squad into `1` ray instead of `8`.

**Combining exposed clusters (diminishing returns):**
Let $W_{\text{exp}} = \sum_{i \text{ not hard-occluded}} w_i$. Then:
$$E_{\text{known}} = -W_{\text{known}} \cdot \left(1 - 0.35^{W_{\text{exp}}}\right), \qquad W_{\text{known}} = 18$$

| Exposed threat sum $W_{\text{exp}}$ | Meaning | $E_{\text{known}}$ (pts) |
| --- | --- | ---: |
| `0.0` | Screened from all known squad threats | `0.0` |
| `0.5` | One stale (`~28 s`) or distant (`~260 m`) flanker | `-7.4` |
| `1.0` | One fresh close flanker (`<= 120 m, <= 10 s`) | `-11.7` |
| `1.5` | One clustered flanking squad (3+ men) | `-14.3` |
| `2.0` | Two fresh flankers on separate bearings | `-15.8` |
| `>= 4.0` | Surrounded (asymptotic cap) | `-> -18.0` |

### 1.2 Probe heights and postures (what the body can deliver)

A spot is probed at **one** height `h_shelter` matching the posture the soldier will actually hold there (no credit for a crouch if the mission locked him upright, and no false "open" behind a `0.88 m` sandbag wall):

| Candidate / constraint | `h_shelter` (m) | Why |
| --- | ---: | --- |
| Mission stance locked `UP` (or `contact` trigger while `STAND`) | `1.35` | Matches `cover_eval_outdoor` full height ([cover.sqf](../../../addons/main/lib/cover.sqf#L804)) and standing body height; soldier cannot kneel. |
| Mission stance locked `DOWN` (or prone `Stay`) | `0.30` | Matches prone `Stay` probe ([utility.sqf](../../../addons/main/lib/utility.sqf#L348)). |
| `Stay` / `Continue` | `_meta get "probeHeight"` clamped to `{0.30, 0.95, 1.35}` | Matches the exact height that qualified the held option ([utility.sqf](../../../addons/main/lib/utility.sqf#L342-L378)). |
| Building slot (`kind == 1`, unlocked stance) | `0.85` | Matches `building_position_eval` ([cover.sqf](../../../addons/main/lib/cover.sqf#L543)), below typical windowsills (**unverified** across all Altis house classes—see Probe 2). |
| Outdoor / defilade `"full"` cover (`height == "full"`, unlocked) | `0.95` | 89% of cover holds are kneeling ([holds_and_places.md](../../../docs/research/holds_and_places.md#L148)), kneeling muzzle is `0.82 m` and eye `1.05 m` ([movement.sqf](../../../addons/main/lib/movement.sqf#L11)). A `0.70 m` curb on the flank should not count as cover for a kneeling soldier behind a tall wall. |
| Outdoor / defilade `"low"` cover (`height == "low"`, unlocked) | `0.60` | Matches `cover_eval_outdoor` and `unit_in_cover` ([cover.sqf](../../../addons/main/lib/cover.sqf#L137), [L802](../../../addons/main/lib/cover.sqf#L802)). Behind a `0.88 m` sandbag wall (`Land_BagFence_Long_F`), probing at `0.95 m` would sail over the wall and falsely mark it 100% open. |

*Note on firing posture over low walls:* In Stages 1–2, `E_known` is tested at `h_shelter` (`0.60 m`), which prices the cover while ducked. Testing a second ray at the standing `engage` height (`1.35 m`) is deferred to Stage 3c so low cover does not pay double ray cost up front.

---

## 2. The arc (screening against the unknown)

### 2.1 Directions that matter and why

When `_hasAnchor` is true, the threat bearing $\theta_0$ (from `_candASL` to `_threatASL`) defines the contact axis—even in a flank or rear ambush where the squad's movement heading points elsewhere. Directly behind the soldier (`180°`) is ordinarily his own squad's rear; if a known enemy actually sits behind him, $E_{\text{known}}$ catches that enemy directly at full weight.

Cast **6 short rays** around $\theta_0$ (skipping `0°`, which `cover_collect` already verified for hard cover):

| Ray offset from $\theta_0$ | Weight | What this sector represents |
| --- | ---: | --- |
| `±25°` (2 rays) | `0.25` each (`0.50`) | Same enemy squad's line spread (`20–40 m` at `60–100 m` is `±15°..±25°`) plus bearing/sighting error. Thin poles, `_endASL` slots, and tight corner-aim seats (`0.35 m` inside edge) fail here. |
| `±55°` (2 rays) | `0.17` each (`0.34`) | Adjacent enemy squads (`45–90 m` lateral at `80–120 m`) and flanking movement. Ordinary wall ends (`0.55 m` margin) fail on the open side here; wall middles and wide faces block both. |
| `±90°` (2 rays) | `0.08` each (`0.16`) | Broad flank / enfilade. Flat straight walls fail here; inner L-corners, courtyards, alleys, and rooms block one or both. Modest weight so soldiers do not abandon good flat walls to chase distant alcoves. |

Weights sum to `1.00`. Let $u_{\text{arc}} \in [0, 1]$ be the sum of weights of the **unblocked** rays. Then:
$$E_{\text{arc}} = -W_{\text{arc}} \cdot u_{\text{arc}}, \qquad W_{\text{arc}} = 10$$

**When `_hasAnchor` is false** (rare: explicit request or unplaced fire with no usable bearing): cast **6 evenly spaced rays** every `60°` (`0°, 60°, 120°, 180°, 240°, 300°`, weight `1/6` each) so enclosed spots still beat exposed poles without inventing a fake threat axis.

### 2.2 Ray length and robustness on real maps

Each ray runs outward from `_probeASL = _candASL vectorAdd [0, 0, h_shelter]` for **`L_arc = 8 m`** using `bcombat_fnc_is_hard_occluded` (`"FIRE"` LOD, `maxResults = 4`, plus `terrainIntersectASL`):

- **Why `8 m`:** Short enough that open streets and fields stay open (a house `25 m` across a road does not falsely credit a narrow pole in the street), yet long enough to hit interior room walls (`3–7 m` wide), nearby courtyard walls (`5–6 m`), and `close_cover_probe` walls up to `3 m` away.
- **Slopes (crucial fix):** A flat horizontal `8 m` ray on a `15°` uphill slope dives `1.5 m` underground and falsely marks an open hillside as 100% screened. Set each ray endpoint's elevation to:
  $$z_{\text{end}} = \max\!\left(z_{\text{probe}},\ \text{getTerrainHeightASL}([x_{\text{end}}, y_{\text{end}}]) + h_{\text{shelter}}\right)$$
  - *Uniform uphill slope:* ray runs parallel to the slope at `+h_shelter` above ground → stays **open**.
  - *True reverse-slope defilade (convex crest):* chord cuts through the hill crest → `terrainIntersectASL` returns **screened**.
  - *Downhill slope or upper building floor:* `z_probe` wins, keeping the ray horizontal → walls right beside the spot block; open drop-off stays **open**.
  - (**Unverified** on real Altis slopes and rocky ridges; verify in Probe 2.)
- **Bushes and soldiers:** `bcombat_fnc_hard_occlusion_hit` ([geometry.sqf](../../../addons/main/lib/geometry.sqf#L354-L359)) already filters out `\bush\` models and `CAManBase`, so foliage and squadmates never earn hard-cover arc credit.
- **Wire fences and slats:** Wire/chainlink fences (`Land_Net_Fence_4m_F`) have no blocking `FIRE` mesh and pass rays through cleanly ([bench_corner.sqf](../../../tools/test_harness/bcombat_test.VR/bench/bench_corner.sqf#L5)). Slatted wooden fences can block an isolated ray on a post/slat (`0.08–0.17` = `0.8–1.7` pts noise at most).
- **Walls with gaps / broken walls:** A man-sized gap (`1–2 m`) at `1–2 m` standoff spans `30°–50°` and lets one or more rays through cleanly.
- **Windows and doorways:** At `h_shelter = 0.85 m` inside a house, masonry below a standard windowsill blocks while open full-height doorways and open balconies let rays pass through (**unverified** across all Altis house classes; verify in Probe 2).

### 2.3 What the 6-ray fan outputs on common shapes (standoff `0.85 m`)

| Cover geometry | Blocked rays | Open fraction $u_{\text{arc}}$ | $E_{\text{arc}}$ (pts) |
| --- | --- | ---: | ---: |
| Thin tree (`0.35 m` wide) or `_endASL` short wall end (`0.26 m`) | 0 / 6 | `1.00` | `-10.0` |
| Corner-aim edge (`0.35 m` inside edge, `1.3 m` standoff) | `-25°, -55°` | `0.58` | `-5.8` |
| Short wall end (`0.55 m` inside edge, `4 m` wall) | `-25°, -55°, +25°` | `0.33` | `-3.3` |
| Middle of `8 m` wall, wide building face (`1.5 m+` inside), or centre of `2.9 m` sandbag wall (`h = 0.60 m`) | `±25°, ±55°` | `0.16` | `-1.6` |
| Building inner L-corner / recessed alcove | `±25°, ±55°, +90°` | `0.08` | `-0.8` |
| Interior house room (walls on all sides, no open door on rays) | 6 / 6 | `0.00` | `0.0` |

---

## 3. How it enters the comparison

### 3.1 Common units and the refund formulation (Stage B in `cover_evaluate`)

Existing scale anchors ([cover.sqf](../../../addons/main/lib/cover.sqf#L9-L10), [L261-L343](../../../addons/main/lib/cover.sqf#L261-L343); [utility.sqf](../../../addons/main/lib/utility.sqf#L16), [L107-L110](../../../addons/main/lib/utility.sqf#L107-L110)):
- Base protection: soft `18`, hard low `45`, hard full `55`, sheltered approach `+8`, `Stay`/`Continue` `+20`.
- Fight engagement: `+15` (low), `+5` (full); net low-engage over blind full is `+5`.
- Travel: `-1.0/m` (`0–14 m`), `-2.5/m` (`> 14 m` incoming); sheltered path refunds `+0.6/m` (net `-0.4/m` sheltered `<= 14 m`).

After Stage A (`path` and `engage` checks) finishes in `bcombat_fnc_cover_evaluate`, Stage B runs (only when `bcombat_dev_cover` is on):

1. Compute the maximum exposure budget active for this solve:
   $$M = [W_{\text{known}} \text{ if } \text{threats} \ne \emptyset \text{ else } 0] + [W_{\text{arc}} \text{ if arc enabled else } 0]$$
2. Every non-`press` option starts Stage B with `exposurePrior = -M`, `knownShelter = 0`, `arcShelter = 0` (so its pre-exposure score `S_pre` is its exact upper bound `(S_pre - M) + M`, and its conservative floor is `S_pre - M`).
3. Sort non-`press` options by `S_pre` descending (tie-break: original option index ascending, preserving `Stay > Continue > Press > enumeration order`).
4. Initialize `_bestMeasured` to `Press`'s score (or `-1e6`), updated with any `Stay`/`Continue` already measured before collection.
5. For each candidate in sorted order:
   - If `S_pre <= _bestMeasured`: mark `exposureStatus = "pruned"` and **`break`** (cannot beat `_bestMeasured` even with full shelter `+M`).
   - If `_kind == "cover"` and `measuredCover >= bcombat_cover_exposure_finalists` (`4`): mark `exposureStatus = "budget"` and leave `shelter = 0` (conservative floor `S_pre - M`, logged in `_unknown` as `[0, +M]`). Because `S_pre(j) <= S_pre(1)`, `S_pre(j) - M <= S_pre(1) - M + shelter(1) <= _bestMeasured`: an unmeasured candidate **can never beat a measured finalist**.
   - Otherwise, measure `bcombat_fnc_cover_spot_exposure`, set:
     - `knownShelter = W_known + E_known` (`0` when no other threats)
     - `arcShelter = W_arc + E_arc` (`0` when arc off)
     - `score = S_pre - M + knownShelter + arcShelter = S_pre + E_known + E_arc`
     - `exposureStatus = "measured"`, update `_bestMeasured`.

Because net exposure is always `<= 0`, **`bcombat_fnc_cover_move_bound` ([utility.sqf](../../../addons/main/lib/utility.sqf#L438-L447)) stays 100% sound with no formula change.**

### 3.2 Trade-offs and what exposure must never outweigh

| Trade-off | With $W_{\text{known}} = 18$, $W_{\text{arc}} = 10$ |
| --- | --- |
| **Arc vs distance** | Wall end (`-3.3`) to inner corner (`-0.8`) is `+2.5` pts (`2.5 m` open run, `6 m` sheltered run). Corner edge (`-5.8`) to wide face (`-1.6`) is `+4.2` pts (`4 m` open, `10 m` sheltered). Pole (`-10`) to wall (`-1.6`) is `+8.4` pts. Never drives a `> 10 m` open detour for unknown directions. |
| **Known flanker vs distance** | One fresh flanker (`-11.7`) buys up to `11.7 m` of extra open run within `14 m`, or `~4.7 m` past `14 m` (where travel costs `-2.5/m`). Even surrounded (`-18`), never justifies a `25 m` open sprint. |
| **Known flanker vs `"fight"` bonus** | An unflanked low firing wall keeps `+15` (`59.4` beats blind corner `54.2`). A low wall flanked by a known enemy (`-11.7`) drops to `47.7` and loses to safe full cover (`54.2`). |
| **Building room vs outdoor wall** | Outdoor cover has `+8` approach bonus; buildings have `0` ([cover.sqf](../../../addons/main/lib/cover.sqf#L542-L561)). Arc difference between a room (`0.0`) and a broad wall (`-1.6`) is only `1.6` pts, so soldiers are not pulled into slow 20 s house entries unless outdoor cover is genuinely flanked or narrow. |
| **Must NEVER outweigh** | (1) Hard permissions, orders, player commands, `disableAI` locks, waypoint/formation leashes (all outside the score). (2) Hard cover vs open ground under fire (`45 - 18 = 27 > 0` at drive `0`, and `>> -80` under pressure). (3) Hard cover vs soft bush (`45 - 18 = 27`, and bushes also fail `FIRE` rays so both pay exposure). (4) Full `Stay` with no known flankers (`75 - 10 = 65 >= 63` evade bound). |

### 3.3 Worked examples: wall end, building corner, low wall

**Setup:** Exposed soldier at `(0, 0, 0)`, `drive = 0`, `incoming = true`, no formation slot penalty, flat ground, open runs (`path = 0`), all three outdoor spots pass sheltered approach (`+8`). Primary Threat A is `100 m` north (`0°`, fresh, `error = 0.5 m`).
- **Case 1:** Only Threat A is known (`M = 10`).
- **Case 2a:** Squadmate also saw Threat B `4 s` ago, `90 m` away at `+50°` north-east (`error = 0.5 m` → $w_B = 1.0$, `M = 28`).
- **Case 2b:** Same Threat B, shifted to `+70°` east-north-east (flanks past the low wall's end, still blocked by the building's return wall).

All three places sit at `y = 0` (`advanceDist = 0`, standoff `0.85 m`):
1. **Wall end (`6 m` away):** `0.55 m` inside east end of a `4 m` tall concrete wall (`h_shelter = 0.95 m`, blind). Screens `-76°` to `+33°`. Open: `+55°, ±90°` ($u_{\text{arc}} = 0.33$, $E_{\text{arc}} = -3.3$). Open to Threat B at `+50°` ($E_{\text{known}} = -11.7$). *(In parentheses: a tight `0.35 m` corner-aim spot at `1.3 m` standoff has `+25°` open too: $u_{\text{arc}} = 0.58$, $E_{\text{arc}} = -5.8$.)*
2. **Building corner (`8 m` away):** Inner L-corner (`5 m` south face + east return wall, `h_shelter = 0.95 m`, blind). Open: `-90°` only ($u_{\text{arc}} = 0.08$, $E_{\text{arc}} = -0.8$). Blocked to Threat B at both `+50°` and `+70°` ($E_{\text{known}} = 0.0$). *(Note: a wide outer building face `1.5 m` inside its corner scores $0.8$ pts lower, $E_{\text{arc}} = -1.6$, still `0.0` to Threat B at `+50°`.)*
3. **Low wall (`7 m` away):** Centre of `2.9 m` `Land_BagFence_Long_F` (`0.88 m` tall, `h_shelter = 0.60 m`, standing `"Up"` can engage A → `+15` in Fight). Screens `±60°` at `0.60 m` ($u_{\text{arc}} = 0.16$, $E_{\text{arc}} = -1.6$). Blocked to Threat B at `+50°` ($E_{\text{known}} = 0.0$), open to Threat B at `+70°` ($E_{\text{known}} = -11.7$).

| Place | Cheap (`Evade` / `Fight`) | Case 1: A only (`Evade` / `Fight`) | Case 2a: A + B at `+50°` (`Evade` / `Fight`) | Case 2b: A + B at `+70°` (`Evade` / `Fight`) |
| --- | --- | --- | --- | --- |
| **Wall end (`6 m`)** | **57.0** / 57.0 | 53.7 / 53.7 *(tight edge: 51.2)* | 42.0 / 42.0 | 42.0 / 42.0 |
| **Building corner (`8 m`)** | 55.0 / 55.0 | **54.2** / 54.2 *(outer face: 53.4)* | **54.2** / 54.2 | **54.2** / **54.2** |
| **Low wall (`7 m`)** | 46.0 / **61.0** | 44.4 / **59.4** | 44.4 / **59.4** | 32.7 / 47.7 |

**Refund-term check for Case 2b Fight (`M = 28`):**
- Wall end: `57.0 (cheap) - 28 (exposurePrior) + 6.3 (knownShelter) + 6.7 (arcShelter) = 42.0`.
- Building corner: `55.0 - 28 + 18.0 + 9.2 = 54.2` (**wins**).
- Low wall: `61.0 - 28 + 6.3 + 8.4 = 47.7`.

**What flips and what stays:**
- Today (switch off): Evade picks the nearer **wall end** (`57.0 > 55.0`); Fight always picks the **low wall** (`61.0`), even when flanked at `+70°`.
- With exposure, **Case 1 (only A known):** Evade flips to the **building corner** (`54.2 > 53.7`), paying `2 m` extra travel for a wider arc; Fight keeps the **low wall** (`59.4 > 54.2`).
- **Case 2a (B at `+50°`):** Evade strongly prefers the **building corner** (`54.2` vs `42.0`); Fight keeps the **low wall** (`59.4`) because ducking behind its centre hides him from both A and B.
- **Case 2b (B at `+70°`):** Fight flips from the flanked **low wall** (`47.7`) to the **building corner** (`54.2`).

---

## 4. What it reads and where it lives

### 4.1 Files, functions, and data flow

| File | Change | Purpose & data passed |
| --- | --- | --- |
| [config.sqf](../../../addons/main/config.sqf#L961-L969) | Register `bcombat_dev_cover` (`CHECKBOX`, default `false`, `isGlobal = 1`, `["bCombat Dev", "Dev Features"]`, `"Dev: Cover Decisions"`) *only if not already merged from `claude/body_corner`*. | Single dev switch for the cover-decision line. |
| [geometry.sqf](../../../addons/main/lib/geometry.sqf) | Add `bcombat_fnc_squad_threats` (`[_unit, _excludeEnemy, _primaryASL, _fromBearing]`). | Reads local living group members' `targetKnowledge` via `targets [true, 0]`, caches raw group entries on `group _unit` (`bcombat_squad_threats_cache`, machine-local, TTL `0.25 s`), applies `anchor_from_knowledge`, age/dist/error weights, and `12°` clustering. Returns up to `4` `[enemyObj, threatASL, weight]`. |
| [cover.sqf](../../../addons/main/lib/cover.sqf) | Add constants (`bcombat_cover_exposure = 2`, weights, caps, ray length, angle table) and pure helpers `bcombat_fnc_cover_shelter_height`, `bcombat_fnc_cover_known_exposure`, `bcombat_fnc_cover_arc_exposure`, `bcombat_fnc_cover_spot_exposure`. | Computes `E_known` and `E_arc` for one candidate ASL and shelter height. |
| [cover.sqf](../../../addons/main/lib/cover.sqf#L1129-L1255) | Extend `bcombat_fnc_cover_evaluate` with optional `_exposureCtx` (`[_threats, _mission, _trigger, _stance, _fromBearing]`, computed lazily if omitted) and Stage B loop. | Prices up to `4` cover finalists (plus unmeasured `Stay`/`Continue`) after Stage A (`path`/`engage`), updates `_terms` and `exposureStatus`. Automatically serves `find_cover_pos` (Halt Cover, explicit requests) and `cover_choose` (reactive, Contact Cover). |
| [utility.sqf](../../../addons/main/lib/utility.sqf#L476-L562) | Update `bcombat_fnc_cover_choose` and `bcombat_fnc_cover_decision_note`. | In `cover_choose`, before dominance check ([L482-L488](../../../addons/main/lib/utility.sqf#L482-L488)), fetch `_threats` and score `Stay`/`Continue` (skipping `Stay`'s arc rays if `_threats isEqualTo []` and `Stay - W_arc >= bound`). Pass `_exposureCtx` to `cover_evaluate`. In `cover_decision_note`, append `exposureStatus` and budget-exhausted intervals `[0, +M]` to `_unknown` when switch is on and debug enabled. |
| [suppression.sqf](../../../addons/main/lib/suppression.sqf#L176-L188), [L276](../../../addons/main/lib/suppression.sqf#L276) | Store net exposure offset on cached `Stay`/`Continue` in `bcombat_evasive_cover` (index 10, default `0`) and include it in `_protected` at [L178](../../../addons/main/lib/suppression.sqf#L178). | Prevents a compromised `Stay` from falsely passing the 1 s protected cache dominance check. |
| [unit.sqf](../../../addons/main/lib/unit.sqf#L188-L190) | Clear `(group _unit) setVariable ["bcombat_squad_threats_cache", nil]` in `bcombat_fnc_on_unit_local` on locality loss. | Prevents stale machine-local squad cache after HC transfer. |

**Unchanged with `bcombat_dev_cover = false`:**
- Every new path checks `bcombat_dev_cover && { bcombat_cover_exposure > 0 }` first.
- Zero `targets`, `targetKnowledge`, or ray calls added; zero new keys in `_terms`; `cover_decision_note`, `cover_move_bound`, `bcombat_evasive_cover` cache, `cover_collect`, `position.sqf`, `action.sqf`, and [command_ownership.md](../../../docs/command_ownership.md) are completely untouched (candidate evaluation issues zero commands, claims, locks, or reservations).

### 4.2 Cost: rays, engine calls, and frame spreading

| Path | Engine calls (non-ray) | Rays per decision | Typical vs worst case |
| --- | --- | --- | --- |
| **Protected cache hit** (`168/192` sheltered calls, [performance_profile.md](../../../docs/research/performance_profile.md#L129-L135)) | `0` | `0` | `0` extra cost. |
| **Sheltered full `Stay`, 1 enemy known** (`1/s` fresh check) | 1 `targets` + `|squad|` `targetKnowledge` (cached `0.25 s`) | `0` (fast bypass: `75 - 10 >= 63`) | `0` extra rays; still skips `cover_collect`. |
| **Fresh solve, Stage 1 (known only)** | 1 group cache per `0.25 s` (~`6` `targetKnowledge`/man in an 8-man burst) | `0–4` long `FIRE` rays × `1–4` finalists = **`0–16` rays** | Typical `2–6` rays (1–2 enemy clusters, early pruning stops after 2–3 finalists). |
| **Fresh solve, Stage 2 (known + arc)** | Same + `6` `getTerrainHeightASL` per measured finalist | `(0–4 long + 6 short 8 m)` × `1–4` finalists = **`6–40` rays** | Typical `14–24` rays (2–3 finalists before `S_pre <= _bestMeasured` prunes the rest). |

**Context:** Existing `cover_collect` on Altis streets casts `~121` rays per fresh solve (`5–7 ms`, [reachable_cover.md](../../../docs/research/reachable_cover.md#L221-L225); [real_ground/README.md](../../../docs/research/probes/real_ground/README.md#L56)), and `~208` rays in the 16-wall VR test (`4.4 ms`, [performance_profile.md](../../../docs/research/performance_profile.md#L145-L157)). Stage 2 adds roughly `10–20%` to a fresh solve (`~0.5–1.5 ms`, **unverified**—verify in Probe 3).

**Where work spreads over frames:**
- Do **not** defer reactive exposure scoring to a later frame: delaying cover dispatch adds reaction latency under fire and requires full order/reservation revalidation ([performance_profile.md](../../../docs/research/performance_profile.md#L173)).
- Work spreads naturally across incoming bullet frames, the `1 s` per-soldier cover cooldown ([utility.sqf](../../../addons/main/lib/utility.sqf#L299)), the scheduled maintenance sweep for Halt/Contact (`12 s` / `5 s` retries), and the `0.25 s` group threat-list cache.
- **Safety valve (add only if Probe 3 / 24v24 shows `ftP99` spikes):** a per-frame counter `bcombat_exposure_frame` / `bcombat_exposure_frame_evals` (matching `bcombat_position_frame` in [position.sqf](../../../addons/main/lib/position.sqf#L5-L6)) capping total finalist evaluations in one frame at `16` (degrading additional same-frame soldiers cleanly to `2` finalists, then `0`, with `exposureStatus = "frame_budget"`).

---

## 5. Failure modes and guards

| Failure mode | How it could choose worse than today | Guard in the design |
| --- | --- | --- |
| **1. Running further across open ground under fire** | Soldier skips a cover `4 m` away to sprint `15 m` in the open to a wider corner, dying on the way (runs take `2.3×` hit rate, [position_comparison.md](../../../docs/plans/position_comparison.md#L55-L60)). | `W_arc = 10` limits arc swings between real covers to `2–5` pts (`2–5 m` open); `W_known = 18` saturates via `1 - 0.35^W`; existing `> 14 m` incoming surcharge costs `-2.5/m`. Track `CLOSE.hits` per run and arrival time in action records. |
| **2. Abandoning safe `Stay` cover mid-burst** | A soldier hidden from all known enemies leaves cover into live fire purely for a wider unknown arc. | Full `Stay` (`75 - 10 = 65 >= 63`) never leaves on arc alone; low `Stay` (`65 - 10 = 55`) only leaves if a full-height sheltered cover sits `< 4.5 m` away. If playtests show low-cover flight, zero `E_arc` on `Stay` while keeping `E_known`. |
| **3. Squad crowding on one corner or house** | Multiple squadmates converge on the same wide-arc building, blocking approaches ([reachable_cover.md](../../../docs/research/reachable_cover.md#L276-L300)). | Existing `1.73 m` 3D reservation (`cover_is_reserved`), `1.5 m` occupancy (`cover_is_occupied`), formation-slot pull (`-0.25/m` past `8 m`), and small `2–5` pt arc gradient keep squadmates spread across neighbouring walls. |
| **4. Freezing or oscillating between equal spots** | Flickering squad knowledge flips rankings between two spots on successive rounds. | Active reactive cover tasks are never re-evaluated mid-run ([suppression.sqf](../../../addons/main/lib/suppression.sqf#L145)); `Stay`/`Continue` carry `+20` hysteresis; all weights use smooth ramps (no steps); stable index tie-breaking preserves order. |
| **5. Over-hiding / fewer kills** | Soldiers always prefer blind rooms or deep walls over fightable low walls or corner-reachable spots. | Unflanked low firing wall keeps `+15` (`59.4 > 54.2`); buildings get `0` approach bonus vs `+8` outdoors; `_endMargin = 1.5 m` on long walls scores `E_arc = -1.6` while remaining within the corner routine's `2.2 m` walk reach ([workplan.md](../../../docs/workpad/workplan.md#L529)). |
| **6. Unmeasured finalist #5 winning by default** | Penalizing only top `4` finalists lets candidate #5 win with `0` penalty. | Eliminated structurally by the `exposurePrior = -M` + non-negative shelter refund pattern (proved in §3.1). |
| **7. Same-object reduction hiding the safer middle** | `cover_eval_outdoor` keeps only the nearer exposed end slot of an `8 m` wall, discarding the safer centre before Stage B. | Documented explicitly; measured in Probe 3 dry-run and addressed in Stage 2b (keep centre slot alongside end slot on elongated walls `>= 4 m`) only if frequent in real fights. |
| **8. Stale / drifting ghosts or remote knowledge leaks** | Extrapolated unseen walkers ([engine_knowledge.md](../../../docs/research/engine_knowledge.md#L100-L120)), 360 s undead reports, ignored targets, or remote players' `targetKnowledge`. | Drop undated reports; require `local && alive` squadmates; require `groupKnows \|\| unitKnows`, `!ignored`, hostile perceived side; linear age decay `10..45 s`; clear group cache on locality loss. |

---

## 6. How to prove it

### 6.1 VR regression and invariant tests

Add `tools/test_harness/bcombat_test.VR/tests/test_cover_exposure.sqf` (registered in `initServer.sqf`, placed on verified free ground via `tools/ground_map.py --free`, proven `10/10` with `--repeat 10`), plus an HC transfer case in `test_hc_locality.sqf` (or `test_hc_cover_exposure.sqf`):

| Case | Invariant proved |
| --- | --- |
| `E1` | Switch off (`bcombat_dev_cover = false`): identical winner, identical score to `0.001`, no exposure keys in `_terms`. |
| `E2` | Own knowledge of Threat A (north) + Threat B (east): switches from nearer single-screened wall to double-screened L-corner; `sum(_terms) == score` within `0.001`. |
| `E3` | Squadmate-only sighting of Threat B (subject behind wall, negative own `lastSeen`, living local squadmate has fresh `lastSeen`): subject avoids wall open to B. |
| `E4a–d` | Charter bounds: (a) unperceived Threat B ignored; (b) Threat B known only to another friendly squad ignored; (c) Threat B whose spotter died / aged `> 45 s` / undated scripted `reveal` ignored; (d) `ignoreTarget` Threat B ignored. |
| `E5` | Uncertainty & clustering: fresh close threat outweighs stale (`35 s`), distant (`300 m`), and noisy (`err = 30 m` at `80 m`); 4 enemies within `10°` collapse into 1 cluster (`<= 1` ray, weight `<= 1.5`); 6 spread enemies cap at `4` rays. |
| `E6` | Arc only (only Threat A known): `bcombat_cover_exposure = 2` prefers `8 m` L-corner over `6 m` wall end; `bcombat_cover_exposure = 1` keeps the nearer wall end. |
| `E7a–c` | Real-map geometry: (a) bushes on flanks give `0` arc credit; (b) squadmates beside spot give `0` arc credit; (c) behind `0.88 m` `Land_BagFence_Long_F`, free soldier gets screened arc (`0.60 m`) while mission-locked `UP` soldier gets open arc (`1.35 m`). *(Slopes verified on Altis in Probe 2; VR is flat.)* |
| `E8` | Fight trade-off: unflanked low wall wins Fight over tall corner; flanked low wall (`+70°`) loses Fight to tall corner. |
| `E9` | `Stay` behaviour: full `Stay` behind narrow cover with no other known threat stays (dominates `cover_collect`, `0` collection); full `Stay` exposed to Known Threat B drops below bound and relocates to double-screened cover `6 m` away. |
| `E10` | Guards: double-screened cover `25 m` away never beats single-screened cover `4 m` away under fire; `PATH` lock, explicit `MOVE`, and `HOLD` waypoint area remain hard gates. |
| `E11` | Budget & pruning (synthetic `cover_evaluate`, matching `test_cover_decide.sqf`): with 6 cover candidates and cap `4`, unmeasured #5 never beats measured #1–4; early pruning stops once `S_pre <= _bestMeasured`; ray counts stay within budget. |
| `E12` | Locality (`--hc`): squad transferred to HC reads HC-local squadmates cleanly, clears group cache on loss, never reads remote leader's `targetKnowledge`. |
| `E13` | Cost check: 100 unscheduled calls of `cover_spot_exposure` (4 threats + 6 arc rays), log mean `ms/call` (`< 5 ms` ceiling). |

### 6.2 Benchmarks, measures, and pre-registered harm criteria

Compare one build against itself: `python3 tools/run_tests.py ab --base . --head . --head-setting bcombat_dev_cover=true --randomize-order --order-seed 1` (using `bcombat_cover_exposure` to separate Stage 1 from Stage 2 if blind hold shares the switch), reviewed with `analyze_benchmarks.py`, `teamfight_analysis.py`, and `action_records.py`.

**Scenes to run:**
1. **New focused scene `bench_cover_exposure.sqf`** (4 scenarios, 8 lanes each, `3 km` spacing, `allowDamage false`, 3 repeats = 24 lanes/scene, in the style of [bench_corner.sqf](../../../tools/test_harness/bcombat_test.VR/bench/bench_corner.sqf)):
   - `flank_known_wall_vs_corner`: Threat A (`80 m` north) fires; passive squadmate sees Threat B (`70 m` east), which fires 2 s after the hold. Nearer thin wall (`6 m`) vs L-corner (`9 m`). Metrics: `chosenSafe`, `tHold`, `hitsFromA`, `hitsFromB`, `hitsDealt`.
   - `flank_unknown_end_vs_corner`: Only Threat A known; **unplaced** Threat C (`+55°`, `80 m`) opens fire 2 s after hold. Thin wall end (`6 m`) vs wide building corner (`8.5 m`). Metrics: `tHold`, `hitsFromA`, `hitsFromC`, `hitsDealt`.
   - `fight_low_unflanked` & `fight_low_flanked`: Sandbag wall (`7 m`) vs tall L-corner (`8 m`) with A only (must keep firing) and with Known B at `+70°` (must avoid sandbag and take fewer hits from B).
   - `dense_burst_cost`: 4 soldiers simultaneously solving among 16 walls and 6 known enemies (`meanMs`, `maxMs`, `collections`, `exposureChecks`).
2. **Whole fights (`20` mirrored pairs at `60 fps`, plus `30 fps` panel check):**
   - `panel.py run --only close` (`bench_close_fight`: `close_free_24v24`, `close_attack_24v24`—cover every `10–20 m`, high multi-squad flanking).
   - `panel.py run --only fights60,fights30` (`bench_teamfight`: broken ground and village, compared against shelf floors).
   - Note on observer instrumentation: `BTF_ACTEFF` (observer v4, [teamfight_observer.sqf](../../../tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf#L122-L128)) already records `[knowers, openTo]` at landing and `+3 s` (`openTo / knowers` = share of knowing enemies seeing the soldier's torso), and `BTF_evalProtection` ([L148-L162](../../../tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf#L148-L162)) already tracks `flankExp`. To split `HitPart` hits cleanly into "primary threat" vs "other squad-known enemy" vs "unplaced enemy" in 24v24, add a tiny offline replay or an optional observer tag comparing `_sUid` against the victim's `bcombat_cover_meta` threat and local `targetKnowledge` at the moment of the hit.
3. **Regression checks:** `bench_corner` (3 repeats), `bench_evasive_cover` (especially `sheltered_burst` / `sheltered_fight_burst` cost and `exposed_20m_pass` `tProtected`), `bench_cover_intents`, `bench_halt_cover`.

**Written before the run — what counts as success vs harm:**

| Category | Success criterion | Harm criterion (stop or revise) |
| --- | --- | --- |
| **Controlled lanes (`bench_cover_exposure`, 24 lanes)** | `flank_known`: hits from B `-50%` (`>= 2 SE`). `flank_unknown`: hits from C `-35%` (`>= 2 SE`). `fight_low_unflanked`: `hitsDealt` within `10%`. | `tHold` slower by `> 0.8 s`, or `hitsDealt` down `> 15%` (`> 2 SE`) when unflanked. |
| **Multi-squad exposure (`bench_close_fight` & `bench_teamfight`, 20 pairs)** | `BTF_ACTEFF` open-to-knowing-enemies share (`openTo / knowers` at landing `+3 s`) down by `>= 3 pp` (95% paired CI `< 0`), or hits from non-primary enemies while holding down `>= 10%` (95% CI `< 0`). | — |
| **Cover arrival (`action_records.py`)** | — | Median time to `2 m` nearer (`near2`) or arrival slower by `> 0.3 s` (`> 2 SE`), arrival share down `> 4 pp`, or hits taken *during runs* (`CLOSE.hits`) up `> 15%` (`> 2 SE`). |
| **Fighting & survival (`teamfight_analysis.py`)** | — | `covUseSh` or `covHitLk` down `> 10%` (`> 2 SE`), enemy casualties down `> 4 pp` (`> 2 SE`), `blindSt` up `> 3 pp` (`> 2 SE`), focal or combined survivors down `> 4 pp` (`> 2 SE`), `aSustStp` up `> 0.025`, or `aFwdM` down `> 6 m` (`> 2 SE`). |
| **Performance & health** | — | `simWall < 0.98`, `fpsMean` down `> 3 fps`, `ftP99` up `> 5 ms` in 24v24, `sheltered_burst` `meanMs` up `> 0.15 ms/call`, `dense_burst_cost` up `> 2 ms/solve`, or any RPT warning/error. |

---

## 7. Stages

1. **Stage 0 (Dry-run probes, no mod behaviour change):** Run Probes 1–3 below to confirm vehicle `targetKnowledge`, Altis windowsill/slope ray behaviour, wall-clock cost, and how often `cover_eval_outdoor`'s 1-point-per-object rule discards a safer centre slot.
2. **Stage 1 (Smallest measurable version — Known squad threats only, `bcombat_cover_exposure = 1`):**
   - `bcombat_fnc_squad_threats` (with `0.25 s` group cache + clustering), `bcombat_fnc_cover_shelter_height`, `bcombat_fnc_cover_known_exposure`, Stage B refund loop in `cover_evaluate`, `Stay` check in `cover_choose`, protected-cache adjustment in `suppression.sqf`, locality cache clear in `unit.sqf`.
   - Zero extra rays in 1-on-1 fights; `1–4` rays/finalist in multi-squad fights.
   - Verify all VR tests (`E1–E5`, `E8–E12`) and run `bench_cover_exposure`, `bench_close_fight`, `bench_teamfight`.
3. **Stage 2 (Add the 6-ray unknown arc, `bcombat_cover_exposure = 2`):**
   - Add `bcombat_fnc_cover_arc_exposure` into `cover_spot_exposure` and compare `mode = 2` against `mode = 1` and `off` on the same scenes.
   - **Stage 2b (only if Probe 3 or Stage 2 fights show exposed wall ends still winning on elongated walls):** retain the centre slot alongside the nearest slot in `cover_eval_outdoor` for elongated walls (`_maxDim >= 4`) whose winner sits near an end or is `_endASL`.
   - **Stage 2c (only if `ftP99` rises `> 3 ms` in 24v24):** add the per-frame evaluation cap (`16` finalist evaluations/frame).
4. **Stage 3 (Only if Stages 1–2 pay in fights):**
   - **3a.** Feed `bcombat_fnc_squad_threats` into `bcombat_fnc_position_moves` and `bcombat_fnc_position_end` ([position.sqf](../../../addons/main/lib/position.sqf#L67-L214)) so voluntary repositioning avoids known flankers.
   - **3b.** Re-test `bcombat_corner_aim` (on `claude/body_corner`) with exposure active, so corner-aim is accepted only when the corner itself is not exposed to known flankers or wide open.
   - **3c.** If low-wall fighters still die standing up to known flankers, test `E_known` at the winning engage height and discount only the `+15` engage bonus.
   - **3d.** If unplaced multi-direction ambushes remain a major hit source, extend `bcombat_fire_bearing` from 1 to 2 distinct-bearing recent shooters (`> 25°` apart, `10 s` TTL) and feed the non-primary bearing into `E_known`.

---

## 8. Open questions for the maintainer

1. **Wait for `claude/body_corner` to merge `bcombat_dev_cover` first, or register `bcombat_dev_cover` on `master` now?**
   *Recommendation:* Wait if `claude/body_corner` lands soon. Both features share `bcombat_dev_cover` and the living-squadmate `targetKnowledge` clock, and the corner routine is where the exposure problem showed most sharply.
2. **Should unknown-arc exposure (`E_arc`) ever dislodge a soldier from low `Stay` cover under fire, or should `Stay` only leave for known flankers (`E_known`)?**
   *Recommendation:* Start with the same formula on `Stay`, `Continue`, and `cover` (`W_arc = 10`, which never dislodges full `Stay` and barely touches low `Stay`), preserving one common comparison. Zero `E_arc` on `Stay` only if fights or playtests show unwanted exits from sandbags.
3. **Should undated group reports (dead spotter or scripted `reveal` with no sighting) count in `E_known`?**
   *Recommendation:* No. Keep the blind-hold rule: require a living local squadmate's `lastSeen` (`< 45 s`) or `lastEndangered` (`< 20 s`), so 5-minute-old ghosts with `error = 0.02` never skew cover choices.
4. **Should `bcombat_fnc_squad_threats` keep `alive _e` (as `perceived_contact` and `fsm.sqf` do today), or rely solely on perceived side in `targetKnowledge`?**
   *Recommendation:* Keep `alive _e` to match the rest of bCombat ([geometry.sqf](../../../addons/main/lib/geometry.sqf#L103), [fsm.sqf](../../../addons/main/lib/fsm.sqf#L244)) so soldiers do not waste cluster slots and rays hiding from unseen corpses, noting that an enemy who died unseen behind a wall stops counting at once.
5. **Should `E_known` include enemy vehicles as well as infantry?**
   *Recommendation:* Yes, once Probe 1 confirms `targetKnowledge` height and bailed-out side on occupied vehicles.
6. **Is a `+1 to 2 ms` per fresh solve (`<= 5 ms` `ftP99` in 24v24) ceiling acceptable for Stage 2's 6 arc rays?**
   *Recommendation:* Yes; if Probe 3 exceeds `2 ms/solve` on Altis towns, cut the arc fan from 6 rays to 4 (`±25°, ±60°`) before shipping Stage 2.

---

## Runs I ask for

### Probe 1: `targets [true, R]` distance semantics and vehicle `targetKnowledge`
- **Question it settles:** (1) Does `_unit targets [true, R]` filter by perceived or true distance when a known enemy moves out of view? (2) What `targetKnowledge` side, `lastSeen`, and `posASL` height does an occupied enemy vehicle return while manned, after the crew disembarks, and after destruction?
- **How often:** `3` repeats on VR (`--no-build -k test_probe_exposure_knowledge --repeat 3`).
- **What results mean what:** If `targets [true, 100]` drops an enemy who moved beyond `100 m` unseen (perceived still `40 m`), then `targets [true, 0]` is mandatory for the charter. If a disembarked vehicle keeps `side == east` in `targetKnowledge` while `side _veh` becomes `civilian`, `is_enemy` drops empty vehicles safely; if `posASL` sits on the ground (`terrainZ`), the `+1.5 m` clamp in `anchor_from_knowledge` (or `+2.0 m` for vehicles) is needed so rays aim at the turret/hull.

```sqf
// test_probe_exposure_knowledge.sqf
private _savedDegrade = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

private _base = [1500, 1500, 0];
private _obs = [west, _base] call BCT_spawnUnit;
private _wall = createVehicle ["Land_Stone_8m_F", _base vectorAdd [0, 8, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
private _inf = [east, _base vectorAdd [0, 40, 0]] call BCT_spawnUnit;
private _veh = createVehicle ["O_MRAP_02_hmg_F", _base vectorAdd [15, 45, 0], [], 0, "NONE"];
private _crewGrp = createGroup [east, true];
private _drv = _crewGrp createUnit ["O_Soldier_F", _base vectorAdd [15, 45, 0], [], 0, "NONE"];
private _gnr = _crewGrp createUnit ["O_Soldier_F", _base vectorAdd [15, 45, 0], [], 0, "NONE"];
_drv moveInDriver _veh;
_gnr moveInGunner _veh;

private _cleanup = [_obs, _wall, _inf, _veh, _drv, _gnr, group _obs, group _inf, _crewGrp];
{
	_x allowDamage false;
	_x disableAI "MOVE";
	_x disableAI "PATH";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
} forEach [_obs, _inf, _drv, _gnr];
(group _obs) setCombatMode "BLUE";
(group _inf) setCombatMode "BLUE";
_crewGrp setCombatMode "BLUE";
{ [_x, 8] call BCT_waitUnitInit; } forEach [_obs, _inf, _drv, _gnr];

// Part 1: Spot infantry in clear view, hide behind wall, move infantry to 140 m unseen.
_wall setPosATL (_base vectorAdd [200, 8, 0]);
_obs setDir 0;
_obs doWatch (_base vectorAdd [0, 40, 0]);
private _sawInf = [{ ((_obs targetKnowledge _inf) select 2) > 0 && { ((_obs targetKnowledge _inf) select 0) } }, 10, 0.1] call BCT_waitUntil;
private _sawVeh = [{ ((_obs targetKnowledge _veh) select 2) > 0 && { ((_obs targetKnowledge _veh) select 0) } }, 10, 0.1] call BCT_waitUntil;
diag_log format ["[BCOMBAT_TEST] INFO probe_kn sawInf=%1 sawVeh=%2", _sawInf, _sawVeh];
diag_log format ["[BCOMBAT_TEST] INFO probe_kn veh_manned side=%1 tk=%2 vehPosZ=%3 terrZ=%4", side _veh, _obs targetKnowledge _veh, (getPosASL _veh) select 2, getTerrainHeightASL (getPosASL _veh)];

_wall setPosATL (_base vectorAdd [0, 8, 0]);
sleep 1;
_inf setPosATL (_base vectorAdd [0, 140, 0]);
sleep 1;
private _t0 = _obs targets [true, 0];
private _t100 = _obs targets [true, 100];
private _tkInf = _obs targetKnowledge _inf;
diag_log format ["[BCOMBAT_TEST] INFO probe_kn after_move in_t0=%1 in_t100=%2 percDist=%3 trueDist=%4 tk=%5",
	_inf in _t0, _inf in _t100, (getPosASL _obs) distance2D (_tkInf select 6), _obs distance2D _inf, _tkInf];

// Part 2: Crew disembarks behind cover, then vehicle destroyed.
{ moveOut _x; _x setPosATL (_base vectorAdd [300, 300, 0]); } forEach [_drv, _gnr];
sleep 1;
diag_log format ["[BCOMBAT_TEST] INFO probe_kn veh_empty side=%1 in_t0=%2 tk=%3", side _veh, _veh in (_obs targets [true, 0]), _obs targetKnowledge _veh];
_veh setDamage 1;
sleep 1;
diag_log format ["[BCOMBAT_TEST] INFO probe_kn veh_dead alive=%1 side=%2 in_t0=%3 tk=%4", alive _veh, side _veh, _veh in (_obs targets [true, 0]), _obs targetKnowledge _veh];

[true, "probe completed"] call BCT_assertTrue;
[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDegrade;
bcombat_player_positions_until = -1;
```

### Probe 2: Slope-adjusted `8 m` arc rays and Altis house windowsill heights
- **Question it settles:** (1) On real Altis slopes (rocky slope / hillside), does `z_end = max(z_probe, terrainZ + h_shelter)` avoid false terrain screening on uniform uphill slopes while still catching reverse-slope crests? (2) Inside common Altis enterable house classes at `buildingPos` slots, does `h_shelter = 0.85 m` reliably block through walled/windowed sides and pass through open doorways?
- **How often:** `1` run on Altis (`--world Altis`, deterministic geometry; can run via `docs/research/probes/real_ground/run.py` or as a one-off probe).
- **What results mean what:** If flat uphill slopes show `< 5%` false terrain blocks at `8 m` (against `> 50%` for flat horizontal rays), the slope formula stands; if rocky micro-bumps cause `> 20%` false hits, add a `+0.25 m` clearance at `z_end`. If Altis house slots at `0.85 m` leak through low windows (`> 30%` rays open inside closed rooms), drop building `h_shelter` from `0.85 m` to `0.65 m`.

```sqf
// test_probe_exposure_altis_geom.sqf (run on Altis)
private _savedDegrade = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

private _unit = [west, [14500, 16500, 0]] call BCT_spawnUnit;
_unit allowDamage false;
_unit disableAI "ALL";
[_unit, 8] call BCT_waitUnitInit;

private _cast6 = {
	params ["_baseASL", "_h", "_slopeAdj"];
	private _p = _baseASL vectorAdd [0, 0, _h];
	private _blocked = 0;
	{
		private _end = _p vectorAdd [8 * sin _x, 8 * cos _x, 0];
		if (_slopeAdj) then { _end set [2, (_p select 2) max ((getTerrainHeightASL _end) + _h)]; };
		if ([_end, _p, _unit, objNull] call bcombat_fnc_is_hard_occluded) then { _blocked = _blocked + 1; };
	} forEach [0, 60, 120, 180, 240, 300];
	_blocked
};

// 1. Sample 30 sloped open terrain points around Oreokastro / Kavala hills (normal Z between 0.80 and 0.96).
private _slopeFlat = 0;
private _slopeAdj = 0;
private _slopeN = 0;
for "_ix" from 0 to 19 do {
	for "_iy" from 0 to 19 do {
		if (_slopeN >= 30) exitWith {};
		private _pt = [4600 + _ix * 40, 21200 + _iy * 40, 0];
		if (surfaceIsWater _pt) then { continue };
		private _nz = (surfaceNormal _pt) select 2;
		if (_nz >= 0.80 && { _nz <= 0.96 } && { (nearestTerrainObjects [_pt, ["HOUSE","WALL","ROCK","TREE"], 10, false]) isEqualTo [] }) then {
			private _asl = [_pt select 0, _pt select 1, getTerrainHeightASL _pt];
			_slopeFlat = _slopeFlat + ([_asl, 0.60, false] call _cast6);
			_slopeAdj = _slopeAdj + ([_asl, 0.60, true] call _cast6);
			_slopeN = _slopeN + 1;
		};
	};
};
diag_log format ["[BCOMBAT_TEST] INFO probe_altis slopes n=%1 flat_blocked=%2/%3 adj_blocked=%4/%3", _slopeN, _slopeFlat, _slopeN * 6, _slopeAdj];

// 2. Sample enterable houses in Sofia (25650, 21350) at h = 0.65, 0.85, 1.35.
private _houses = (nearestObjects [[25650, 21350, 0], ["House"], 150]) select { alive _x && { count (_x buildingPos -1) >= 2 } };
if (count _houses > 15) then { _houses resize 15; };
private _b65 = 0; private _b85 = 0; private _b135 = 0; private _slots = 0;
{
	{
		private _asl = AGLToASL _x;
		_b65 = _b65 + ([_asl, 0.65, true] call _cast6);
		_b85 = _b85 + ([_asl, 0.85, true] call _cast6);
		_b135 = _b135 + ([_asl, 1.35, true] call _cast6);
		_slots = _slots + 1;
	} forEach ((_x buildingPos -1) select [0, 3]);
} forEach _houses;
diag_log format ["[BCOMBAT_TEST] INFO probe_altis houses=%1 slots=%2 h065=%3/%6 h085=%4/%6 h135=%5/%6", count _houses, _slots, _b65, _b85, _b135, _slots * 6];

[true, "probe completed"] call BCT_assertTrue;
[[_unit, group _unit]] call BCT_cleanup;
bcombat_degradation_distance = _savedDegrade;
bcombat_player_positions_until = -1;
```

### Probe 3: Ray cost and same-object reduction dry-run
- **Question it settles:** (1) What is the exact wall-clock cost (`ms/solve`) of Stage 1 (`4` known threats × `4` finalists) and Stage 2 (`+ 6` arc rays × `4` finalists) on a `16`-wall scene? (2) On a `16`-wall scene with a flanker, how often does `cover_eval_outdoor`'s 1-point-per-object rule discard a centre slot that was safer than the wall's winning end slot?
- **How often:** `3` repeats on VR (`--no-build -k test_probe_exposure_cost --repeat 3`, quiet machine).
- **What results mean what:** If Stage 2 adds `<= 1.5 ms/solve`, proceed with `6` arc rays and `4` finalists without a frame cap; if `> 2.0 ms/solve`, cut to `4` arc rays (`±25°, ±60°`) or `3` finalists and add the frame budget. If same-object reduction discards a strictly double-screened centre slot on `> 25%` of flanked walls, include Stage 2b right behind Stage 2.

```sqf
// test_probe_exposure_cost.sqf
private _savedDegrade = bcombat_degradation_distance;
private _savedRadius = +bcombat_cover_radius;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

private _base = [4000, 4000, 0];
private _cleanup = [];
for "_i" from 0 to 15 do {
	private _ang = _i * 22.5;
	private _r = 6 + 6 * (_i mod 3);
	private _w = createVehicle ["Land_Stone_8m_F", _base vectorAdd [_r * sin _ang, _r * cos _ang, 0], [], 0, "CAN_COLLIDE"];
	_w setDir _ang;
	_cleanup pushBack _w;
};
private _u = [west, _base] call BCT_spawnUnit;
private _e0 = [east, _base vectorAdd [0, 100, 0]] call BCT_spawnUnit;
private _others = [[60, 80, 0], [-60, 80, 0], [90, 10, 0], [-90, 10, 0]] apply { [east, _base vectorAdd _x] call BCT_spawnUnit };
_cleanup append ([_u, _e0, group _u, group _e0] + _others + (_others apply { group _x }));
{ _x allowDamage false; _x disableAI "ALL"; } forEach ([_e0] + _others);
_u allowDamage false;
_u disableAI "PATH";
(group _u) setBehaviour "COMBAT";
(group _u) setCombatMode "YELLOW";
{ [_x, 8] call BCT_waitUnitInit; } forEach ([_u, _e0] + _others);
{ _u reveal [_x, 4]; } forEach ([_e0] + _others);
sleep 1;

private _threatASL = ([_u, _e0] call bcombat_fnc_get_threat_anchor) select 1;
private _otherASLs = _others apply { ([_u, _x] call bcombat_fnc_get_threat_anchor) select 1 };
private _pool = [_u, _e0, 40, 25, [], [[true, _threatASL, 0], 40, []], [getPosASL _u, [true, _threatASL, 0]]] call bcombat_fnc_cover_collect;
private _cands = ((_pool select 4) select [0, 4]) apply { AGLToASL ((_x select 1) select 0) };
private _n = 50;

private _tBase0 = diag_tickTime;
isNil {
	for "_k" from 1 to _n do {
		[_u, _e0, [40, 25], [], [[true, _threatASL, 0], 40, []], "fight"] call bcombat_fnc_find_cover_pos;
	};
};
private _msBase = (diag_tickTime - _tBase0) * 1000 / _n;

private _tKn0 = diag_tickTime;
isNil {
	for "_k" from 1 to _n do {
		{
			private _p = _x vectorAdd [0, 0, 0.95];
			{ [_x, _p, _u, objNull] call bcombat_fnc_is_hard_occluded; } forEach _otherASLs;
		} forEach _cands;
	};
};
private _msKnown = (diag_tickTime - _tKn0) * 1000 / _n;

private _tArc0 = diag_tickTime;
isNil {
	for "_k" from 1 to _n do {
		{
			private _p = _x vectorAdd [0, 0, 0.95];
			private _dir0 = (_x getDir (ASLToAGL _threatASL));
			{
				private _a = _dir0 + _x;
				private _end = _p vectorAdd [8 * sin _a, 8 * cos _a, 0];
				_end set [2, (_p select 2) max ((getTerrainHeightASL _end) + 0.95)];
				[_end, _p, _u, objNull] call bcombat_fnc_is_hard_occluded;
			} forEach [-90, -55, -25, 25, 55, 90];
		} forEach _cands;
	};
};
private _msArc = (diag_tickTime - _tArc0) * 1000 / _n;

diag_log format ["[BCOMBAT_TEST] INFO probe_cost cands=%1 base=%2ms known4x4=%3ms arc6x4=%4ms totalExtra=%5ms",
	count _cands, _msBase toFixed 3, _msKnown toFixed 3, _msArc toFixed 3, (_msKnown + _msArc) toFixed 3];

[true, "probe completed"] call BCT_assertTrue;
[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDegrade;
bcombat_cover_radius = _savedRadius;
bcombat_player_positions_until = -1;
```
