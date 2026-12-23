// Counts, in a live fight, how often a soldier's normal skill moves and shows what led to it.
// Loaded by one line at the top of bench_teamfight.sqf (see README.md). It changes nothing bCombat decides.
//
// Each call of bcombat_fnc_suppression_apply_skills leaves two marks in the soldier's own history, one before and one
// after the real function. The marks are atomic. The real call between them keeps the environment it was called in, so
// a scheduled call can still be cut in half by the scheduler, and a mark of another call can land between the two.
//   [frame, "in" or "out", call number, caller, can suspend, level, last written, skill now, normal skill]
// A "stale" read is one, by a per-frame handler or an atomic spawned script, that does not match the value read back
// straight after the last completed write.
BSW_real = bcombat_fnc_suppression_apply_skills;
BSW_call = 0;
BSW_units = [];
BSW_log = [];
BSW_calls = createHashMap;
BSW_losses = createHashMap;
BSW_cut = 0;
BSW_most = 0;
BSW_reads = createHashMap;

BSW_mark = {
	params ["_u", "_kind", "_n", "_caller", "_suspend", "_level"];
	private _h = _u getVariable "BSW_h";
	if (isNil "_h") then { _h = []; _u setVariable ["BSW_h", _h]; };
	private _cur = _u skill "aimingAccuracy";
	private _base = _u getVariable ["bcombat_skill_ac", -1];
	// v1.29 keeps one pair of values, the fix a list of [aimingAccuracy, spotDistance, time].
	private _applied = _u getVariable ["bcombat_skill_applied", [-1]];
	private _last = _applied select (count _applied - 1);
	if (_last isEqualType []) then { _last = _last select 0; BSW_most = BSW_most max count _applied } else { _last = _applied select 0 };
	_h pushBack [diag_frameNo, _kind, _n, _caller, _suspend, _level, _last, _cur, _base];
	if (count _h > 14) then { _h deleteAt 0 };
	if (_kind == "in") then {
		private _c = BSW_calls getOrDefault [_caller + (["", "*"] select _suspend), [0], true];
		_c set [0, (_c select 0) + 1];
		if (_base >= 0 && { isNil { _u getVariable "BSW_was" } }) then { _u setVariable ["BSW_was", _base]; BSW_units pushBackUnique _u; };
	} else {
		_u setVariable ["BSW_written", [diag_frameNo, _cur]];
	};
	// Only a call that changes the normal skill shows here, whoever made it.
	private _known = _u getVariable ["BSW_known", _base];
	if (abs (_base - _known) > 0.0005) then {
		private _l = BSW_losses getOrDefault [_caller + (["", "*"] select _suspend), [0], true];
		_l set [0, (_l select 0) + 1];
		if (count BSW_log < 40) then { BSW_log pushBack [str _u, _known, _base, +_h]; };
	};
	_u setVariable ["BSW_known", _base];
};

BSW_caller = {
	// The callers define these names in their own scope and nowhere else.
	if (!isNil "_searchReleased") exitWith { "maintenance" };
	if (!isNil "_winShooter") exitWith { "closer round" };
	if (!isNil "_shouldHold") exitWith { "cover arrival" };
	if (!isNil "_remaining") exitWith { "recovery tick" };
	if (!isNil "_isSilenced") exitWith { "round" };
	if (!isNil "_baseline") exitWith { "setup" };
	if (!isNil "_timeoutMin") exitWith { "event" };
	"other"
};

bcombat_fnc_suppression_apply_skills = {
	params [["_u", objNull], ["_l", 0]];
	private _s = canSuspend;
	private _c = call BSW_caller;
	private _n = 0;
	private _f = diag_frameNo;
	isNil { BSW_call = BSW_call + 1; _n = BSW_call; [_u, "in", _n, _c, _s, _l] call BSW_mark; };
	[_u, _l] call BSW_real;
	isNil {
		[_u, "out", _n, _c, _s, _l] call BSW_mark;
		if (diag_frameNo != _f) then { BSW_cut = BSW_cut + 1; };
	};
	nil
};

BSW_look = {
	params ["_phase"];
	{
		(_x getVariable ["BSW_written", [-9, 0]]) params ["_f", "_v"];
		private _off = diag_frameNo - _f;
		if (_off <= 2) then {
			private _c = BSW_reads getOrDefault [format ["%1+%2", _phase, _off], [0, 0], true];
			private _k = parseNumber (abs ((_x skill "aimingAccuracy") - _v) > 0.0005);
			_c set [_k, (_c select _k) + 1];
		};
	} forEach BSW_units;
};
addMissionEventHandler ["EachFrame", { ["frame"] call BSW_look }];
[] spawn { while { true } do { isNil { ["script"] call BSW_look }; private _f = diag_frameNo; waitUntil { diag_frameNo > _f } } };
[] spawn {
	private _t = 0;
	while { true } do {
		sleep 15;
		_t = _t + 15;
		isNil {
			private _live = BSW_units select { alive _x };
			private _off = _live select { abs ((_x getVariable ["bcombat_skill_ac", -1]) - (_x getVariable "BSW_was")) > 0.005 };
			private _flat = { private _o = []; { _o pushBack [_x, _y] } forEach _this; _o sort true; _o };
			diag_log text format ["[BCOMBAT_TEST] INFO skillwatch %1 s calls=%2 losses=%3 cut=%4 reads(match,stale)=%5 living=%6 lowered=%7 fps=%8 burst=%9 most=%10",
				_t, BSW_calls call _flat, BSW_losses call _flat, BSW_cut, BSW_reads call _flat, count _live, count _off, diag_fps toFixed 0,
				bcombat_suppressive_fire_duration_infantry, BSW_most];
			{
				_x params ["_who", "_from", "_to", "_h"];
				diag_log text format ["[BCOMBAT_TEST] INFO skillwatch loss %1 normal %2 -> %3", _who, _from, _to];
				{ diag_log text format ["[BCOMBAT_TEST] INFO skillwatch   %1", _x] } forEach _h;
			} forEach BSW_log;
			BSW_log = [];
		};
	};
};
