# How often the routines are used

For [the adoption of the corner routine and the blind hold](../../../plans/dev_adoption.md#how-often-the-routines-are-used). [use.py](use.py) reads the server logs of fights and gives one row for each stage between a cover hold and a round, a fight, by scene, and what most often stopped the holds that got no further.

```bash
python3 tools/run_tests.py ab --base master --head . -k bench_teamfight --repeat 10 --action-records both --action-trace
python3 -I docs/research/probes/routine_use/use.py .hemttout/test/ab/<run> [<run> ...]
```

- **It needs action records at level 2** (`--action-trace`) on the side that is read, for the holds and the seconds without a view. The stages, turns and looks are there at level 1 too.
- **A hold that ended while the fight ran** counts among the stages. The routine writes its "corner hold" line when it lets a hold go, so the holds still open at the end are missing. The row "cover holds" comes from the hold trace, which has them.
- **Setting out is not sitting down.** The "corner hold" line knows that he set out and that he finished a turn. Whether he arrived and whether he began one comes from the actions, for each hold of the trace, in the three rows below.
- **What stopped a hold** is the answer that was given most often at the last stage it reached, by the ticks of the routine. For holds with a turn it is how the routine ended.
- **Hits** are the observer's, of the soldier's own rounds between the start of a turn and a second after its end.
- `--side base` reads the other side.
