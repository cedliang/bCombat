// A dry run inside the teamfight benchmarks (wire.py puts it there). It measures every cover hold and changes nothing:
// no command, no reveal, no write to a variable or function of the mod. It reads the soldier's owner record and
// decision log, his and his side's targetKnowledge, and casts rays (place.sqf). Its own state is HP_* only.
// The true position of an enemy is read for the log alone, beside each answer from the perceived one.
//
// A hold is followed from the frame the owner record shows it ("hold" with eight fields and "holdAt") to the frame it
// is gone or replaced. Lines, all keyed by the hold's number and a moment: "s" 1.5 s after it began, "m" every 3 s,
// "e" when it ended.
//   S  the soldier and what he and his side know (the fields are listed in read_holds.py)
//   T  one enemy he could turn to: "A" the threat of his hold, "B" the enemy a squadmate saw last, when that is another
//   G  place.sqf's HP_measure from his spot toward that enemy: "P" by the place he perceives, "T" by the true one
//   R  place.sqf's HP_ring, at the end of a hold only, toward B if there is one and else A
//   C  what the probe cost, once at the end
HP_units = [];
HP_jobs = [];
HP_holds = 0;
HP_cost = [0, 0, 0];
HP_handler = -1;

HP_now = { time - (missionNamespace getVariable ["BTF_t0", time]) };
HP_uid = { if (isNull _this) then { -1 } else { _this getVariable ["BTF_uid", -1] } };
HP_age = { if (_this > 0) then { ((time - _this) max 0) toFixed 1 } else { "-1" } };

// Where he takes an enemy to be: the mod's own anchor, else the engine's place for an enemy he or his group knows.
HP_perceived = {
	params ["_u", "_e"];
	if (isNull _e) exitWith { [[], "none", -1] };
	private _a = [_u, _e] call bcombat_fnc_get_threat_anchor;
	if (_a select 0) exitWith { [_a select 1, "anchor", _a select 2] };
	private _tk = _u targetKnowledge _e;
	private _p = _tk select 6;
	if (((_tk select 0) || { _tk select 1 }) && { _p isNotEqualTo [0, 0, 0] }) exitWith {
		[[_p select 0, _p select 1, (_p select 2) max ((getTerrainHeightASL _p) + 1.5)], "raw", _tk select 5]
	};
	[[], "none", -1]
};

// The freshest sighting of his own that any of _who holds of the living enemies in _foes: [age, enemy, who].
HP_freshest = {
	params ["_who", "_foes"];
	private _best = [1e6, objNull, objNull];
	{
		private _m = _x;
		{
			private _seen = (_m targetKnowledge _x) select 2;
			if (_seen > 0 && { time - _seen < (_best select 0) }) then { _best = [(time - _seen) max 0, _x, _m]; };
		} forEach _foes;
	} forEach _who;
	_best
};

HP_threatLine = {
	params ["_u", "_key", "_tag", "_e", "_point", "_src", "_err", "_mates", "_others"];
	private _tk = _u targetKnowledge _e;
	private _true = if (alive _e) then { eyePos _e } else { [] };
	private _body = [_u modelToWorldWorld (_u selectionPosition ["pelvis", "HitPoints"]), _u modelToWorldWorld (_u selectionPosition ["spine3", "HitPoints"]), eyePos _u];
	private _shown = { params ["_from"]; if (_from isEqualTo []) then { "-" } else { (_body apply { [_from, _x, _u, _e] call HP_code }) joinString "" } };
	private _view = { params ["_to"]; if (_to isEqualTo []) then { "-1" } else { (([_u, "VIEW", _e] checkVisibility [eyePos _u, _to]) toFixed 2) } };
	("T " + ([_key, _tag, _e call HP_uid, [0, 1] select (alive _e), (_u distance _e) toFixed 1,
		[0, 1] select (_tk select 0), [0, 1] select (_tk select 1), (_tk select 2) call HP_age, (_tk select 3) call HP_age, (_tk select 5) toFixed 2,
		if (alive _e && { (_tk select 6) isNotEqualTo [0, 0, 0] }) then { ((_tk select 6) distance2D _e) toFixed 1 } else { "-1" },
		_src, (([_mates, [_e]] call HP_freshest) select 0) toFixed 1, (([_others, [_e]] call HP_freshest) select 0) toFixed 1,
		[_point] call _view, [if (alive _e) then { aimPos _e } else { [] }] call _view, [_point] call _shown, [_true] call _shown] joinString "|")) call HP_log;
};

// One moment of a hold. _kind: "s", "m" or "e".
HP_note = {
	params ["_u", "_s", "_kind", ["_why", ""]];
	_s params ["_hold", "_n", "_t0", "", "", "_shots0"];
	private _key = format ["%1%2", _n, _kind];
	private _foes = (HP_units select { side group _x != side group _u && { alive _x } });
	private _mates = (units group _u) select { alive _x && { _x != _u } };
	private _others = HP_units select { alive _x && { side group _x == side group _u } && { group _x != group _u } };
	private _own = [[_u], _foes] call HP_freshest;
	private _mate = [_mates, _foes] call HP_freshest;
	private _side = [_others, _foes] call HP_freshest;
	private _danger = 1e6;
	private _known = [0, 0];
	{
		private _tk = _u targetKnowledge _x;
		if ((_tk select 3) > 0) then { _danger = _danger min (time - (_tk select 3)); };
		if (_tk select 0) then { _known set [0, (_known select 0) + 1]; };
		if (_tk select 1) then { _known set [1, (_known select 1) + 1]; };
	} forEach _foes;
	// What he himself holds of the enemy another squad of his side saw last.
	private _sideTk = if (isNull (_side select 1)) then { [] } else { _u targetKnowledge (_side select 1) };
	private _meta = _u getVariable ["bcombat_cover_meta", []];
	private _p = getPosASL _u;
	private _ldr = leader _u;
	("S " + ([_key, _why, (call HP_now) toFixed 2, _u call HP_uid,
		(time - _t0) toFixed 1, ((_p apply { _x toFixed 1 }) joinString "/"), stance _u, unitPos _u, behaviour _u, combatMode group _u, currentCommand _u,
		round (_u getVariable ["bcombat_suppression_level", 0]), ((time - (_u getVariable ["bcombat_suppression_time", -1e6])) min 999) toFixed 1,
		((time - (_u getVariable ["HP_shot", -1e6])) min 999) toFixed 1, (_u getVariable ["HP_shots", 0]) - _shots0,
		[_u, "trigger", ""] call bcombat_fnc_cover_field, format ["%1/%2", _meta param [2, ""], _meta param [3, ""]], (_meta param [1, objNull]) call HP_object,
		if (isNull _ldr || { _ldr == _u }) then { "-1" } else { (_u distance2D _ldr) toFixed 0 },
		count _foes, _known select 0, _known select 1,
		(_own select 0) toFixed 1, (_own select 1) call HP_uid, _danger toFixed 1,
		(_mate select 0) toFixed 1, (_mate select 1) call HP_uid, (_side select 0) toFixed 1, (_side select 1) call HP_uid,
		[0, 1] select (_sideTk param [0, false]), if (isNull (_side select 1) || { (_sideTk select 6) isEqualTo [0, 0, 0] }) then { "-1" } else { ((_sideTk select 6) distance2D (_side select 1)) toFixed 1 },
		(([_u] call bcombat_fnc_task_get_name) splitString "_") param [3, ""]] joinString "|")) call HP_log;
	if (_kind == "m") exitWith {};
	private _a = _hold param [6, objNull];
	if (isNull _a || { !alive _a }) then { _a = _u findNearestEnemy _u; };
	private _targets = [];
	if (!isNull _a) then {
		private _pa = [_u, _a] call HP_perceived;
		if ((_pa select 1) == "none" && { _kind == "s" } && { (_meta param [4, []]) isNotEqualTo [] }) then { _pa = [_meta select 4, "cover", -1]; };
		_targets pushBack ["A", _a, _pa];
	};
	private _b = _mate select 1;
	if (!isNull _b && { _b != _a } && { (_mate select 0) <= 10 }) then { _targets pushBack ["B", _b, [_u, _b] call HP_perceived]; };
	{
		_x params ["_tag", "_e", "_pe"];
		_pe params ["_point", "_src", "_err"];
		[_u, _key, _tag, _e, _point, _src, _err, _mates, _others] call HP_threatLine;
		private _true = if (alive _e) then { eyePos _e } else { [] };
		if (_point isNotEqualTo []) then { HP_jobs pushBack ["G", _key, _tag, "P", _p, _point, _u, _e]; };
		if (_true isNotEqualTo []) then { HP_jobs pushBack ["G", _key, _tag, "T", _p, _true, _u, _e]; };
		if (_kind == "e" && { _forEachIndex == count _targets - 1 }) then {
			if (_point isNotEqualTo []) then { HP_jobs pushBack ["R", _key, _tag, "P", _p, _point, _u, _e]; };
			if (_true isNotEqualTo []) then { HP_jobs pushBack ["R", _key, _tag, "T", _p, _true, _u, _e]; };
		};
	} forEach _targets;
};

HP_frame = {
	private _now = time;
	private _gone = false;
	{
		private _u = _x;
		private _s = _u getVariable ["HP_s", []];
		if (!alive _u) then {
			if (_s isNotEqualTo []) then { (format ["E %1|dead|||%2", _s select 1, (call HP_now) toFixed 2]) call HP_log; _u setVariable ["HP_s", []]; };
			_gone = true;
			continue;
		};
		private _rec = _u getVariable "bcombat_owner";
		private _hold = [];
		private _at = [];
		if (!isNil "_rec") then {
			private _c = _rec getOrDefault ["cover", createHashMap];
			_hold = _c getOrDefault ["hold", []];
			_at = _c getOrDefault ["holdAt", []];
		};
		private _holding = count _hold >= 8 && { _at isNotEqualTo [] };
		if (_s isNotEqualTo [] && { !_holding || { !((_s select 0) isEqualRef _hold) } }) then {
			private _last = (_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" };
			private _entry = if (_last isEqualTo []) then { [0, "", "", "", "", ""] } else { _last select -1 };
			private _why = format ["%1|%2|%3", _entry select 2, _entry select 5, _entry select 4];
			if !(_s select 4) then { [_u, _s, "s"] call HP_note; };
			[_u, _s, "e", (_entry select 2) + ": " + (_entry select 5)] call HP_note;
			(format ["E %1|%2|%3", _s select 1, _why, (call HP_now) toFixed 2]) call HP_log;
			_s = [];
			_u setVariable ["HP_s", _s];
		};
		if (_holding) then {
			if (_s isEqualTo []) then {
				HP_holds = HP_holds + 1;
				_s = [_hold, HP_holds, _now, _now + 4.5, false, _u getVariable ["HP_shots", 0]];
				_u setVariable ["HP_s", _s];
			} else {
				if (!(_s select 4) && { _now >= (_s select 2) + 1.5 }) then { _s set [4, true]; [_u, _s, "s"] call HP_note; };
				if (_now >= (_s select 3)) then { _s set [3, _now + 3]; [_u, _s, "m"] call HP_note; };
			};
		};
	} forEach HP_units;
	if (_gone) then { HP_units = HP_units select { alive _x }; };
	// Rays, a few milliseconds a frame at most. A job holds the spot and the points as they were when it was noted.
	private _start = diag_tickTime;
	while { HP_jobs isNotEqualTo [] && { diag_tickTime - _start < 0.004 } } do {
		(HP_jobs deleteAt 0) params ["_what", "_key", "_tag", "_which", "_p", "_t", "_u", "_e"];
		private _t1 = diag_tickTime;
		private _line = if (_what == "G") then { [_p, _t, _u, _e] call HP_measure } else { [_p, _t, _u, _e] call HP_ring };
		(format ["%1 %2|%3|%4|%5", _what, _key, _tag, _which, _line]) call HP_log;
		private _ms = (diag_tickTime - _t1) * 1000;
		HP_cost = [(HP_cost select 0) + 1, (HP_cost select 1) + _ms, (HP_cost select 2) max _ms];
	};
};

HP_start = {
	params ["_units"];
	HP_units = +_units;
	{
		_x setVariable ["HP_s", []];
		_x setVariable ["HP_shots", 0];
		_x addEventHandler ["FiredMan", {
			params ["_who", "_weapon"];
			if !(_weapon in ["Throw", "Put"]) then { _who setVariable ["HP_shots", (_who getVariable ["HP_shots", 0]) + 1]; _who setVariable ["HP_shot", time]; };
		}];
	} forEach _units;
	HP_t = [diag_tickTime, time];
	HP_handler = addMissionEventHandler ["EachFrame", { call HP_frame; }];
	(format ["B world=%1 units=%2 version=%3", worldName, count _units, getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")]) call HP_log;
};

HP_stop = {
	removeMissionEventHandler ["EachFrame", HP_handler];
	isNil {
		{
			private _s = _x getVariable ["HP_s", []];
			if (_s isNotEqualTo [] && { alive _x }) then {
				if !(_s select 4) then { [_x, _s, "s"] call HP_note; };
				(format ["E %1|open|fight over||%2", _s select 1, (call HP_now) toFixed 2]) call HP_log;
			};
		} forEach HP_units;
		while { HP_jobs isNotEqualTo [] } do {
			(HP_jobs deleteAt 0) params ["_what", "_key", "_tag", "_which", "_p", "_t", "_u", "_e"];
			(format ["%1 %2|%3|%4|%5", _what, _key, _tag, _which, if (_what == "G") then { [_p, _t, _u, _e] call HP_measure } else { [_p, _t, _u, _e] call HP_ring }]) call HP_log;
		};
	};
	(format ["C holds=%1|jobs=%2|ms=%3|longest=%4|seconds=%5", HP_holds, HP_cost select 0, (HP_cost select 1) toFixed 0, (HP_cost select 2) toFixed 1, (diag_tickTime - (HP_t select 0)) toFixed 0]) call HP_log;
};
