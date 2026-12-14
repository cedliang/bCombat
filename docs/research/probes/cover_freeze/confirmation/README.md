# First contact on the playtested build

[Results and limits](../../../cover_freeze.md#confirmation-on-the-playtested-build) · [Original fixture](../README.md)

Use the [pinned checkout](../README.md#prepare-the-pinned-checkout) at `5354485` with both historical builds available. This follow-up uses the original server and harness with gameplay at `5354485` and `7ac415236db82c692bab7a3043800c60abc4d7a3`. The earlier candidate in the main study remains pinned separately. Original runs used Arma 3 2.22.154089 on Linux x64, CBA 3.20.0.261124 and full detail.

Run from that checkout with the [testing prerequisites](../../../../../.agents/skills/bcombat-testing/SKILL.md). Copy the scripts to a fresh directory. They read and write adjacent logs. The observer and restored writes exist only in disposable mission copies.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
p=docs/research/probes/cover_freeze
python3 -B "$p/test_readout.py"
out=$(mktemp -d)
cp "$p"/confirmation/*.py "$out"/
python3 -B "$p/launch.py" "$out/control" detail suddenOn --repeat 9
python3 -B "$p/launch.py" "$out/master-altis" detail suddenOn --altis --repeat 9
python3 -B "$out/replay.py" VR suddenOn 9 vr
python3 -B "$out/replay.py" Altis suddenOn 9 altis
python3 -B "$out/replay.py" VR suddenGroupOn 9 groups
python3 -B "$out/observe.py" suddenOn 4
python3 -B "$out/altischeck.py"
python3 -B "$out/observe.py" freshEarlyOn 4
python3 -B "$out/observe.py" freshOn 4
python3 -B "$out/addback.py" 9
python3 -B "$out/readout.py" --final
```

The final reader checks the panel counts, revisions, maps, rotations, nine subjects per mission and restored writes before dispatch. It prints the summary and produces `missions.csv` with log hashes and `lane-results.csv` with per-soldier observations. Retain the RPTs separately. To audit existing runs, copy the scripts beside the panel directories and run only the final command from the pinned checkout.

- The four main sets compare the live halt detector between builds on VR and Altis. The group panel uses `moveStand` with a two-second threshold instead.
- The two sudden-contact observer panels check the remaining confirmation helper and knowledge at travel entry. The extra 40 m VR encounters (`freshEarlyOn` and `freshOn`) have different conditions and later travel interventions. Compare only their pre-travel evidence. Keep them separate.
- The restoration panel rotates unchanged, hearing and incoming assignments within each mission. A `restore` event marks the experimental write. A `write` event marks the ordinary helper. Establish their order from the event ledger because a periodic sample can miss a same-frame change.
- Preserve rejected logs separately and repeat the same rotation. The original 70 accepted missions excluded one VR and two Altis controls with sampling or clock gaps of 202, 236 and 233 ms respectively, plus one group run with prior recognition. The exclusions and counts here are additional to the original investigation.
