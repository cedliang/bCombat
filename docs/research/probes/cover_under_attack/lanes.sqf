// Cover moves under Arma's own attack order, one soldier in each of many squads side by side (test_attack_cover's K1 fight):
// a squad of four in COMBAT, its leader pinned, a harmless and invulnerable enemy straight north. One follower is sent to an
// open spot by bCombat's own cover task and watched every 0.1 s until 12 s after the task has ended.
//
// A lane is [name, options]. Options, each with its default:
//   trigger "request"   the cover task's trigger ("request" never interrupts the ATTACK, "hit" does on its first leg)
//   bearing 270, dist 16   where the spot lies from him
//   range 90            metres to the enemy
//   mode "RED"          the squad's combat mode
//   attack true         false: the squad's leader may not give ATTACK (enableAttack), the control
//   age 0               send him this many seconds after his ATTACK began
//   two false           true: wait until two followers have an ATTACK and send the first of them, as K1 does
//   change ""           a candidate remedy, tried in the probe only:
//                         pulse    interrupt the ATTACK at the start of every native cover leg the guards allow
//                         again    repeat the moveTo as soon as the plan leaves the spot (bCombat's own limits stay: 1.5 s apart, eight)
//                         none     no cover move at all: the watch shows what the ATTACK alone does
params ["_lanes", "_settings"];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_cover = true;
bcombat_cover_mode = 1;
{ missionNamespace setVariable _x; } forEach _settings;

// The candidates wrap bCombat's functions. SQF hands the caller's _unit down to the two that do not take it.
CUA_travel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
	params ["_unit", "_pos"];
	if ((_unit getVariable ["CUA_change", ""]) == "pulse" && { !canSuspend } && { [_unit] call bcombat_fnc_in_engine_attack }) then {
		if ([_unit, _pos] call bcombat_fnc_can_interrupt_attack) then {
			private _below = [_unit] call bcombat_fnc_attack_pulse;
			(_unit getVariable "CUA_events") pushBack [time, "pulse", [_below, currentCommand _unit]];
		} else {
			(_unit getVariable "CUA_events") pushBack [time, "pulse refused", []];
		};
	};
	_this call CUA_travel
};
CUA_due = bcombat_fnc_cover_reissue_due;
bcombat_fnc_cover_reissue_due = {
	if ((_unit getVariable ["CUA_change", ""]) != "again") exitWith { _this call CUA_due };
	private _plan = (expectedDestination _unit) param [0, [0, 0, 0]];
	if (_plan distance2D _pos <= 2.5) exitWith { false };
	(_unit getVariable "CUA_events") pushBack [time, "again", []];
	true
};

CUA_watch = [];
CUA_see = {
	params ["_u", "_w"];
	private _events = _w get "events";
	private _cmd = currentCommand _u;
	if (_cmd != (_w get "cmd")) then {
		_w set ["cmd", _cmd];
		_events pushBack [time, "cmd", _cmd];
		if (_cmd in bcombat_engine_attack_commands) then {
			if ((_w get "attackAt") < 0) then { _w set ["attackAt", time]; };
		};
	};
	(expectedDestination _u) params [["_plan", [0, 0, 0]], ["_kind", ""]];
	private _was = _w get "plan";
	if (_was isEqualTo [] || { _plan distance2D (_was select 0) > 1 } || { _kind != (_was select 1) }) then {
		_w set ["plan", [_plan, _kind]];
		_events pushBack [time, "plan", [(_plan select 0) toFixed 1, (_plan select 1) toFixed 1, _kind]];
	};
	private _task = [_u] call bcombat_fnc_task_get_name;
	if (_task != (_w get "task")) then { _w set ["task", _task]; _events pushBack [time, "task", _task]; };
	private _done = [moveToCompleted _u, moveToFailed _u];
	if (_done isNotEqualTo (_w get "done")) then { _w set ["done", _done]; _events pushBack [time, "moveTo", _done]; };
	private _target = [assignedTarget _u, getAttackTarget _u] apply { !isNull _x };
	if (_target isNotEqualTo (_w get "target")) then { _w set ["target", _target]; _events pushBack [time, "target", _target]; };
	if (time >= (_w get "next")) then {
		_w set ["next", time + 0.095];
		private _p = getPosATL _u;
		(_w get "samples") pushBack format ["%1/%2/%3/%4/%5/%6", time toFixed 2, (_p select 0) toFixed 1, (_p select 1) toFixed 1,
			(vectorMagnitude velocity _u) toFixed 1, (stance _u) select [0, 1], _w get "shots"];
	};
};
private _eh = addMissionEventHandler ["EachFrame", { { _x call CUA_see; } forEach CUA_watch; }];

CUA_lane = {
	params ["_name", "_opt", "_base", "_out"];
	private _get = { params ["_k", "_d"]; private _i = _opt findIf { (_x select 0) == _k }; if (_i < 0) then { _d } else { (_opt select _i) select 1 } };
	private _dist = ["dist", 16] call _get;
	private _change = ["change", ""] call _get;
	private _wantAttack = ["attack", true] call _get;
	private _grp = createGroup [west, true];
	for "_i" from 0 to 3 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_i * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		private _events = [];
		private _w = createHashMapFromArray [["events", _events], ["samples", []], ["next", 0], ["cmd", "?"], ["plan", []], ["task", ""], ["done", []], ["target", []], ["attackAt", -1], ["shots", 0]];
		_u setVariable ["CUA_w", _w];
		_u setVariable ["CUA_events", _events];
		_u addEventHandler ["FiredMan", { private _w = (_this select 0) getVariable "CUA_w"; _w set ["shots", (_w get "shots") + 1]; }];
		if (_i > 0) then { CUA_watch pushBack [_u, _w]; };
	};
	(leader _grp) disableAI "PATH";
	if (!_wantAttack) then { _grp enableAttack false; };
	_grp setBehaviour "COMBAT";
	_grp setCombatMode (["mode", "RED"] call _get);
	private _e = [east, _base vectorAdd [4, ["range", 90] call _get, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	{ [_x, 8] call BCT_waitUnitInit; } forEach units _grp;
	{ _x reveal [_e, 4]; } forEach units _grp;
	private _age = ["age", 0] call _get;
	private _u = objNull;
	private _until = time + 40 + _age;
	private _since = time;
	private _two = ["two", false] call _get;
	waitUntil {
		sleep 0.03;
		private _wait = _two && { ({ [_x] call bcombat_fnc_in_engine_attack } count units _grp) < 2 };
		if (!_wait) then {{
			private _at = (_x getVariable "CUA_w") get "attackAt";
			if (isNull _u) then {
				if (_wantAttack) then {
					if (_at >= 0 && { time >= _at + _age } && { [_x] call bcombat_fnc_in_engine_attack }) then { _u = _x; };
				} else {
					if (time >= _since + 3 + _age && { _x knowsAbout _e >= 3 } && { !([_x] call bcombat_fnc_in_engine_attack) }) then { _u = _x; };
				};
			};
		} forEach ((units _grp) select { _x != leader _grp })};
		!isNull _u || { time > _until }
	};
	_out set ["found", !isNull _u];
	CUA_watch = CUA_watch select { !((_x select 0) in units _grp) || { (_x select 0) == _u } };
	if (isNull _u) exitWith {};
	private _w = _u getVariable "CUA_w";
	private _spot = _u getPos [_dist, ["bearing", 270] call _get];
	_spot set [2, 0];
	_u setVariable ["CUA_change", _change];
	_u setVariable ["bcombat_owner_log", []];
	_out set ["w", _w];
	private _t0 = time;
	_out set ["head", [["t0", _t0 toFixed 2], ["attackAt", (_w get "attackAt") toFixed 2], ["spot", [(_spot select 0) toFixed 1, (_spot select 1) toFixed 1]],
		["enemy", [(getPosATL _e select 0) toFixed 1, (getPosATL _e select 1) toFixed 1]], ["cmd", currentCommand _u], ["shots", _w get "shots"],
		["anim", animationState _u], ["speed", (vectorMagnitude velocity _u) toFixed 1], ["mode", unitCombatMode _u]]];
	private _started = true;
	if (_change != "none") then {
		_started = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_spot, objNull, 2, createHashMap], _e, ["trigger", "request"] call _get]] call bcombat_fnc_task_set;
	};
	_out set ["started", _started];
	private _over = -1;
	waitUntil {
		sleep 0.1;
		if (_over < 0 && { (([_u] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover") } && { _change != "none" || { time >= _t0 + 20 } }) then { _over = time; };
		time > _t0 + 50 || { _over >= 0 && { time >= _over + 12 } && { time >= _t0 + 35 } }
	};
	_out set ["over", _over toFixed 2];
	_out set ["log", ([_u] call BCT_ownerEntries) apply { [(_x select 0) toFixed 2, _x select 1, _x select 2, _x select 4, _x select 5] }];
	CUA_watch = CUA_watch select { (_x select 0) != _u };
};

CUA_print = {
	params ["_tag", "_text"];
	for "_i" from 0 to (ceil (count _text / 900) max 1) - 1 do { diag_log text format ["[CUA] %1 #%2#%3", _tag, _i, _text select [_i * 900, 900]]; };
};
private _frame0 = diag_frameNo;
private _tick0 = diag_tickTime;
private _time0 = time;
private _slots = [];
private _handles = [];
{
	_x params ["_name", "_opt"];
	private _out = createHashMap;
	_slots pushBack _out;
	_handles pushBack ([_name, _opt, [500 + (_forEachIndex mod 9) * 850, 700 + (floor (_forEachIndex / 9)) * 1500, 0], _out] spawn CUA_lane);
} forEach _lanes;
waitUntil { sleep 0.5; _handles findIf { !scriptDone _x } < 0 };
diag_log text format ["[CUA] PERF fps=%1 simPerWall=%2", ((diag_frameNo - _frame0) / (diag_tickTime - _tick0)) toFixed 1, ((time - _time0) / (diag_tickTime - _tick0)) toFixed 3];
{
	private _out = _slots select _forEachIndex;
	private _w = _out getOrDefault ["w", createHashMap];
	[format ["LANE %1", _forEachIndex], str [_x select 0, _out getOrDefault ["found", false], _out getOrDefault ["started", false], _out getOrDefault ["over", ""], _out getOrDefault ["head", []]]] call CUA_print;
	[format ["LOG %1", _forEachIndex], str (_out getOrDefault ["log", []])] call CUA_print;
	[format ["EVENTS %1", _forEachIndex], str ((_w getOrDefault ["events", []]) apply { [(_x select 0) toFixed 2, _x select 1, _x select 2] })] call CUA_print;
	[format ["SAMPLES %1", _forEachIndex], (_w getOrDefault ["samples", []]) joinString " "] call CUA_print;
} forEach _lanes;
removeMissionEventHandler ["EachFrame", _eh];
true
