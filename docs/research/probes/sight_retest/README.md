# Probes: when Arma looks again

For [the report](../../sight_retest.md). Both run in the test mission with bCombat switched off and build their lanes with [corner_helpers.sqf](corner_helpers.sqf).

- [test_probe_sight_retest.sqf](test_probe_sight_retest.sqf) — time, metres and range, and what else might bring the test about.
- [test_probe_sight_body.sqf](test_probe_sight_body.sqf) — which point of the body is measured, by poses.

Copy all three into `tools/test_harness/bcombat_test.VR/tests/`, add the two probes' names to the list in `initServer.sqf`, and run

```sh
python3 tools/run_tests.py --pool -k test_probe_sight --timeout 600 --save-log LOG
grep '\[PSR\]' LOG
```

Each line carries one lane. Its fields are named in the head of the file. Do not commit the copies.
