// Does a very low speed cap hold a soldier as firmly as zero? A soldier walks to a place 100 m away, or stands and is ordered there.
// Half way through the cap is set for 6 s and lifted again. FO_params: [copies].
// A line per lane: cap, "walking" or "standing", metres in the first second of the cap, metres in the five after it, seconds after the
// lift until he had gone 1 m, and the animations seen in the last four seconds of the cap.
FO_params params [["_copies", 12]];
private _lanes = [];
{
	private _cap = _x;
	{
		for "_i" from 1 to _copies do {
			private _k = count _lanes;
			private _at = [400 + 240 * (_k % 28), 400 + 300 * floor (_k / 28), 0];
			private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _at, [], 0, "CAN_COLLIDE"];
			_u setDir 90; (group _u) setBehaviour (["AWARE", "COMBAT"] select (_i % 2));
			if (isClass (configFile >> "CfgPatches" >> "bcombat")) then { _u setVariable ["bcombat_init_done", true]; };
			_lanes pushBack [_cap, _x, _u, [], []];
		};
	} forEach ["walking", "standing"];
} forEach [0, 0.01];
sleep 3;
{ if (_x select 1 == "walking") then { (_x select 2) doMove ((_x select 2) getPos [100, 0]); }; } forEach _lanes;
sleep 6;
{ _x set [3, [getPosATL (_x select 2)]]; (_x select 2) forceSpeed (_x select 0); if (_x select 1 == "standing") then { (_x select 2) doMove ((_x select 2) getPos [100, 0]); }; } forEach _lanes;
sleep 1;
{ (_x select 3) pushBack getPosATL (_x select 2); } forEach _lanes;
sleep 1;
for "_i" from 1 to 20 do { sleep 0.2; { (_x select 4) pushBackUnique animationState (_x select 2); } forEach _lanes; };
{ (_x select 3) pushBack getPosATL (_x select 2); (_x select 2) forceSpeed -1; _x pushBack time; _x pushBack -1; } forEach _lanes;
private _until = time + 10;
while { time < _until } do {
	sleep 0.05;
	{ if (_x select 6 < 0 && { (_x select 2) distance2D ((_x select 3) select 2) > 1 }) then { _x set [6, time - (_x select 5)]; }; } forEach _lanes;
};
{
	(_x select 3) params ["_a", "_b", "_c"];
	diag_log text format ["[OC] %1", [_x select 0, _x select 1, (_a distance2D _b) toFixed 2, (_b distance2D _c) toFixed 2, (_x select 6) toFixed 2, _x select 4]];
} forEach _lanes;
true
