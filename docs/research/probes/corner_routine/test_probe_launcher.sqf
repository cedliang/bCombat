// A held man, a vehicle and a launcher (docs/plans/corner_routine.md). Lanes a kilometre apart. Each soldier holds cover behind the
// corner of a house, a rifleman 40 m off along its far face, whom he knows by a report. When he sits hidden, eight seconds or more after
// his hold began, a vehicle with a crew that does nothing stands 80 m off on his open side, and he knows of it. First with the routine,
// then with bcombat_corner_routine off, then off with the soldier 1.7 m further out, where he has the rifleman in view all the time.
// The trace, once a second for 24 seconds: what he has in hand (r, L), whom Arma has given him as target (m, v, -) and whether his
// fire is held (d, .).
//   [CLV] ["on", "off" or "open", soldier, vehicle, side, state of the routine when it came; seconds from then until: his fire was his own, he had
//         the launcher in hand, the routine was over, the launch, it struck, his first rifle round at the vehicle; why the routine ended;
//         frames in which the timer lay on the launcher, longest stretch of them in s, rifle rounds at the vehicle, at the man, at
//         the man before it came; turns of the routine before and after it came; the trace]
// Then the timer on the launcher itself, bCombat off, in the open with the vehicle in view: held for ten seconds from when he has it in
// hand, or not.
//   [CLT] [held, vehicle; seconds from the launcher in hand until the launch, those after the release, launches, frames held, state of
//         the launcher's timer while held and one second later]
// Then the routine with the launcher put into his hands by script: in "hold", in the step to the corner, the step out and the step back.
//   [CLS] [state in which he got it, frames until the routine was over, why, frames of the timer on the launcher, seconds until the
//         launch, state of its timer at the end of the routine and one second later, last state of the routine, the trace]
private _saved = [bcombat_dev_body, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_grenades, bcombat_enable, bcombat_corner_routine];
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
call compile preprocessFileLineNumbers "tests\corner_helpers.sqf";
CL_n = 0;
CL_all = [];
CL_origin = { private _at = [700 + 1000 * (CL_n mod 7), 700 + 1000 * floor ((CL_n mod 49) / 7), 0]; CL_n = CL_n + 1; _at };
// A vehicle with its crew, far off until it is wanted.
CL_vehicle = {
	params ["_class", "_origin"];
	private _v = createVehicle [_class, _origin vectorAdd [-150, 150, 0], [], 0, "NONE"];
	createVehicleCrew _v;
	{ _x allowDamage false; _x disableAI "ALL"; CL_all pushBack _x; } forEach (crew _v);
	(group _v) setCombatMode "BLUE";
	_v allowDamage false;
	_v engineOn true;
	_v hideObjectGlobal true;
	CL_all pushBack _v;
	_v addEventHandler ["HitPart", {
		(_this select 0) params ["_target", "_shooter", "_round"];
		private _l = _target getVariable "CL_l";
		if (_shooter == (_l get "u") && { _round isKindOf "RocketCore" || { _round isKindOf "MissileCore" } } && { !("struck" in _l) }) then { _l set ["struck", time]; };
	}];
	_v
};
CL_soldier = {
	params ["_class", "_at"];
	private _u = [west, ASLToATL _at, _class] call BCT_spawnUnit;
	_u setPosASL _at;
	{ _u removeMagazines _x; } forEach (magazines _u select { _x isKindOf ["SmokeShell", configFile >> "CfgMagazines"] || { _x isKindOf ["HandGrenade", configFile >> "CfgMagazines"] } });
	_u allowDamage false;
	_u allowFleeing 0;
	_u setDir 0;
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_u addEventHandler ["Fired", {
		params ["_u", "_weapon", "", "", "", "", "_round"];
		private _l = _u getVariable "CL_l";
		if (_weapon == secondaryWeapon _u) exitWith {
			_l set ["launches", (_l get "launches") + 1];
			if !("launched" in _l) then { _l set ["launched", time]; };
		};
		_u setAmmo [_weapon, 30];
		private _dir = velocity _round;
		private _bearing = (_dir select 0) atan2 (_dir select 1);
		private _v = _l get "v";
		if ("cameAt" in _l && { abs ((((_bearing - (_u getDir _v)) + 540) mod 360) - 180) < 12 }) then {
			_l set ["atVehicle", (_l get "atVehicle") + 1];
			if !("rifleAt" in _l) then { _l set ["rifleAt", time]; };
		} else {
			private _key = ["before", "atMan"] select ("cameAt" in _l);
			_l set [_key, (_l get _key) + 1];
		};
	}];
	_u
};
CL_lane = {
	params ["_class", "_vehicle", "_mirror", ["_x0", -1.1]];
	private _origin = call CL_origin;
	CL_all append (["corner", _origin, _mirror] call BCT_cornerBuild);
	private _u = [_class, [_origin, _mirror, _x0, -1.7] call BCT_cornerAt] call CL_soldier;
	private _at = [_origin, _mirror, 2, 40] call BCT_cornerAt;
	private _e = [east, ASLToATL _at] call BCT_spawnUnit;
	_e setPosASL _at;
	_e allowDamage false;
	{ _e disableAI _x; } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM", "COVER", "SUPPRESSION", "AUTOCOMBAT"];
	_e setUnitPos "UP";
	(group _e) setCombatMode "BLUE";
	_u setVariable ["bcombat_disposition", 0.5];
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	doStop _u;
	private _v = [_vehicle, _origin] call CL_vehicle;
	private _l = createHashMapFromArray [["u", _u], ["e", _e], ["v", _v], ["origin", _origin], ["mirror", _mirror], ["class", _class], ["vehicle", _vehicle], ["launches", 0], ["atVehicle", 0], ["atMan", 0], ["before", 0], ["trace", ""], ["frames", 0], ["longest", 0]];
	_u setVariable ["CL_l", _l];
	_v setVariable ["CL_l", _l];
	CL_all append [_u, _e];
	_l
};
CL_hold = {
	params ["_l", ["_seconds", 70]];
	private _u = _l get "u";
	private _e = _l get "e";
	private _at = getPosATL _u;
	_u reveal [_e, 4];
	[_u, _at, "incoming fire", -1] call bcombat_fnc_cover_begin;
	[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
	[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
	[_u] call bcombat_fnc_cover_end_move;
	[_u, time + _seconds, time + _seconds, 4, _e] call bcombat_fnc_cover_hold_begin;
	(group _u) setCombatMode "YELLOW";
	_l set ["record", _u getVariable ["bcombat_corner", createHashMap]];
	_l set ["heldAt", time];
};
CL_come = {
	params ["_l", ["_at", [80, -8]]];
	private _v = _l get "v";
	private _p = [_l get "origin", _l get "mirror"] + _at call BCT_cornerAt;
	_v hideObjectGlobal false;
	_v setDir (_p getDir (_l get "u"));
	_v setPosASL (_p vectorAdd [0, 0, 0.1]);
	(_l get "u") reveal [_v, 4];
	_l set ["cameAt", time];
	_l set ["cameIn", (_l get "record") getOrDefault ["state", ""]];
	_l set ["turnsThen", (_l get "record") getOrDefault ["turns", 0]];
};
CL_note = {
	params ["_l"];
	if (count (_l get "trace") >= 24 * 4 || { time < (_l getOrDefault ["traceAt", 0]) }) exitWith {};
	_l set ["traceAt", time + 1];
	private _u = _l get "u";
	private _target = assignedTarget _u;
	private _aim = switch (true) do { case (isNull _target): { "-" }; case (_target == (_l get "e")): { "m" }; default { "v" }; };
	private _hand = ["r", "L"] select (currentWeapon _u != "" && { currentWeapon _u == secondaryWeapon _u });
	_l set ["trace", (_l get "trace") + _hand + _aim + ([".", "d"] select ([_u] call bcombat_fnc_corner_down)) + " "];
};
CL_state = { params ["_u"]; (_u weaponState (secondaryWeapon _u)) param [5, -1] };
CL_after = { params ["_l", "_key", ["_from", "cameAt"]]; if (_key in _l && { _from in _l }) then { parseNumber (((_l get _key) - (_l get _from)) toFixed 2) } else { -1 } };
CL_ready = {
	params ["_lanes"];
	{ [[_x get "u", 10] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
	[{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 20] call BCT_waitUntil
};

// --- The vehicle comes ---
{
	private _arm = _x;
	bcombat_corner_routine = _arm == "on";
	private _lanes = [];
	CL_n = 0;
	for "_i" from 0 to 7 do {
		{ private _class = _x; { _lanes pushBack ([_class, _x, [1, -1] select (_i mod 2), [-1.1, 0.6] select (_arm == "open")] call CL_lane); } forEach ["O_APC_Wheeled_02_rcws_v2_F", "O_G_Offroad_01_armed_F"]; } forEach ["B_soldier_LAT_F", "B_soldier_AT_F", "B_Soldier_F"];
	};
	[_lanes] call CL_ready;
	isNil { { [_x] call CL_hold; } forEach _lanes; };
	private _eye = [{
		params ["_lanes"];
		{
			private _u = _x get "u";
			private _r = _x get "record";
			private _state = _r getOrDefault ["state", ""];
			if !("cameAt" in _x) then {
				private _s = time - (_x get "heldAt");
				if (_s > 8 && { !bcombat_corner_routine || { _state == "hold" && { [_u] call bcombat_fnc_corner_down } && { time - (_r get "backAt") > 0.5 } } || { _s > 30 } }) then { [_x] call CL_come; };
			} else {
				[_x] call CL_note;
				private _down = [_u] call bcombat_fnc_corner_down;
				private _launcher = currentWeapon _u != "" && { currentWeapon _u == secondaryWeapon _u };
				if (!_down && { !("freeAt" in _x) }) then { _x set ["freeAt", time]; };
				if (_launcher && { !("inHand" in _x) }) then { _x set ["inHand", time]; _x set ["inHandIn", _state]; };
				if ("result" in _r && { !("overAt" in _x) }) then { _x set ["overAt", time]; };
				if (_launcher && _down) then {
					_x set ["frames", (_x get "frames") + 1];
					if !("sinceAt" in _x) then { _x set ["sinceAt", time]; };
					_x set ["longest", (_x get "longest") max (time - (_x get "sinceAt"))];
				} else { _x deleteAt "sinceAt"; };
			};
		} forEach _lanes;
	}, 0, _lanes] call CBA_fnc_addPerFrameHandler;
	sleep 50;
	[_eye] call CBA_fnc_removePerFrameHandler;
	{
		private _l = _x;
		diag_log text format ["[CLV] %1", str ([_arm, _l get "class", _l get "vehicle", _l get "mirror", _l getOrDefault ["cameIn", "never"]] + (["freeAt", "inHand", "overAt", "launched", "struck", "rifleAt"] apply { [_l, _x] call CL_after })
			+ [(_l get "record") getOrDefault ["result", ""], _l getOrDefault ["inHandIn", ""], _l get "frames", parseNumber ((_l get "longest") toFixed 2), _l get "atVehicle", _l get "atMan", _l get "before", _l getOrDefault ["turnsThen", 0], ((_l get "record") getOrDefault ["turns", 0]) - (_l getOrDefault ["turnsThen", 0]), _l get "trace"])];
	} forEach _lanes;
	[CL_all select { !isNull _x }] call BCT_cleanup;
	CL_all = [];
	sleep 2;
} forEach ["on", "off", "open"];
bcombat_corner_routine = true;

// --- The timer on the launcher ---
bcombat_enable = false;
private _lanes = [];
CL_n = 0;
for "_i" from 0 to 23 do {
	private _origin = call CL_origin;
	private _class = ["B_soldier_LAT_F", "B_soldier_AT_F"] select (_i mod 2);
	private _u = [_class, [_origin, 1, 0, 0] call BCT_cornerAt] call CL_soldier;
	private _v = ["O_APC_Wheeled_02_rcws_v2_F", _origin] call CL_vehicle;
	private _l = createHashMapFromArray [["u", _u], ["v", _v], ["origin", _origin], ["mirror", 1], ["class", _class], ["launches", 0], ["atVehicle", 0], ["atMan", 0], ["frames", 0], ["held", floor (_i / 2) mod 2 == 0], ["record", createHashMap], ["during", -1], ["after", -1]];
	_u setVariable ["CL_l", _l];
	_v setVariable ["CL_l", _l];
	_u disableAI "PATH";
	_u setUnitPos "MIDDLE";
	CL_all pushBack _u;
	_lanes pushBack _l;
};
sleep 5;
isNil { { [_x, [0, 100]] call CL_come; (_x get "u") doTarget (_x get "v"); (group (_x get "u")) setCombatMode "YELLOW"; } forEach _lanes; };
private _eye = [{
	params ["_lanes"];
	{
		private _u = _x get "u";
		private _launcher = currentWeapon _u != "" && { currentWeapon _u == secondaryWeapon _u };
		if (_launcher && { !("inHand" in _x) }) then { _x set ["inHand", time]; };
		if !("inHand" in _x) then { continue };
		private _s = time - (_x get "inHand");
		if (_x get "held" && { _launcher } && { _s < 10 }) then {
			_u call bcombat_fnc_corner_hush_frame;
			_x set ["frames", (_x get "frames") + 1];
			_x set ["during", (_x get "during") max ([_u] call CL_state)];
			_x set ["releasedAt", time];
		};
		if ("releasedAt" in _x && { (_x get "after") < 0 } && { time - (_x get "releasedAt") > 1 }) then { _x set ["after", [_u] call CL_state]; };
	} forEach _lanes;
}, 0, _lanes] call CBA_fnc_addPerFrameHandler;
sleep 45;
[_eye] call CBA_fnc_removePerFrameHandler;
{
	diag_log text format ["[CLT] %1", str [_x get "held", _x get "class", [_x, "inHand"] call CL_after, [_x, "launched", "inHand"] call CL_after, [_x, "launched", "releasedAt"] call CL_after, _x get "launches", _x get "frames", _x get "during", _x get "after", currentWeapon (_x get "u")]];
} forEach _lanes;
[CL_all select { !isNull _x }] call BCT_cleanup;
CL_all = [];
bcombat_enable = _saved select 4;
{
	diag_log text format ["[CLM] %1 reload %2 magazineReload %3 modes %4", _x, getNumber (configFile >> "CfgWeapons" >> _x >> "reloadTime"), getNumber (configFile >> "CfgWeapons" >> _x >> "magazineReloadTime"),
		(getArray (configFile >> "CfgWeapons" >> _x >> "modes")) apply { [_x] }];
} forEach ["launch_NLAW_F", "launch_B_Titan_short_F"];

// --- The launcher in his hands by script ---
_lanes = [];
CL_n = 0;
{
	_x params ["_state", "_method"];
	for "_i" from 0 to 5 do {
		private _l = [["B_soldier_LAT_F", "B_soldier_AT_F"] select (_i mod 2), "O_APC_Wheeled_02_rcws_v2_F", [1, -1] select (floor (_i / 2) mod 2)] call CL_lane;
		_l set ["state", _state];
		_l set ["endState", -1];
		_l set ["later", -1];
		_lanes pushBack _l;
	};
} forEach [["hold"], ["seat"], ["out"], ["fix"]];
[_lanes] call CL_ready;
isNil { { [_x] call CL_hold; } forEach _lanes; };
_eye = [{
	params ["_lanes"];
	{
		private _u = _x get "u";
		private _r = _x get "record";
		private _state = _r getOrDefault ["state", ""];
		// Steps, not leans: the state "out" is then a step.
		if ("anchor" in (_r getOrDefault ["offer", createHashMap])) then { (_r get "offer") set ["lean", false]; };
		if !("cameAt" in _x) then {
			if (_state == (_x get "state") && { _state == "hold" || { [_u] call bcombat_fnc_step_active } }) then {
				[_x] call CL_come;
				_u selectWeapon (secondaryWeapon _u);
				_x set ["count", 0];
			};
		} else {
			private _launcher = currentWeapon _u != "" && { currentWeapon _u == secondaryWeapon _u };
			if (_launcher && { !("inHand" in _x) }) then { _x set ["inHand", time]; };
			[_x] call CL_note;
			if ("result" in _r) then {
				if !("overAt" in _x) then { _x set ["overAt", time]; _x set ["endState", [_u] call CL_state]; };
				if ((_x get "later") < 0 && { time - (_x get "overAt") > 1 }) then { _x set ["later", [_u] call CL_state]; };
			} else { _x set ["count", (_x get "count") + 1]; };
			if (_launcher && { [_u] call bcombat_fnc_corner_down }) then { _x set ["frames", (_x get "frames") + 1]; };
		};
	} forEach _lanes;
}, 0, _lanes] call CBA_fnc_addPerFrameHandler;
sleep 45;
[_eye] call CBA_fnc_removePerFrameHandler;
{
	diag_log text format ["[CLS] %1", str [_x get "state", _x get "class", _x getOrDefault ["count", -1], [_x, "overAt"] call CL_after, (_x get "record") getOrDefault ["result", ""], _x get "frames", [_x, "inHand"] call CL_after, [_x, "launched"] call CL_after, _x get "endState", _x get "later", (_x get "record") getOrDefault ["state", ""], _x get "trace"]];
} forEach _lanes;
[CL_all select { !isNull _x }] call BCT_cleanup;

_saved params ["_dev", "_detail", "_initiative", "_grenades", "", "_routine"];
bcombat_dev_body = _dev;
bcombat_degradation_distance = _detail;
bcombat_allow_initiative = _initiative;
bcombat_allow_grenades = _grenades;
bcombat_corner_routine = _routine;
bcombat_player_positions_until = -1;
[true, "x"] call BCT_assertTrue;
