# One feature on and off, in full detail

For [the report](../../far_away_decisions.md). One build, one arm for each feature switched off, all arms in the same blocks, one fresh mission a server.

- `run.py ARM@SCENE ... --blocks N` launches the servers. Its header describes arms and scenes. A mission that ran with other settings than its arm asks for fails.
- `off.sqf` switches off two things that have no setting: the search behind voluntary trips and the renewal of formation orders. For the test mission only.
- `observer.sqf` logs what each west soldier does every half second, every decision log entry and every task. It changes no decision.
- `read.py verdict` applies the criteria of the report. `diff`, `states`, `standing`, `stance` and `events` read the rest.
- `teamfight_standing.py` gives the same shares for a 24 against 24 panel.

**Replay from the checkout the study ran on.** On 24 December 2026 the checked-in `bench_stride` took the `contact` scene in: it sets full detail itself and has the contact lanes with walls as lanes 4 and 5, beside its old four. The `contact` patch of `run.py` rewrites the old file and stops with an assertion on the new one. A worktree of `5e212cc`, the merge that brought this probe to master, still has the file it expects.

```sh
cd docs/research/probes/far_away_decisions
python3 run.py on@contact on@contact initiative@contact trips@contact steady@contact strides@contact \
  strides+renewal@contact strides+renewal@contact strides+renewal+trips@contact --blocks 32 --seed 1 --name claims
python3 -I read.py diff steady on contact ../../../../.hemttout/test/far_away_decisions/fad-claims-* --lanes 0,1
```

An arm is named for what is switched **off**. `steady` is Keep Moving Under Fire off, and `strides+renewal` has neither long strides nor the renewal.
