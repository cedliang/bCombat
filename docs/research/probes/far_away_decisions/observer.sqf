
// ---- Appended to bench\helpers.sqf by docs/research/probes/far_away_decisions/run.py. Reads only, on every arm alike.
// Every half second one line for each lane's west soldiers, and one line for every entry of a decision log and every task.
// [FAD] r <lane> <time> <soldier> marks a renewed formation order. The runs up to the first advance run lack it.
// [FAD] s <lane> <time> <soldier>;<soldier>... with soldier = east,north (dm) speed (dm/s) task command flags stance plan suppression.
// task: 0 none, 1 walk to cover, 2 hold, 3 fire, 4 peek, 5 throw, 6 scout, 7 other. command: 0 "", 1 MOVE, 2 STOP, 3 ATTACK, 4 FIRE, 7 other.
// flags: 1 forced speed 0, 2 stopped by the danger fallback, 4 bCombat fire pause, 8 has an engine attack target, 16 a round in the
// last 3 s, 32 move claim, 64 direct hop, 128 evading a grenade, 256 reads AWARE for a stride, 512 lane of fire blocked.
// plan: 0 none, 1 DoNotPlan, 2 leader planned, 3 formation planned, 4 other.
if (isNil "FAD_units") then {
	FAD_units = createHashMap;
	FAD_next = 0;
	FAD_watch = BCB_watchTrialUnit;
	FAD_end = BCB_endIsolationCheck;
	FAD_flag = { if (_this select 0) then { _this select 1 } else { 0 } };
	FAD_task = {
		private _name = [_this] call bcombat_fnc_task_get_name;
		private _owner = _this getVariable ["bcombat_owner", createHashMap];
		private _cover = _owner getOrDefault ["cover", createHashMap];
		switch (true) do {
			case (_name == "bcombat_fnc_task_move_to_cover" || { (_cover getOrDefault ["movingTo", []]) isNotEqualTo [] }): { 1 };
			case (count (_cover getOrDefault ["hold", []]) >= 4): { 2 };
			case (_name == "bcombat_fnc_task_fire"): { 3 };
			case (_name == "bcombat_fnc_task_peek"): { 4 };
			case (_name == "bcombat_fnc_task_throw"): { 5 };
			case (count (_owner getOrDefault ["scout", createHashMap]) > 0): { 6 };
			case (_name != ""): { 7 };
			default { 0 };
		}
	};
	FAD_row = {
		private _u = _this;
		if (!alive _u) exitWith { "x" };
		private _p = getPosATL _u;
		private _at = _u getVariable "FAD_at";
		private _command = switch (currentCommand _u) do {
			case "": { 0 };
			case "MOVE": { 1 };
			case "STOP": { 2 };
			case "ATTACK"; case "ATTACKFIRE"; case "ATTACK AND FIRE": { 3 };
			case "FIRE": { 4 };
			default { 7 };
		};
		private _plan = switch (toUpper ((expectedDestination _u) param [1, ""])) do {
			case "": { 0 };
			case "DONOTPLAN": { 1 };
			case "LEADER PLANNED": { 2 };
			case "FORMATION PLANNED": { 3 };
			default { 4 };
		};
		private _still = getForcedSpeed _u == 0;
		private _flags = ([_still, 1] call FAD_flag)
			+ ([_still && { (_u getVariable ["bcombat_debug_danger_state", ""]) == "stop/fire" }, 2] call FAD_flag)
			+ ([_u getVariable ["bcombat_fire_stopped", false], 4] call FAD_flag)
			+ ([!isNull getAttackTarget _u, 8] call FAD_flag)
			+ ([time - (_u getVariable ["FAD_shot", -1e6]) <= 3, 16] call FAD_flag)
			+ ([[_u, "move"] call bcombat_fnc_owner_holds, 32] call FAD_flag)
			+ ([[_u] call bcombat_fnc_hop_active, 64] call FAD_flag)
			+ ([[_u] call bcombat_fnc_grenade_evading, 128] call FAD_flag)
			+ ([!isNil { _u getVariable "bcombat_stride" }, 256] call FAD_flag)
			+ ([_u getVariable ["bcombat_lof_blocked", false], 512] call FAD_flag);
		[round (10 * ((_p select 0) - (_at select 0))), round (10 * ((_p select 1) - (_at select 1))), round (10 * vectorMagnitude velocity _u),
			_u call FAD_task, _command, _flags, ["STAND", "CROUCH", "PRONE"] find (stance _u), _plan,
			round (_u getVariable ["bcombat_suppression_level", 0])] joinString ","
	};
	FAD_say = {
		params ["_u", "_kind", "_items"];
		private _who = _u getVariable "FAD_id";
		if (isNil "_who") exitWith {};
		diag_log text (["[FAD]", _kind, _who select 0, time toFixed 2, _who select 1, ((_items apply { if (_x isEqualTo "") then { "-" } else { ((str _x) splitString " """) joinString "_" } }) joinString " ")] joinString " ");
	};
	FAD_log = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""], ["_trigger", ""]];
		private _result = _this call FAD_log;
		// The log fills in the trigger itself.
		private _entry = (_unit getVariable ["bcombat_owner_log", [[0, "", "", _trigger]]]) select -1;
		[_unit, "o", [_activity, _phase, _entry select 3, _outcome, _reason]] call FAD_say;
		if (isNil "_result") then { nil } else { _result }
	};
	FAD_set = bcombat_fnc_task_set;
	bcombat_fnc_task_set = {
		if (canSuspend) exitWith { [bcombat_fnc_task_set, _this] call CBA_fnc_directCall };
		private _result = _this call FAD_set;
		if (_result isEqualTo true) then { [_this select 0, "t", [_this select 1, _this param [2, -1]]] call FAD_say; };
		if (isNil "_result") then { nil } else { _result }
	};
	FAD_refresh = bcombat_fnc_try_refresh_formation;
	bcombat_fnc_try_refresh_formation = {
		if (canSuspend) exitWith { [bcombat_fnc_try_refresh_formation, _this] call CBA_fnc_directCall };
		private _result = _this call FAD_refresh;
		if (_result isEqualTo true) then { [_this select 0, "r", [""]] call FAD_say; };
		if (isNil "_result") then { nil } else { _result }
	};
	addMissionEventHandler ["EachFrame", {
		if (time < FAD_next || { count FAD_units == 0 }) exitWith {};
		FAD_next = time + 0.5;
		{
			diag_log text format ["[FAD] s %1 %2 %3", _x, time toFixed 2, (_y apply { _x call FAD_row }) joinString ";"];
		} forEach FAD_units;
	}];
};
BCB_watchTrialUnit = {
	params ["_unit", "_trial"];
	_this call FAD_watch;
	private _west = side group _unit == west;
	private _team = FAD_units getOrDefaultCall [_trial, { [] }, true];
	if (_west) then {
		_unit setVariable ["FAD_id", [_trial, count _team]];
		_unit setVariable ["FAD_at", getPosATL _unit];
		_team pushBack _unit;
		_unit addEventHandler ["FiredMan", { (_this select 0) setVariable ["FAD_shot", time]; }];
	};
};
// Both benchmarks call this from their sampling loop, first half a second after their clock starts.
FAD_targets = BCB_sampleTrialTargets;
BCB_sampleTrialTargets = {
	if (isNil "FAD_started") then { FAD_started = true; diag_log text format ["[FAD] start %1", (time - 0.5) toFixed 2]; };
	_this call FAD_targets;
};
BCB_endIsolationCheck = {
	FAD_units = createHashMap;
	_this call FAD_end;
};
