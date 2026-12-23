# Arms that are truly Arma's

For [the report](../../true_arma_arms.md). Benchmarks run unchanged on several builds, with bCombat off, and on servers without mods, all at the same moment.

- `run.py ARM@SCENE ... --blocks N` launches the servers. Its header describes arms, scenes and options. It needs `origin/claude/combat_handback` and `origin/claude/fallback_scope` fetched.
- `observer.sqf` is added to every mission. It records rounds, hits, positions and each spell at forced speed 0, and says which of them the danger fallback issued. It issues no command.
- `plain.sqf` is added where nobody runs bCombat. Without the mod it supplies empty stand-ins for the names the benchmarks read.
- `read_arms.py holds|arms|pooled|diff|cross` reads the logs. `cross` compares an arm in a hand-back scene with another in its `_vanilla` twin. `record.py` recounts the hand-back's archived rows by whether the squad walked on or turned back.

The second ambush, for example. Builds are named by arm in the launcher's header, and a repeated arm is the same-build control:

```sh
python3 docs/research/probes/true_arma_arms/run.py old@ambush old@ambush handback@ambush handback@ambush \
  old@ambush_plain old@ambush_plain true@ambush_plain true@ambush_plain \
  none@ambush_plain true-off@ambush_plain old-off@ambush_plain --blocks 6 --jobs 8 --first 0 --name ambush
python3 -I docs/research/probes/true_arma_arms/read_arms.py cross handback true .hemttout/test/true_arma_arms/taa-ambush-*
```

`after` and `after_plain` take the same arms. `contact` and `lull` ran `old`, `true` (two copies each), `none`, `true-off` and `old-off`. `hidden` ran `old` and `handback`, two copies each.
