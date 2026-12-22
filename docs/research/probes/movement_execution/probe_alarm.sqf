// Which read shows a squad that Arma itself has alarmed, but nobody has ordered into COMBAT? bCombat is left out.
private _u = [west, [2000, 2000, 0]] call BCT_spawnUnit;
private _m = (group _u) createUnit ["B_Soldier_F", [2004, 1996, 0], [], 0, "NONE"];
(group _u) setBehaviour "AWARE";
private _s = [east, [2000, 2060, 0]] call BCT_spawnUnit;
{ _x allowDamage false } forEach [_u, _m, _s];
sleep 2;
private _say = { diag_log text format ["[TRACE] %1 behaviour %2 combatBehaviour unit %3 group %4", _this, behaviour _u, combatBehaviour _u, combatBehaviour group _u] };
"quiet" call _say;
(group _u) reveal [_s, 4];
for "_i" from 1 to 6 do { sleep 1; (format ["contact +%1 s", _i]) call _say };
[[_u, _m, _s]] call BCT_cleanup;
[["arm", "alarm"]] call MX_row;
true
