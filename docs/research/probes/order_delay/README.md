# Probes: orders to move that are carried out late

Record: [order_delay.md](../../order_delay.md). Each launch is one mission and waits in the run queue by itself. The runner is that of [fire_order_release](../fire_order_release/run.py): `native` loads no mod at all, `bcombat` builds `--ref` (default `origin/master`).

```bash
P=docs/research/probes/order_delay
# Lanes, five missions an arm. The third parameter is the diagnosis: '', 'pause' or 'task'.
python3 $P/run.py native  orders.sqf --case native   --params "[6,20]"         --log out/orders-native-1.rpt
python3 $P/run.py bcombat orders.sqf --case mod      --params "[6,20,'']"      --log out/orders-mod-1.rpt
python3 $P/run.py bcombat orders.sqf --case modpause --params "[6,20,'pause']" --log out/orders-modpause-1.rpt
python3 $P/run.py bcombat orders.sqf --case modtask  --params "[6,20,'task']"  --log out/orders-modtask-1.rpt
python3 $P/read.py orders out/orders-*.rpt
# The repair (docs/plans/fire_pause_ownership.md): the same lanes on its build, and with its rule switched off
python3 $P/run.py bcombat orders.sqf --ref REV --case repaired --params "[6,20,'']"    --log out/orders-repaired-1.rpt
python3 $P/run.py bcombat orders.sqf --ref REV --case off      --params "[6,20,'off']" --log out/orders-off-1.rpt
# How firmly a speed cap of 0.01 holds a soldier, against 0
python3 $P/run.py native  caps.sqf --log out/caps.rpt

# Walks, three missions an arm
python3 $P/run.py bcombat walks.sqf --case mod          --params "['mod',240]"    --log out/walks-mod-1.rpt
python3 $P/run.py bcombat walks.sqf --case modraw       --params "['raw',240]"    --log out/walks-modraw-1.rpt
python3 $P/run.py native  walks.sqf --case native       --params "['raw',240]"    --log out/walks-native-1.rpt
python3 $P/run.py native  walks.sqf --case nativeUnseen --params "['rawFar',240]" --log out/walks-nativeUnseen-1.rpt
# What frees a soldier who has not moved after 2 s: 'moveTo', 'stop', 'near' or 'away'
python3 $P/run.py native  walks.sqf --case nativeAway --params "['raw',240,[1.8,0.03],'away']" --log out/walks-nativeAway-1.rpt
python3 $P/read.py walks out/walks-*.rpt

# Fights, eight missions a cell. The last parameter: the west defends.
python3 $P/run.py bcombat fight.sqf --case attack-bcombat --params "[140,'',false]" --log out/fight-attack-bcombat-1.rpt
python3 $P/read.py fight out/fight-*.rpt
# Fights without an order of the probe's, both sides with the mod: what the mod takes for one. Waypoints MOVE or SAD.
python3 $P/run.py bcombat fight.sqf --ref REV --case none --params "[180,'none',false,'MOVE']" --log out/none-1.rpt
grep "order given in a fight\|fire pause ended by an order" out/none-*.rpt
```

The case name is the column of the tables. Each probe describes its parameters and its output lines at its head. `[OD LATE]` and `[OW LATE]` lines hold the history of a slow soldier.
