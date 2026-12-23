// Suite reliability probe: log every group before the next test.
diag_log text format ["[zz probe] groups %1", allGroups apply { [str _x, side _x, count units _x, count waypoints _x, behaviour leader _x, combatMode _x, isNull leader _x] }];
diag_log text format ["[zz probe] dead %1 units %2 agents %3", count allDeadMen, count allUnits, count agents];
