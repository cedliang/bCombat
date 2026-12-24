# Do the two copies of one build differ?

[Report](../../pair_symmetry.md). `pair_symmetry.py` reads finished `tools/run_tests.py ab` runs, needs no server and changes nothing.

```sh
# Every same-build fight below these folders, with the four runs in which the lean was noticed read apart
python3 -I pair_symmetry.py --find <main checkout> <folder of other worktrees> \
  --seen ab1-b3e885632a70,ab1-ebda852ca8d0,ab1-1a880caa063f,ab1-093312a11c25 --by-run
python3 -I pair_symmetry.py --find ... --seen ... --fps 30          # one frame cap
python3 -I pair_symmetry.py --find ... --seen ... --order-of-any-build              # launch order, 1,301 pairs
python3 -I pair_symmetry.py --find ... --seen ... --order-of-any-build --second up  # by which mission came up later
python3 -I pair_symmetry.py --find ... --bench first_contact --always ''            # the ambush
```

`--find` looks for `.hemttout/test/ab/` below each folder. The raw runs are not in the repository, so a later count finds other runs and gives other totals. Read by name what a new shelf run shows with the older ones as the rest: `--seen <its run IDs>`.
