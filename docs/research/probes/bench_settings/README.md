# What settings a benchmark ran with, and what that changes

[Plan and results](../../../plans/bench_shipped_defaults.md) · [Test guide](../../../../tools/AGENTS.md)

| File | Question |
| --- | --- |
| `probe_ab.py` | Runs `run_tests.py ab` with one of the two observers below in every worker mission |
| `observer.sqf` | What does every setting, the environment and a soldier's effective skill read during a benchmark, and which bCombat functions does the benchmark replace? `[BSD]` lines |
| `paths.sqf` | Which paths do a benchmark's soldiers enter: danger queue, cover search, hearing, incoming fire, the fallback's stop to fire? `[BSP]` lines, and what comparing the settings costs in `[BSP_COST]` |
| `paths_table.py` | The table of two such runs, with the detail distance at its default and off |
| `compare_settings.py` | Which measures differ between two runs of one build with different settings? |

```sh
python3 docs/research/probes/bench_settings/probe_ab.py paths.sqf ab --base REF --head REF -k bench_stride -j 2
python3 docs/research/probes/bench_settings/probe_ab.py paths.sqf ab --base REF --head REF -k bench_stride -j 2 --force-setting bcombat_degradation_distance=-1
python3 -I docs/research/probes/bench_settings/paths_table.py DEFAULT_RUN FULL_DETAIL_RUN
```

`compare_settings.py` wants two runs of the same build, launched at the same moment with the same options and the same `--order-seed`, differing only in `--force-setting`. Each run is then its own same-build control. The analyzers refuse such a pair on purpose. Everything needs Python alone.

An observed run's manifest does not say that an observer was in it. Use these runs for counts, never as a reference for a stock run.
