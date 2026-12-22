// Suite reliability probe: delete empty groups left behind, then log what is left.
diag_log text format ["[zz probe] groups before %1", allGroups apply { [str _x, side _x, count units _x] }];
{ if (count units _x == 0) then { deleteGroup _x; }; } forEach allGroups;
sleep 0.5;
diag_log text format ["[zz probe] groups after %1", allGroups apply { [str _x, side _x, count units _x] }];
