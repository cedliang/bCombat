# Arms that are truly Arma's

For [the report](../../true_arma_arms.md). Benchmarks run unchanged on several builds, with bCombat off, and on servers without mods, all at the same moment.

- `run.py ARM@SCENE ... --blocks N` launches the servers. Its header describes arms, scenes and options. It needs `origin/claude/combat_handback` and `origin/claude/fallback_scope` fetched.
- `observer.sqf` is added to every mission. It records rounds, hits, positions and each spell at forced speed 0, and says which of them the danger fallback issued. It issues no command.
- `plain.sqf` is added where nobody runs bCombat. Without the mod it supplies empty stand-ins for the names the benchmarks read.
- `read_arms.py holds|arms|diff` reads the logs, and `record.py` recounts the hand-back's archived rows.
