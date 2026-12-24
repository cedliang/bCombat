// The village of bench_teamfight as its builder sets it up: is every house entered and left? For each place in each house one soldier goes in from
// open ground and one comes out. Nobody fights. RG_only=[0]; for the way
// out alone and [1] for the way in. Left under 3 m counts as there: eight share one goal outside. Run with --world VR.
{ private _a = _x; { _a setFriend [_x, 1] } forEach [west, east, resistance] } forEach [west, east, resistance];
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";
private _o = [2000, 2000, 0];
([_o] call BTF_buildVrVillage) params ["_objs"];
private _rows = [];
{
	private _h = _x; private _n = _forEachIndex;
	{
		private _p = _forEachIndex;
		if (_p > 7) then { continue };
		private _far = (getPosATL _h) findEmptyPosition [14, 28, "B_Soldier_F"]; _far set [2, 0];
		{ _rows pushBack [objNull, typeOf _h, "h" + str _n, _p, _x, [_far, _h buildingPos _p] select _x, -1, [_h buildingPos _p, _far] select _x] } forEach (missionNamespace getVariable ["RG_only", [0, 1]]);
	} forEach (_h buildingPos -1);
} forEach (_objs select { (_x buildingPos -1) isNotEqualTo [] });
sleep 10;
{ private _u = [[west, east, resistance] select (_forEachIndex mod 3), [100,100,0]] call BCT_spawnUnit; _u disableCollisionWith (_rows select ((_forEachIndex - 1) max 0) select 0); _u setPosASL (AGLToASL (_x select 7)); (group _u) setBehaviour "AWARE"; _u setSpeedMode "FULL"; _x set [0, _u] } forEach _rows;
sleep 4;
{ (_x select 0) doMove (_x select 5) } forEach _rows;
private _t = time;
while { time < _t + 90 } do { sleep 0.2; { if ((_x select 6) < 0 && { (_x select 0) distance2D (_x select 5) < 1.5 && { abs ((ASLToAGL getPosASL (_x select 0) select 2) - (_x select 5 select 2)) < 1 } }) then { _x set [6, time - _t] } } forEach _rows };
{ _x params ["_u", "_class", "_way", "_p", "_in", "_goal", "_took", "_from"]; (format ["W %1 %2 %3 %4 p%5 | %6 | %7", _class, _way, ["out", "in"] select _in, _took toFixed 0, _p, (_u distance _goal) toFixed 1, (_u distance _from) toFixed 1]) call RG_log } forEach _rows;
true
