# Reproduce the Codex ATTACK comparison

[Report](../../attack_tactical_authority_codex.md) · [Implementation](../../../plans/attack_tactical_authority_codex.md) · [Harness](../../../../tools/AGENTS.md)

These are isolated, disposable VR missions. Use the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) first. Keep the mounted PBO separate from the checkout supplying the fixture. The [launcher](run_codex.py) uses the prior study's read-only Docker launcher at `8e6e85d` and the current repository harness. The [counter](count_codex.py) uses its verdict, input hash, build and engine checks. The observer never replaces production issuers with code from another revision. The two instrumented combined sets wrap the actual functions to time them. The four-way comparison uses owner events and physical polls without these timers. Issue-marker columns from the original reader are unused.

## Offline replay

From the extracted evidence directory with Python 3.10 or newer, leave assertions enabled. No server, network, installed game or Git history is required. The evidence includes the dependency snapshot under `original`. Open `index.html` directly with a modern browser. Choose an encounter and W0–W11 or click a soldier, scrub the slider, play or click an event. The map uses the last poll. Journal times can be more precise.

```sh
sha256sum --check --quiet SHA256SUMS
P=docs/research/probes/attack_tactical_authority_codex
D=$(mktemp -d)
python3 -B "$P/count_codex.py" . "$D/tables"
diff -ru tables "$D/tables"
python3 -B "$P/totals_codex.py" "$D/tables" > "$D/totals.txt"
diff totals.txt "$D/totals.txt"
python3 -B "$P/view_codex.py" .
```

Regenerating the viewer rewrites `index.html`. Use an extracted copy. Python or zlib versions can change compression. The raw inputs stay untouched. The generation script uses the previous study's HTML and per-mission compressor, changes case identities and bookmarks, and maps the violet band to an observed 0.01 m/s cap. A recorded speed alone cannot identify its author.

## Live replay

In the delivered checkout use an empty output directory and the same Arma 2.22.154089 server, CBA 3.20.0.261124 and HEMTT 1.22.0. The launcher packs isolated overrides. Git refs build through the harness cache. Start with one worker and use the scheduler. Repeat trajectories will vary. The original assignments and exact injected files are in each set's `plan.json` and `inputs`. `sets.txt` maps the directory to the arm, revision and required PBO hash. Native rows carry the unused parent pin and require no mounted mod. To regenerate the private hold-only comparison apply the production diff of `e843f0a` to `ceb886e` in a disposable index, as below. A new commit identity is expected. The PBO digest must match.

```sh
P=docs/research/probes/attack_tactical_authority_codex
T=tmp/attack_tactical_authority_codex
mkdir -p "$T/original"
git archive 8e6e85d addons/main/lib docs/research/probes/attack_authority_openai docs/research/probes/server.sqf docs/research/probes/cover_departures/observe.sqf | tar -xf - -C "$T/original"
D=$(mktemp -d "$T/replay.XXXXXXXX")
mkdir "$D/data"
(
  export GIT_INDEX_FILE="$PWD/$D/hold.index"
  git read-tree ceb886e
  git diff 26ea73a e843f0a -- addons/main | git apply --cached
  git commit-tree "$(git write-tree)" -p ceb886e -m 'Hold only comparison'
) > "$D/hold.sha"
base=8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94
play=ccaa58bab9a7631c56ea24e119068ef7999e6e95736c56a113b4edabf0f1746e
python3 -B "$P/run_codex.py" ceb886e "$base" "$D/data" native 39 screen_RED_return --repeat 4
python3 -B "$P/run_codex.py" ceb886e "$base" "$D/data" detail 39 screen_RED_return --repeat 4
python3 -B "$P/run_codex.py" ceb886e "$base" "$D/data" detail 52 screen_RED_pulse --repeat 6
python3 -B "$P/run_codex.py" ceb886e "$base" "$D/data" detail 52 screen_RED_travel --repeat 8
python3 -B "$P/run_codex.py" ceb886e "$base" "$D/data" detail 53 trip_base_hop trip_slow_hop trip_zero_hop trip_blue_hop trip_base_native --repeat 3
python3 -B "$P/run_codex.py" a5a92aa "$play" "$D/data" detail 53 trip_led_hop trip_led_native trip_base_hop trip_base_native --repeat 3
python3 -B "$P/run_codex.py" a5a92aa "$play" "$D/data" detail 28 trip_guard_native --repeat 3
python3 -B "$P/run_codex.py" a5a92aa "$play" "$D/data" detail 55 trip_recover_native --repeat 4
python3 -B "$P/run_codex.py" a5a92aa "$play" "$D/data" detail 130 field_RED_route_sustain_short field_RED_free_live_short field_YELLOW_route_sustain_short --repeat 3
```

Use the same 55 s withdrawal on the parent and `2491600`. For other field arms change all three final suffixes and the matching Git revision and PBO hash. Use `parent` for the pinned parent, `travel` for `26ea73a`, `hold` for the disposable snapshot, `both` for `e843f0a`, `final` for `2491600` and `short` for `a5a92aa`. The original label `final` predates the withdrawal finding. The two last labels include timing wrappers. The early player pilot `a45f41da6e` has the player predicate stub in every lane, even nominal base lanes. Its reader tags all of them as `ledPilot`. Use the corrected mixed run for arm comparisons. For historical byte-identical overrides use the launcher's `--frozen /absolute/extracted/data/SET` option with trusted inputs. For each new folder record one line in `$D/sets.txt` with its basename, display label, full gameplay commit and PBO SHA-256 separated by spaces. Pass `"$D" "$D/tables"` to the counter. Run viewer generation on field sets.

## What to measure

- `screen_RED_return` reproduces the earlier eight rotated four-man groups. A stopped subordinate engages, gets a command at 12 s, optionally follows the leader at 17 s and loses the opponent at 23 s. `screen_RED_pulse` substitutes the [mode test](pulse_codex.sqf) at 17 s. `screen_RED_travel` adds a ten-second approximation of cover travel targeting locks, cleared watch and speed 20. None of these eight lanes installs a bCombat hold. The 18 m lateral goal is hypothetical for private, STOP and unmask controls. Only compare distance in movement lanes.
- `trip` uses real cover tasks starting at 10 s. Incoming fire is the scripted request type. Normal trips turn RED before launch in lanes 0–1, at 10.65 s in 2–3 and at 19 s in 4–7. The late group gets low or tall cover, with fire requested in 5 and 7, personal Move in 6 and 7. The artificial [hold interventions](hold_codex.sqf) are diagnostic only. They can conflict with a fire pause and are never installed by the candidate. The player predicate is a stub, without a human leader.
- The [permission probe](guard_codex.sqf) overrides suppression during the actual first call and attaches controlled preconditions to eight actors already on ATTACK. The offline counter checks all eight outcomes, the restored modes and the changed speed. The reconsideration case supplies the trigger directly. It does not force a preceding failure.
- [Withdrawal](loss_codex.sqf) starts all eight in RED. A far screen hides the relocated opponent at 20 s. Keep the original wall in half. Remove obstructions at 43 s. Record first personal view, motion and firing by phase. Keep both 8 and 18 m lanes. `blind` means no simultaneous confirmed view under this observer.
- Field missions last 130 s, full detail on west. Count first 80 s, private Move at 80 s, change of route at 90 s, opponents removed at 96 s. The [additional reader](field_codex.py) reports close and protected arrival within 15 s, ending on the next claim, death or 80 s. Hold and whole-field times use left-hand polls. Use times and conditional denominators together. `authority.csv` includes both pauses and releases. Read `back` only after an interruption. The [timers](time_codex.sqf) nest, include observation, and have coarse resolution.
