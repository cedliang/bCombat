# Late pose after a claim

Replays the one trade in the [framework guards](../../../plans/framework_guards.md#the-pose-that-comes-late). [late_pose.sqf](late_pose.sqf) runs 120 soldiers, one pose each, in one VR mission. It uses the calls a framework makes and loads none.

1. In a disposable worktree of the build to measure, copy the probe to `tools/test_harness/bcombat_test.VR/tests/test_late_pose.sqf` and register `["test_late_pose", "tests\test_late_pose.sqf"]` beside the other tests in `initServer.sqf`.
2. Run `python3 tools/run_tests.py -k test_late_pose --timeout 300 --save-log late_pose.rpt`.
3. Each soldier logs one line. `up=true` means the hands-up move was playing 9 s after the claim, `moved` is the distance run on from the claim.

```sh
grep -o 'late=[-0-9.]* .*up=[a-z]*' late_pose.rpt | sed 's/r=.*up=/up=/' | sort | uniq -c
```

The pass verdict only says that the mission finished. Drop any soldier with `ok=false`, who never got into his stride. In the runs quoted there were none.
