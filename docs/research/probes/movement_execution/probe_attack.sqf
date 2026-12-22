// A RED subordinate already in an engine ATTACK is sent 14 m sideways. What moves him, and does the ATTACK survive?
call compile preprocessFileLineNumbers "arms.sqf";
private _arms = [
	["moveTo", { params ["_u", "_g"]; _u moveTo _g; }],
	["doMove", { params ["_u", "_g"]; _u doMove _g; }],
	["steerOnly", { params ["_u", "_g"]; [_u, _g, true] call MX_steer; }],
	["moveToSteer", { params ["_u", "_g"]; _u moveTo _g; [_u, _g, true] call MX_steer; }]
];
MX_steer = {
	params ["_u", "_g", "_any"];
	[{
		params ["_s", "_h"];
		_s params ["_u", "_g"];
		if (isNull _u || { ((_u getVariable "MX_rec") get "arrive") >= 0 }) exitWith { [_h] call CBA_fnc_removePerFrameHandler };
		_u setDestination [_g, "LEADER DIRECT", false];
	}, 0, [_u, _g]] call CBA_fnc_addPerFrameHandler;
};
private _all = [];
private _lanes = [];
for "_i" from 0 to 11 do {
	private _base = [1000 + (_i mod 4) * 1900, 1000 + floor (_i / 4) * 2000, 0];
	private _grp = createGroup [west, true];
	for "_j" from 0 to 3 do {
		private _m = _grp createUnit ["B_Soldier_F", _base vectorAdd [_j * 4, 0, 0], [], 0, "NONE"];
		_m allowDamage false; _m allowFleeing 0; _m setDir 0;
		_all pushBack _m;
	};
	(leader _grp) disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	private _e = [east, _base vectorAdd [4, 90, 0]] call BCT_spawnUnit;
	_e allowDamage false; _e disableAI "FIREWEAPON"; _e disableAI "MOVE"; _e setUnitPos "UP";
	_all pushBack _e;
	_grp reveal [_e, 4];
	_lanes pushBack [_grp, _e, (_i + _rotation) mod count _arms];
};
[{ (_lanes findIf { (units (_x select 0)) findIf { currentCommand _x == "ATTACK" } < 0 }) < 0 }, 25, 0.2] call BCT_waitUntil;
private _subjects = [];
{
	_x params ["_grp", "_e", "_arm"];
	private _u = ((units _grp) select { _x != leader _grp && { currentCommand _x == "ATTACK" } }) param [0, objNull];
	if (!isNull _u) then {
		private _g = (getPosATL _u) vectorAdd [14 * ([-1, 1] select (_forEachIndex mod 2)), 0, 0];
		private _rec = [_u, _g] call MX_observe;
		[_u] call MX_base;
		[_u, _g] call ((_arms select _arm) select 1);
		_subjects pushBack [_rec, (_arms select _arm) select 0];
	};
} forEach _lanes;
sleep _window;
{ _x params ["_rec", "_name"]; [_rec, [["arm", _name]]] call MX_result; } forEach _subjects;
[_all] call BCT_cleanup;
true
