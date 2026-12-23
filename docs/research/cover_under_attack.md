# Cover moves under Arma's own attack order

[Research queue](README.md) · Last updated 2026-12-24 · Tested ref `a5bbf36` (`claude/test_reliability`) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) Linux x64 dedicated, CBA 3.20.0.261124 · [Probe and readers](probes/cover_under_attack/README.md)

## Criteria, written before the runs they judge

**Candidates on the test's own soldiers.** `test_attack_cover` K1, 16 fresh missions an arm (8 at 30 fps, 8 at 60), about 144 soldiers an arm. Four arms run at the same moment: the build as it is, twice; the `moveTo` repeated as soon as the plan leaves the spot ("again"); the `ATTACK` interrupted at the start of every native cover leg ("pulse").

- **Better:** at least 10 points more arrivals than the two unchanged arms pooled, Fisher p under 0.01, and the unchanged arms less than 10 points apart.
- **Harm** (from the controlled lanes, where the enemy stays in view): the median of rounds fired in the 35 s from the order more than 10% lower, or the first shot after the move more than 1 s later.
- **Worth building** only if it is better, does no harm, and the share of cover moves in fights that it can change is not a rounding error. The fights already read say that 25 of 2569 cover moves (1%) used a `moveTo` under an `ATTACK` and did not arrive for another reason than death.
