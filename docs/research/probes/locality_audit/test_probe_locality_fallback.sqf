// Needs --hc, and danger_trace.patch applied to the build. What is left of the danger fallback's pause (forceSpeed 0 for
// 4 to 8 s) when a soldier changes owner while it holds him, and what does the danger FSM do on the machine he left?
// Lone riflemen walk towards an armed, passive enemy, in scope and beyond the detail distance, where the fallback stops
// them to fire. Each is handed over the moment he is stopped, comes back when the fight is over, and is told to walk.
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 12, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _client = owner HC1;
[[], { call compile preprocessFileLineNumbers "tests\locality_recorder.sqf"; }] remoteExec ["call", 0];
private _count = 14;

private _pass = {
	params ["_name", "_origin", "_other"];
	private _lanes = [];
	private _enemies = [];
	for "_i" from 1 to _count do {
		private _at = [3000 + 90 * _i, 3000, 0];
		private _u = [west, _at] call BCT_spawnUnit;
		_u setDir 0;
		_u allowDamage false;
		_u allowFleeing 0;
		(group _u) setBehaviour "AWARE";
		(group _u) setCombatMode "YELLOW";
		private _e = [east, _at vectorAdd [0, 170, 0]] call BCT_spawnUnit;
		_e allowDamage false;
		_e setDir 180;
		{ _e disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "MOVE", "PATH", "FSM"];
		_e setUnitPos "UP";
		(group _e) setCombatMode "BLUE";
		_e hideObjectGlobal true;
		_enemies pushBack _e;
		_lanes pushBack [format ["pause#%1", _i], _u];
	};
	private _men = _lanes apply { _x select 1 };
	sleep 3;
	if (_origin != 2) then {
		{ (group _x) setGroupOwner _origin } forEach _men;
		[{ _men findIf { owner _x != _origin || { local _x } } < 0 }, 40, 0.1] call BCT_waitUntil;
		sleep 3;
	};
	[[_lanes], { _this call BCT_laWatch }] remoteExec ["call", 0];
	// The owner reports a soldier as soon as the fallback has stopped him.
	[[_men], {
		params ["_men"];
		{ _x setVariable ["BCT_fsm", []]; } forEach _men;
		{
			if (local _x) then {
				[_x] spawn {
					params ["_u"];
					private _until = diag_tickTime + 40;
					waitUntil { getForcedSpeed _u == 0 || { diag_tickTime > _until } };
					if (getForcedSpeed _u == 0) then { _u setVariable ["BCT_paused", true, true]; };
				};
			};
		} forEach _men;
	}] remoteExec ["call", 0];
	sleep 0.5;
	{ _x hideObjectGlobal false } forEach _enemies;
	{ (group _x addWaypoint [(getPosATL _x) vectorAdd [0, 400, 0], 0]) setWaypointType "MOVE"; } forEach _men;
	private _end = time + 45;
	private _sent = [];
	while { time < _end && { count _sent < _count } } do {
		{
			if (_x getVariable ["BCT_paused", false] && { !(_x in _sent) }) then {
				(group _x) setGroupOwner _other;
				_sent pushBack _x;
				diag_log text format ["[BCOMBAT_TEST] INFO locality pass=%1 lane=%2 sent t=%3", _name, _lanes select _forEachIndex select 0, serverTime toFixed 2];
			};
		} forEach _men;
		sleep 0.03;
	};
	[{ _sent findIf { owner _x != _other } < 0 }, 40, 0.1] call BCT_waitUntil;
	sleep 2;
	{ deleteVehicle _x } forEach _enemies;
	// Longer than any pause the new owner may have started himself.
	sleep 10;
	private _read = {
		params ["_what"];
		{
			private _u = _x;
			[[_u, _name, _lanes select _forEachIndex select 0, _what], {
				params ["_u", "_name", "_label", "_what"];
				[format ["[BCOMBAT_TEST] INFO locality pass=%1 at=%2 lane=%3 on=%4 local=%5 cap=%6 pos=%7 beat=%8 fsm=%9", _name, _what, _label, ["client", "server"] select isServer,
					local _u, getForcedSpeed _u, (getPosATL _u) apply { round _x }, _u getVariable ["BCT_beat", []], (_u getVariable ["BCT_fsm", []]) select [0, 12]]] remoteExec ["diag_log", 2];
			}] remoteExec ["call", 0];
		} forEach _men;
		sleep 0.5;
	};
	["before the return"] call _read;
	{ (group _x) setGroupOwner _origin } forEach _sent;
	[{ _sent findIf { owner _x != _origin } < 0 }, 40, 0.1] call BCT_waitUntil;
	sleep 12;
	["12 s after the return"] call _read;
	private _from = _men apply { getPosATL _x };
	[[_men], { { if (local _x) then { (group _x) setCurrentWaypoint [group _x, 0]; _x doMove ((getPosATL _x) vectorAdd [60, 0, 0]); }; } forEach (_this select 0); }] remoteExec ["call", _origin];
	sleep 15;
	["told to walk"] call _read;
	{
		diag_log text format ["[BCOMBAT_TEST] INFO locality pass=%1 result lane=%2 handed over=%3 walked=%4", _name, _x select 0, (_x select 1) in _sent, round ((_x select 1) distance2D (_from select _forEachIndex))];
	} forEach _lanes;
	[[_name], { _this call BCT_laReport }] remoteExec ["call", 0];
	sleep 3;
	[_men] call BCT_cleanup;
	sleep 1;
};
["server", 2, _client] call _pass;
["client", _client, 2] call _pass;
