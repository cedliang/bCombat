// When does Arma look again whether a soldier can see a man? bCombat off, an enemy who stands still and does not fire.
// A lane: a block, a soldier behind its corner, an enemy along its far face. The soldier first stands in the open and sees him
// ("seen") or is told of him where he hides ("told"). He is then put behind the corner, the last test finds nobody, and _hide seconds
// later he is put _d metres past the corner, or something else happens as well (_do). From there on checkVisibility from his eye is 1.
// One line a lane: [PSR] case|what|range|hide|past the edge|metres from the hidden place|seconds until his own sight is renewed|
// the same from the last test|checkVisibility 0.2 s after he came out. -1: not within the time.
call compile preprocessFileLineNumbers "tests\corner_helpers.sqf";
private _saved = bcombat_enable;
bcombat_enable = false;
{
	_x params ["_case", "_reps", "_cells"];
	private _lanes = [];
	private _all = [];
	private _n = 0;
	for "_rep" from 1 to _reps do {
		{
			_x params ["_prior", "_hide", "_d", ["_do", "nothing"], ["_range", 60]];
			private _origin = [2500 + 45 * (_n mod 18), 2500 + 260 * floor (_n / 18), 0];
			_n = _n + 1;
			_all append ((["corner", _origin, 1] call BCT_cornerBuild) + ([_origin, _range] call BCT_cornerScreen));
			private _hid = [_origin, 1, -0.45, -1.3] call BCT_cornerAt;
			private _from = [_hid, [_origin, 1, 2, -1.3] call BCT_cornerAt] select (_prior == "seen");
			private _where = [_origin, 1, 2, _range] call BCT_cornerAt;
			private _u = [west, ASLToATL _from] call BCT_spawnUnit;
			private _e = [east, ASLToATL _where] call BCT_spawnUnit;
			{
				_x allowDamage false;
				_x allowFleeing 0;
				(group _x) setCombatMode "BLUE";
				(group _x) setBehaviour "COMBAT";
			} forEach [_u, _e];
			_u setPosASL _from;
			_u setDir 0;
			_e setPosASL _where;
			_e setDir 180;
			{ _u disableAI _x } forEach ["MOVE", "PATH", "FSM", "AUTOCOMBAT", "COVER"];
			{ _e disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM", "COVER", "AUTOCOMBAT"];
			_u setUnitPos "MIDDLE";
			_e setUnitPos "UP";
			switch (_do) do {
				case "spot skills 1": { { _u setSkill [_x, 1] } forEach ["spotTime", "spotDistance", "general"]; };
				case "spot skills 0.1": { { _u setSkill [_x, 0.1] } forEach ["spotTime", "spotDistance", "general"]; };
			};
			_all append [_u, _e];
			_lanes pushBack createHashMapFromArray [["prior", _prior], ["hide", _hide], ["d", _d], ["do", _do], ["range", _range], ["o", _origin], ["u", _u], ["e", _e],
				["hid", _hid], ["seen", -1]];
		} forEach _cells;
	};
	sleep 5;
	{ (_x get "u") reveal [_x get "e", 4]; } forEach _lanes;
	sleep 1;
	private _t0 = time;
	isNil { { (_x get "u") setPosASL (_x get "hid"); } forEach _lanes; };
	private _end = _t0 + selectMax (_lanes apply { _x get "hide" }) + 22;
	while { time < _end } do {
		isNil {
			{
				private _lane = _x;
				private _u = _x get "u";
				private _e = _x get "e";
				private _last = (_u targetKnowledge _e) select 2;
				if !("outAt" in _x) then {
					if (time < _t0 + (_x get "hide")) exitWith {};
					_x set ["outAt", time];
					private _out = [_x get "o", 1, _x get "d", -1.3] call BCT_cornerAt;
					_u setPosASL _out;
					switch (_x get "do") do {
						case "CHECKVISIBLE off and on": { _u disableAI "CHECKVISIBLE"; [{ _this enableAI "CHECKVISIBLE" }, _u, 0.2] call CBA_fnc_waitAndExecute; };
						case "TARGET off and on": { { _u disableAI _x } forEach ["TARGET", "AUTOTARGET"]; [{ _this enableAI "TARGET"; _this enableAI "AUTOTARGET"; }, _u, 0.2] call CBA_fnc_waitAndExecute; };
						case "reveal": { _u reveal [_e, 4]; };
						case "forgetTarget, reveal": { (group _u) forgetTarget _e; [{ (_this select 0) reveal [_this select 1, 4] }, [_u, _e], 0.1] call CBA_fnc_waitAndExecute; };
						case "doTarget": { _u doTarget _e; };
						case "doWatch": { _u doWatch _e; };
						case "new group": { [_u] joinSilent (createGroup west); };
						case "simulation off and on": { _u enableSimulation false; [{ _this enableSimulation true }, _u, 0.1] call CBA_fnc_waitAndExecute; };
						case "he turns": { _u setDir 60; };
						case "he fires": { _u forceWeaponFire [currentWeapon _u, "Single"]; };
						case "he goes to and fro": {
							for "_k" from 1 to 6 do { [{ (_this select 0) setPosASL (_this select 1) }, [_u, [_x get "hid", _out] select (_k mod 2 == 0)], 0.4 * _k] call CBA_fnc_waitAndExecute; };
						};
						case "enemy moves 1 m": { _e setPosASL ((getPosASL _e) vectorAdd [1, 0, 0]); };
						case "enemy moves 2 m": { _e setPosASL ((getPosASL _e) vectorAdd [2, 0, 0]); };
						case "enemy kneels": { _e setUnitPos "MIDDLE"; };
						case "enemy turns": { _e setDir 90; };
						case "enemy fires": { _e forceWeaponFire [currentWeapon _e, "Single"]; };
					};
				} else {
					if ((_x get "seen") < 0 && { _last > (_x get "outAt") }) then { _x set ["seen", time - (_x get "outAt")]; };
					if (!("vis" in _x) && { time > (_x get "outAt") + 0.2 }) then { _lane set ["vis", [_u, "VIEW", _e] checkVisibility [eyePos _u, eyePos _e]]; };
				};
			} forEach _lanes;
		};
		sleep 0.01;
	};
	{
		private _seen = _x get "seen";
		diag_log text format ["[PSR] %1|%2 %3|%4|%5|%6|%7|%8|%9|%10", _case, _x get "prior", _x get "do", _x get "range", _x get "hide", _x get "d", ((_x get "d") + 0.45) toFixed 2, _seen toFixed 2,
			(if (_seen < 0) then { -1 } else { _seen + (_x get "outAt") - _t0 }) toFixed 2, (_x getOrDefault ["vis", -1]) toFixed 2];
	} forEach _lanes;
	[count (_lanes select { "vis" in _x }), count _lanes, _case + ": every lane was run"] call BCT_assertEqual;
	[_all] call BCT_cleanup;
	{ if (!isNull _x) then { deleteVehicle _x } } forEach _all;
	sleep 1;
} forEach [
	["way and time", 2, [["seen", 3, 0.2], ["seen", 3, 0.5], ["seen", 3, 1], ["seen", 3, 1.5], ["seen", 8, 0.7], ["seen", 10, 0.2], ["seen", 10, 0.5], ["seen", 12, 0.2], ["seen", 14, 0.2], ["seen", 16, 0.2],
		["told", 3, 0.2], ["told", 3, 0.5], ["told", 3, 1.5], ["told", 10, 0.2], ["told", 10, 0.5], ["told", 10, 1.5]]],
	["range", 2, [15, 30, 40, 48, 52, 56, 90, 120, 180] apply { ["seen", 3, 0.2, "nothing", _x] }],
	["what else", 2, ["nothing", "CHECKVISIBLE off and on", "TARGET off and on", "reveal", "forgetTarget, reveal", "doTarget", "doWatch", "new group", "simulation off and on", "he turns", "he fires",
		"he goes to and fro", "spot skills 1", "spot skills 0.1", "enemy moves 1 m", "enemy moves 2 m", "enemy kneels", "enemy turns", "enemy fires"] apply { ["seen", 3, 0.2, _x] }]
];
bcombat_enable = _saved;
