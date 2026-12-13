// Shared helpers for opt-in A/B benchmark scenarios (`run_tests.py ab`).
// Benchmarks measure behaviour and emit metrics. They assert only fixture sanity, never outcomes,
// because the same scenario runs against two different builds.
// Keep scenarios to bCombat entry points that exist in every build you compare.

BCB_runScenario = {
	params ["_name"];
	if (isNil "BCB_scenarioManifest") exitWith { true };
	[BCT_currentTest, _name] in BCB_scenarioManifest
};

BCB_countForeignEvent = {
	params ["_unit", "_source", "_kind"];
	if (isNull _source) exitWith {};
	private _trial = _unit getVariable ["BCB_trial", -1];
	private _sourceTrial = _source getVariable ["BCB_trial", -1];
	if (_trial >= 0 && { _sourceTrial >= 0 } && { _trial != _sourceTrial }) then {
		BCB_foreignEvents set [_kind, 1 + (BCB_foreignEvents get _kind)];
	};
};

BCB_beginIsolationCheck = {
	BCB_foreignEvents = createHashMapFromArray [["hearing", 0], ["assignedTarget", 0], ["suppressed", 0], ["hit", 0]];
	// Observe the actual recipients of the mod's sound alert before forwarding the
	// original call. The dynamic marker excludes reveals from other code paths.
	BCB_originalSoundAlert = bcombat_fnc_soundalert;
	BCB_originalReveal = bcombat_fnc_reveal;
	bcombat_fnc_soundalert = {
		private _bcbSoundAlert = true;
		_this call BCB_originalSoundAlert
	};
	bcombat_fnc_reveal = {
		if (!isNil "_bcbSoundAlert") then {
			[_this select 0, _this select 1, "hearing"] call BCB_countForeignEvent;
		};
		_this call BCB_originalReveal
	};
};

BCB_watchTrialUnit = {
	params ["_unit", "_trial"];
	_unit setVariable ["BCB_trial", _trial];
	_unit addEventHandler ["Hit", {
		params ["_unit", "_source", "", "_instigator"];
		[_unit, [_source, _instigator] select (!isNull _instigator), "hit"] call BCB_countForeignEvent;
	}];
	_unit addEventHandler ["Suppressed", {
		params ["_unit", "", "_source", "_instigator"];
		[_unit, [_source, _instigator] select (!isNull _instigator), "suppressed"] call BCB_countForeignEvent;
	}];
};

BCB_sampleTrialTargets = {
	{ [_x, assignedTarget _x, "assignedTarget"] call BCB_countForeignEvent; } forEach _this;
};

BCB_endIsolationCheck = {
	params ["_name"];
	bcombat_fnc_soundalert = BCB_originalSoundAlert;
	bcombat_fnc_reveal = BCB_originalReveal;
	BCB_originalSoundAlert = nil;
	BCB_originalReveal = nil;
	private _counts = format ["%1 %2 hearing=%3 assignedTarget=%4 suppressed=%5 hit=%6",
		BCT_currentTest, _name, BCB_foreignEvents get "hearing", BCB_foreignEvents get "assignedTarget",
		BCB_foreignEvents get "suppressed", BCB_foreignEvents get "hit"];
	diag_log format ["[BCOMBAT_TEST] INFO trial isolation %1", _counts];
	[(values BCB_foreignEvents findIf { _x > 0 }) == -1, format ["cross-trial events in %1", _counts]] call BCT_assertTrue;
	BCB_foreignEvents = nil;
};

// Emits one metric row: [BCOMBAT_BENCH] bench=<name> scenario=<id> trial=<n> key=value ...
// Values must not contain spaces. Use 0/1 for flags and "na" for "not applicable / never".
BCB_emit = {
	params ["_scenario", "_trial", "_pairs"];
	diag_log format [
		"[BCOMBAT_BENCH] bench=%1 scenario=%2 trial=%3 %4",
		BCT_currentTest, _scenario, _trial,
		(_pairs apply { format ["%1=%2", _x select 0, _x select 1] }) joinString " "
	];
};

// Build-independent exposure: a FIRE-LOD ray from the shooter's eyes to the target's chest,
// or to a low point when the target is prone. Never uses bCombat's own cover helpers.
BCB_isExposed = {
	params ["_unit", "_shooter"];
	private _height = [1.0, 0.35] select (stance _unit == "PRONE");
	private _target = (getPosASL _unit) vectorAdd [0, 0, _height];
	(lineIntersectsSurfaces [eyePos _shooter, _target, _unit, _shooter, true, 1, "FIRE", "GEOM"]) isEqualTo []
};

// Counts rounds per soldier in BCB_shots and remembers each soldier's last shot in BCB_lastShot.
// Callers create both HashMaps before the fight.
BCB_trackShots = {
	params ["_unit"];
	_unit addEventHandler ["FiredMan", {
		params ["_who"];
		BCB_shots set [netId _who, (BCB_shots getOrDefault [netId _who, 0]) + 1];
		BCB_lastShot set [netId _who, time];
	}];
};

// Build-independent "idle with knowledge": the soldier is in COMBAT, perceives an enemy within 400 m, has
// not fired for 3 s, is standing still and runs no reactive bCombat task. This is the lull the initiative
// layer targets. Initiative tasks (priority 0, which no older build has) count as idle unless they produce
// a shot or a move, so the metric cannot improve just because a task is running. bcombat_fnc_task_get_name
// and the bcombat_task layout [handle, name, priority, args] exist in every build the bench compares.
BCB_isIdleWithKnowledge = {
	params ["_unit"];
	if (!alive _unit || { behaviour _unit != "COMBAT" }) exitWith { false };
	private _enemy = _unit findNearestEnemy _unit;
	if (isNull _enemy) exitWith { false };
	private _perceived = (_unit targetKnowledge _enemy) param [6, [0, 0, 0]];
	if (_perceived isEqualTo [0, 0, 0] || { (getPosASL _unit) distance2D _perceived > 400 }) exitWith { false };
	(([_unit] call bcombat_fnc_task_get_name) == "" || { ((_unit getVariable ["bcombat_task", []]) param [2, 1]) <= 0 })
		&& { time - (BCB_lastShot getOrDefault [netId _unit, -100]) > 3 }
		&& { vectorMagnitude (velocity _unit) < 0.5 }
};

// A subject who keeps its rifle but never fires: hold-fire combat mode, no damage, no AUTOCOMBAT.
// Keep the rifle. Weaponless soldiers animate differently (slower stance changes, no rifle poses).
BCB_prepPassive = {
	params ["_unit"];
	_unit allowDamage false;
	_unit allowFleeing 0;
	_unit disableAI "AUTOCOMBAT";
	(group _unit) setBehaviour "COMBAT";
	(group _unit) setCombatMode "BLUE";
};

// A scripted shooter that must not take part in the fight: no weapons, no damage, no AUTOCOMBAT.
BCB_prepUnarmed = {
	params ["_unit"];
	_unit allowDamage false;
	_unit allowFleeing 0;
	removeAllWeapons _unit;
	_unit disableAI "AUTOCOMBAT";
	(group _unit) setBehaviour "COMBAT";
	(group _unit) setCombatMode "BLUE";
};

// A measured close pass, as delivered by the engine's Suppressed EH. Builds whose
// bullet_incoming takes three arguments ignore the proximity.
BCB_closePass = {
	params ["_unit", "_shooter"];
	_unit setVariable ["bcombat_suppression_time", -999];
	[_unit, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming;
};

// A rifle hit as the engine's Hit EH reports it: source and instigator are the shooter.
BCB_hit = {
	params ["_unit", "_shooter"];
	[_unit, _shooter, 0.2, _shooter] call bcombat_fnc_eh_hit;
};

// Cover move tracer: follows every cover move of _units (bcombat_fnc_cover_target) every 0.25 s until
// BCB_traceStop is true, logs one "[BCB_MOVE] [...]" line per move for offline analysis, and adds per soldier to
// BCB_traceStats (netId -> [arrived, lost, seconds in lost moves, seconds dragged]). A move is lost when it is
// abandoned for one of BCB_traceLostReasons. "Dragged" is the time after the soldier first stood
// BCB_traceDragDist m further from the spot than the closest he had come, in moves that were lost.
// Start with: BCB_traceStop = false; BCB_traceStats = createHashMap; [_units, _tag] spawn BCB_traceMoves.
BCB_traceLostReasons = ["moveTo fell short", "timed out", "not reached", "dragged off by the attack"];
BCB_traceDragDist = 5;
BCB_traceMoves = {
	params ["_units", "_tag", ["_probe", false]];
	private _cur = createHashMap;
	private _pending = [];
	private _follow = [];
	private _finish = {
		params ["_u", "_tr", "_endWhy"];
		_tr set ["tEnd", time];
		_tr set ["dEnd", (getPosASL _u) distance2D (_tr get "spot")];
		_tr set ["endWhy", _endWhy];
		_tr set ["alive", alive _u];
		_pending pushBack [_u, _tr];
		if (_probe) then { _follow pushBack [_u, _tr get "t0", time]; };
	};
	// Read the outcome a moment after the move ended: the decision log entry follows the end of the move.
	private _emit = {
		params ["_u", "_tr"];
		private _all = (_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" };
		private _req = -1;
		{ if ((_x select 2) == "requested" && { (_x select 0) <= (_tr get "t0") + 0.3 }) then { _req = _forEachIndex; }; } forEach _all;
		private _log = _all select [_req max 0, count _all];
		private _end = _log select { (_x select 2) in ["holding", "arrived", "abandoned"] };
		private _phase = "";
		private _reason = "";
		if (_end isNotEqualTo []) then { _phase = (_end select 0) select 2; _reason = (_end select 0) select 5; };
		private _st = BCB_traceStats getOrDefault [netId _u, [0, 0, 0, 0], true];
		if (_phase in ["holding", "arrived"]) then { _st set [0, (_st select 0) + 1]; };
		if (_phase == "abandoned" && { _reason in BCB_traceLostReasons }) then {
			_st set [1, (_st select 1) + 1];
			_st set [2, (_st select 2) + (_tr get "tEnd") - (_tr get "t0")];
			if ((_tr get "tDrag") >= 0) then { _st set [3, (_st select 3) + (_tr get "tEnd") - (_tr get "tDrag")]; };
		};
		if (_probe) then {
			// The task can clear between samples, including on the very frame it crosses the threshold.
			private _crossed = (_tr get "tDrag") >= 0 || { (_tr get "dEnd") >= (_tr get "dmin") + BCB_traceDragDist };
			_u setVariable ["BCB_detour", [
				[0, 1] select _crossed,
				[0, 1] select (_crossed && { _phase in ["holding", "arrived"] }),
				_tr getOrDefault ["stillPlanned", 0]
			]];
			diag_log format ["[BCB_END] %1 %2 %3 %4 %5", _tag, netId _u, _phase, _reason, _u getVariable ["bcombat_cover_decision", []]];
		};
		diag_log format ["[BCB_MOVE] %1", [
			_tag, netId _u, _tr get "t0" toFixed 2, _tr get "tEnd" toFixed 2, format ["%1:%2", _phase, _reason], _tr get "endWhy",
			_tr get "cmd0", _tr get "via", _tr get "d0" toFixed 1, _tr get "dmin" toFixed 1, (_tr get "tmin") - (_tr get "t0") toFixed 2,
			_tr get "dEnd" toFixed 1, _tr get "dmax" toFixed 1, _tr get "angle" toFixed 0, _tr get "atkDist" toFixed 1,
			_tr get "spotAtkDist" toFixed 1, { (_x select 2) == "moving" && { "given again" in (_x select 5) } } count _log,
			_tr get "comp", _tr get "dists", _tr get "alive", _tr get "sup0" toFixed 0
		]];
	};
	while { !(missionNamespace getVariable ["BCB_traceStop", false]) } do {
		sleep 0.25;
		// The first decision sampled after release may be unrelated incoming fire. Keep its timestamp
		// and trigger, without counting it as a retry. Legs near the end of the window are censored.
		if (_probe) then {
			_follow = _follow select {
				_x params ["_u", "_start", "_ended"];
				private _answer = _u getVariable ["bcombat_cover_decision", []];
				private _new = (_answer param [0, -1]) > _ended;
				if (_new || { time - _ended > 4 }) then {
					diag_log format ["[BCB_NEXT] %1", [_tag, netId _u, _start, _ended, [[], _answer] select _new]];
					false
				} else { true }
			};
		};
		{ if (time - ((_x select 1) get "tEnd") >= 1.5) then { _x call _emit; }; } forEach _pending;
		_pending = _pending select { time - ((_x select 1) get "tEnd") < 1.5 };
		{
			private _u = _x;
			private _id = netId _u;
			private _tr = _cur getOrDefault [_id, createHashMap];
			private _spot = if (alive _u) then { [_u] call bcombat_fnc_cover_target } else { [] };
			if (count _tr > 0 && { _spot isNotEqualTo (_tr get "spot") }) then {
				[_u, _tr, ["ended", "respot"] select (_spot isNotEqualTo [])] call _finish;
				_cur deleteAt _id;
				_tr = createHashMap;
			};
			// The attack's own point, read while no cover move is under way (a moveTo replaces it).
			if (_spot isEqualTo [] && { alive _u } && { currentCommand _u in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] }) then {
				(expectedDestination _u) params [["_lep", []]];
				if (_lep isEqualType [] && { count _lep >= 2 }) then { _u setVariable ["BCB_lastAtk", [_lep, time]]; };
			};
			if (_spot isNotEqualTo []) then {
				private _d = (getPosASL _u) distance2D _spot;
				if (count _tr == 0) then {
					(_u getVariable ["BCB_lastAtk", [[], -1e6]]) params ["_ep", "_epT"];
					private _angle = -1;
					private _atkDist = -1;
					private _spotAtkDist = -1;
					if (time - _epT <= 1 && { _ep isEqualType [] } && { count _ep >= 2 }) then {
						_angle = abs (((((_u getDir _spot) - (_u getDir _ep)) + 540) mod 360) - 180);
						_atkDist = _u distance2D _ep;
						_spotAtkDist = _spot distance2D _ep;
					};
					_tr = createHashMapFromArray [
						["t0", time], ["spot", _spot], ["cmd0", currentCommand _u], ["via", ""], ["d0", _d], ["dmin", _d],
						["tmin", time], ["dmax", _d], ["angle", _angle], ["atkDist", _atkDist], ["spotAtkDist", _spotAtkDist],
						["dists", []], ["sup0", _u getVariable ["bcombat_suppression_level", -1]], ["tDrag", -1], ["comp", []]
					];
					_cur set [_id, _tr];
				};
				private _via = [_u, "via", ""] call bcombat_fnc_cover_field;
				if (_via != "" && { (_tr get "via") == "" }) then { _tr set ["via", _via]; };
				if (_d < (_tr get "dmin")) then { _tr set ["dmin", _d]; _tr set ["tmin", time]; };
				if (_d > (_tr get "dmax")) then { _tr set ["dmax", _d]; };
				// When a moveTo first reports completion: [seconds into the move, distance to the spot].
				if ((_tr get "comp") isEqualTo [] && { _via == "moveTo" } && { time - (_tr get "t0") >= 0.5 } && { moveToCompleted _u }) then {
					_tr set ["comp", [(time - (_tr get "t0")) toFixed 1, _d toFixed 1]];
				};
				if ((_tr get "tDrag") < 0 && { _d >= (_tr get "dmin") + BCB_traceDragDist }) then { _tr set ["tDrag", time]; };
				if (_probe) then {
					(expectedDestination _u) params [["_planned", []], ["_mode", ""]];
					private _error = if (count _planned >= 2) then { _planned distance2D _spot } else { -1 };
					if (_d >= (_tr get "dmin") + BCB_traceDragDist && { _error >= 0 && { _error <= 2.5 } }) then {
						_tr set ["stillPlanned", 1];
					};
					private _task = _u getVariable ["bcombat_task", []];
					private _kind = (((_task param [3, []]) param [0, []]) param [2, -1]);
					private _reissues = (_u getVariable ["bcombat_owner_log", []]) select {
						(_x select 0) >= (_tr get "t0") && { (_x select 2) == "moving" } && { "given again" in (_x select 5) }
					};
					private _lastIssue = if (_reissues isEqualTo []) then { _tr get "t0" } else { (_reissues select -1) select 0 };
					diag_log format ["[BCB_LEG] %1", [
						_tag, _u getVariable ["BCB_trial", -1], netId _u, _kind, _via,
						(time - (_tr get "t0")) toFixed 2, getPosATL _u, _spot, _d toFixed 1, currentCommand _u,
						_planned, _mode, _error toFixed 1, vectorMagnitude velocity _u, moveToCompleted _u, moveToFailed _u,
						_u getVariable ["BCB_lastAtk", []], count _reissues, (time - _lastIssue) toFixed 2
					]];
				};
				(_tr get "dists") pushBack (round (_d * 10) / 10);
			};
		} forEach _units;
	};
	{
		private _tr = _cur getOrDefault [netId _x, createHashMap];
		if (count _tr > 0) then { [_x, _tr, "window"] call _finish; };
	} forEach _units;
	sleep 1.5;
	{ _x call _emit; } forEach _pending;
};
