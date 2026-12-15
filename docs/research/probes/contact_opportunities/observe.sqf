// Pass-through observers for danger queue processing, effects, task admission,
// execution, and release. Preserves exact stock execution and timing; never mutates
// unit AI state, knowledge, or RNG draws.
//
// Modes:
//   "quiet"   : installs no wrappers at all.
//   "minimal" : wraps only danger_handle_queue to log raw [cause, enemyId] entries
//               with zero extra raycasts or targetKnowledge reads (delivery control).
//   "full"    : records raw batches before filtering, pre/post knowledge, reveal/alert/
//               danger/fsm_trigger effects, selected event, task admission/refresh/
//               refusal, fire-task engagement, and task release.

CO_obsMode = "quiet";
CO_batchSeq = 0;
CO_curBatch = 0;
CO_batchEvents = createHashMap;
CO_activeCase = "";

CO_startObserve = {
	params [["_mode", "full", [""]]];
	CO_obsMode = _mode;
	CO_batchSeq = 0;
	CO_curBatch = 0;
	CO_batchEvents = createHashMap;

	if (_mode == "quiet") exitWith { true };

	if (_mode == "minimal") exitWith {
		if (!isNil "CO_origDangerHandle") exitWith { false };
		CO_origDangerHandle = bcombat_fnc_danger_handle_queue;
		bcombat_fnc_danger_handle_queue = {
			private _u = _this param [0, objNull];
			private _q = _this param [1, []];
			private _uId = [_u] call CO_nameOf;
			if (_uId != "" && { _uId select [0, 6] != "other:" }) then {
				CO_batchSeq = CO_batchSeq + 1;
				private _raw = _q apply { [_x param [0, -1], [_x param [3, objNull]] call CO_nameOf] };
				["minBatch", CO_activeCase, CO_batchSeq, round (time * 1000) / 1000, diag_frameNo, _uId, local _u, [_u] call bcombat_fnc_is_in_detail_range, _raw] call BCR_log;
			};
			_this call CO_origDangerHandle
		};
		true
	};

	if (!isNil "CO_origDangerHandle") exitWith { false };

	CO_origProcessQueue = bcombat_fnc_process_danger_queue;
	bcombat_fnc_process_danger_queue = {
		private _ret = _this call CO_origProcessQueue;
		if (CO_curBatch > 0) then {
			private _rec = CO_batchEvents get CO_curBatch;
			if (!isNil "_rec") then {
				private _sel = if (count _ret >= 4) then {
					[_ret select 0, [_ret select 3] call CO_nameOf]
				} else { [] };
				_rec set ["selected", _sel];
			};
		};
		_ret
	};

	CO_origReveal = bcombat_fnc_reveal;
	bcombat_fnc_reveal = {
		if (canSuspend) exitWith { [bcombat_fnc_reveal, _this] call CBA_fnc_directCall };
		private _u = _this param [0, objNull];
		private _e = _this param [1, objNull];
		private _kBefore = if (!isNull _u && { !isNull _e }) then { _u knowsAbout _e } else { -1 };
		private _gBefore = if (!isNull _u && { !isNull _e }) then { ((_u targetKnowledge _e) select 0) || { (_u targetKnowledge _e) select 1 } } else { false };
		_this call CO_origReveal;
		private _kAfter = if (!isNull _u && { !isNull _e }) then { _u knowsAbout _e } else { -1 };
		private _gAfter = if (!isNull _u && { !isNull _e }) then { ((_u targetKnowledge _e) select 0) || { (_u targetKnowledge _e) select 1 } } else { false };
		if (CO_curBatch > 0) then {
			private _rec = CO_batchEvents get CO_curBatch;
			if (!isNil "_rec") then {
				(_rec get "reveals") pushBack [
					[_e] call CO_nameOf,
					round (_kBefore * 1000) / 1000,
					round (_kAfter * 1000) / 1000,
					!_gBefore && { _gAfter }
				];
			};
		};
	};

	CO_origAlertRaise = bcombat_fnc_alert_raise;
	bcombat_fnc_alert_raise = {
		private _u = _this param [0, objNull];
		private _int = _this param [1, 0];
		private _src = _this param [2, ""];
		private _ok = _this call CO_origAlertRaise;
		if (CO_curBatch > 0) then {
			private _rec = CO_batchEvents get CO_curBatch;
			if (!isNil "_rec") then {
				(_rec get "alerts") pushBack [
					round (_int * 100) / 100,
					_src,
					_ok,
					round (([_u] call bcombat_fnc_alert_raw) * 100) / 100
				];
			};
		};
		_ok
	};

	CO_origDangerEsc = bcombat_fnc_danger;
	bcombat_fnc_danger = {
		private _u = _this param [0, objNull];
		private _e = _this param [1, objNull];
		private _b0 = if (!isNull _u) then { behaviour _u } else { "" };
		_this call CO_origDangerEsc;
		private _b1 = if (!isNull _u) then { behaviour _u } else { "" };
		if (CO_curBatch > 0) then {
			private _rec = CO_batchEvents get CO_curBatch;
			if (!isNil "_rec") then {
				(_rec get "escalations") pushBack [[_e] call CO_nameOf, _b0, _b1];
			};
		};
	};

	CO_origFsmTrigger = bcombat_fnc_fsm_trigger;
	bcombat_fnc_fsm_trigger = {
		if (canSuspend) exitWith { [bcombat_fnc_fsm_trigger, _this] call CBA_fnc_directCall };
		private _u = _this param [0, objNull];
		private _ev = _this param [1, 0];
		private _pen = _this param [2, 0];
		private _e = _this param [6, objNull];
		private _ok = _this call CO_origFsmTrigger;
		if (CO_curBatch > 0) then {
			private _rec = CO_batchEvents get CO_curBatch;
			if (!isNil "_rec") then {
				(_rec get "triggers") pushBack [_ev, round (_pen * 100) / 100, [_e] call CO_nameOf, _ok];
			};
		};
		_ok
	};

	CO_origTaskSet = bcombat_fnc_task_set;
	bcombat_fnc_task_set = {
		if (canSuspend) exitWith { [bcombat_fnc_task_set, _this] call CBA_fnc_directCall };
		private _u = _this param [0, objNull];
		private _tName = _this param [1, ""];
		private _prio = _this param [2, -1];
		private _args = _this param [3, []];
		private _uId = [_u] call CO_nameOf;
		private _track = _uId != "" && { _uId select [0, 6] != "other:" };
		private _prevName = "";
		private _prevPrio = -1;
		private _prevHandle = scriptNull;
		private _prevEnemy = "";
		if (_track) then {
			private _cur = _u getVariable "bcombat_task";
			if (!isNil "_cur" && { _cur isEqualType [] } && { count _cur >= 3 } && { (_cur select 0) isEqualType scriptNull } && { !scriptDone (_cur select 0) }) then {
				_prevHandle = _cur select 0;
				_prevName = _cur select 1;
				_prevPrio = _cur select 2;
				if (_prevName == "bcombat_fnc_task_fire") then {
					private _st = _u getVariable "bcombat_fire_state";
					if (!isNil "_st") then { _prevEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf; };
				};
			};
		};
		private _ok = _this call CO_origTaskSet;
		if (_track) then {
			private _targetId = "";
			private _mode = -1;
			if (_tName == "bcombat_fnc_task_fire") then {
				_targetId = [_args param [0, objNull]] call CO_nameOf;
				_mode = _args param [1, 1];
			} else {
				if (_tName == "bcombat_fnc_task_move_to_cover") then {
					_targetId = [_args param [1, objNull]] call CO_nameOf;
				} else {
					if (_tName == "bcombat_fnc_task_throw") then {
						_targetId = [_args param [0, objNull]] call CO_nameOf;
					} else {
						if (_tName == "bcombat_fnc_task_peek") then {
							_targetId = [_args param [1, objNull]] call CO_nameOf;
						};
					};
				};
			};
			private _after = _u getVariable "bcombat_task";
			private _afterHandle = if (!isNil "_after" && { _after isEqualType [] } && { count _after >= 1 }) then { _after select 0 } else { scriptNull };
			private _outcome = if (!_ok) then {
				"refused"
			} else {
				if (!isNull _prevHandle && { _afterHandle isEqualTo _prevHandle }) then {
					if (_prevEnemy == _targetId) then { "refreshed_same" } else { "refreshed_switch" }
				} else {
					"admitted"
				}
			};
			private _row = [
				"taskReq", CO_activeCase, CO_curBatch, round (time * 1000) / 1000, diag_frameNo,
				_uId, _tName, _prio, _targetId, _mode,
				_prevName, _prevPrio, _prevEnemy, _outcome, _ok
			];
			_row call BCR_log;
			if (CO_curBatch > 0) then {
				private _rec = CO_batchEvents get CO_curBatch;
				if (!isNil "_rec") then {
					(_rec get "tasks") pushBack [_tName, _prio, _targetId, _mode, _outcome, _ok];
				};
			};
		};
		_ok
	};

	CO_origTaskFireEngage = bcombat_fnc_task_fire_engage;
	bcombat_fnc_task_fire_engage = {
		if (canSuspend) exitWith { [bcombat_fnc_task_fire_engage, _this] call CBA_fnc_directCall };
		private _u = _this param [0, objNull];
		private _st = _this param [1, createHashMap];
		private _uId = [_u] call CO_nameOf;
		private _track = _uId != "" && { _uId select [0, 6] != "other:" };
		private _eBefore = if (_track && { _st isEqualType createHashMap }) then { [_st getOrDefault ["enemy", objNull]] call CO_nameOf } else { "" };
		private _asgBefore = if (_track) then { [assignedTarget _u] call CO_nameOf } else { "" };
		_this call CO_origTaskFireEngage;
		if (_track && { _st isEqualType createHashMap }) then {
			[
				"fireEngage", CO_activeCase, round (time * 1000) / 1000, diag_frameNo,
				_uId, _eBefore, [_st getOrDefault ["enemy", objNull]] call CO_nameOf,
				_st getOrDefault ["mode", -1],
				_asgBefore, [assignedTarget _u] call CO_nameOf, [getAttackTarget _u] call CO_nameOf,
				_st getOrDefault ["visible", false],
				_st getOrDefault ["directActive", false],
				(_st getOrDefault ["suppressActiveUntil", 0]) > time,
				_st getOrDefault ["lofRejected", false]
			] call BCR_log;
		};
	};

	CO_origTaskSelfClear = bcombat_fnc_task_self_clear;
	bcombat_fnc_task_self_clear = {
		if (canSuspend) exitWith { [bcombat_fnc_task_self_clear, _this] call CBA_fnc_directCall };
		private _u = _this param [0, objNull];
		private _h = _this param [1, scriptNull];
		private _uId = [_u] call CO_nameOf;
		private _track = _uId != "" && { _uId select [0, 6] != "other:" };
		private _task = if (_track) then { _u getVariable "bcombat_task" } else { nil };
		private _match = !isNil "_task" && { _task isEqualType [] } && { count _task >= 3 } && { (_task select 0) isEqualTo _h };
		private _tName = "";
		private _tPrio = -1;
		private _tEnemy = "";
		if (_match) then {
			_tName = _task select 1;
			_tPrio = _task select 2;
			if (_tName == "bcombat_fnc_task_fire") then {
				private _st = _u getVariable "bcombat_fire_state";
				if (!isNil "_st") then { _tEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf; };
			};
		};
		_this call CO_origTaskSelfClear;
		if (_match) then {
			["taskRel", CO_activeCase, round (time * 1000) / 1000, diag_frameNo, _uId, "self", _tName, _tPrio, _tEnemy, "complete"] call BCR_log;
		};
	};

	CO_origTaskClear = bcombat_fnc_task_clear;
	bcombat_fnc_task_clear = {
		if (canSuspend) exitWith { [bcombat_fnc_task_clear, _this] call CBA_fnc_directCall };
		private _u = _this param [0, objNull];
		private _reason = _this param [3, "interrupted"];
		private _uId = [_u] call CO_nameOf;
		private _track = _uId != "" && { _uId select [0, 6] != "other:" };
		private _task = if (_track) then { _u getVariable "bcombat_task" } else { nil };
		private _had = !isNil "_task" && { _task isEqualType [] } && { count _task >= 3 };
		private _tName = "";
		private _tPrio = -1;
		private _tEnemy = "";
		if (_had) then {
			_tName = _task select 1;
			_tPrio = _task select 2;
			if (_tName == "bcombat_fnc_task_fire") then {
				private _st = _u getVariable "bcombat_fire_state";
				if (!isNil "_st") then { _tEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf; };
			};
		};
		_this call CO_origTaskClear;
		if (_had) then {
			["taskRel", CO_activeCase, round (time * 1000) / 1000, diag_frameNo, _uId, "clear", _tName, _tPrio, _tEnemy, _reason] call BCR_log;
		};
	};

	CO_origDangerHandle = bcombat_fnc_danger_handle_queue;
	bcombat_fnc_danger_handle_queue = {
		private _u = _this param [0, objNull];
		private _q = _this param [1, []];
		private _uId = [_u] call CO_nameOf;
		if (_uId == "" || { _uId select [0, 6] == "other:" }) exitWith {
			_this call CO_origDangerHandle
		};

		private _tStart = diag_tickTime;
		CO_batchSeq = CO_batchSeq + 1;
		private _seq = CO_batchSeq;
		private _prevBatch = CO_curBatch;
		CO_curBatch = _seq;

		private _rec = createHashMapFromArray [
			["selected", []],
			["reveals", []],
			["alerts", []],
			["escalations", []],
			["triggers", []],
			["tasks", []]
		];
		CO_batchEvents set [_seq, _rec];

		private _preUnit = [_u] call CO_unitSnap;
		// Snapshot targets [true, 500] live IDs before process_danger_queue runs (read-only).
		private _priorTargets = ((_u targets [true, 500]) select { alive _x }) apply { [_x] call CO_nameOf };
		private _entries = _q apply { [_u, _x, _q] call CO_entryEval };
		private _statsFire0 = missionNamespace getVariable ["bcombat_stats_fire", 0];
		private _statsLof0 = missionNamespace getVariable ["bcombat_stats_lof_blocked", 0];

		_this call CO_origDangerHandle;

		private _postUnit = [
			behaviour _u,
			[_u] call bcombat_fnc_task_get_name,
			((_u getVariable ["bcombat_task", []]) param [2, -1]),
			if (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire") then {
				private _st = _u getVariable "bcombat_fire_state";
				if (!isNil "_st") then { [_st getOrDefault ["enemy", objNull]] call CO_nameOf } else { "" }
			} else { "" },
			[assignedTarget _u] call CO_nameOf,
			[getAttackTarget _u] call CO_nameOf,
			_u getVariable ["bcombat_suppression_level", 0],
			[_u] call bcombat_fnc_suppression_is_active,
			round (([_u] call bcombat_fnc_alert_raw) * 100) / 100,
			((_u getVariable ["bcombat_alert", []]) param [2, ""])
		];
		// Re-read only knprec for fireable entries after process_danger_queue (captures bcombat_fnc_reveal effect).
		private _postKnprec = _q apply {
			private _e = _x param [3, objNull];
			if (isNull _e) then { -1 } else {
				private _k = _u targetKnowledge _e;
				if ((_k select 0) || { _k select 1 }) then {
					if ((_k select 5) > 999) then { 1000 } else { round ((_k select 5) * 1000) / 1000 }
				} else { 1000 }
			}
		};
		private _statsFireDelta = (missionNamespace getVariable ["bcombat_stats_fire", 0]) - _statsFire0;
		private _statsLofDelta = (missionNamespace getVariable ["bcombat_stats_lof_blocked", 0]) - _statsLof0;

		CO_curBatch = _prevBatch;
		CO_batchEvents deleteAt _seq;

		private _elapsedMs = round ((diag_tickTime - _tStart) * 100000) / 100;
		[
			"batch",
			CO_activeCase,
			_seq,
			round (time * 1000) / 1000,
			diag_frameNo,
			_uId,
			_preUnit,
			_priorTargets,
			count _entries,
			_rec get "selected",
			_rec get "reveals",
			_rec get "alerts",
			_rec get "escalations",
			_rec get "triggers",
			_rec get "tasks",
			_postUnit,
			_postKnprec,
			[_statsFireDelta, _statsLofDelta],
			_elapsedMs
		] call BCR_log;
		{
			["bEnt", _seq, _forEachIndex, _x] call BCR_log;
		} forEach _entries;
	};
	true
};

CO_stopObserve = {
	if (!isNil "CO_origDangerHandle") then { bcombat_fnc_danger_handle_queue = CO_origDangerHandle; CO_origDangerHandle = nil; };
	if (!isNil "CO_origProcessQueue") then { bcombat_fnc_process_danger_queue = CO_origProcessQueue; CO_origProcessQueue = nil; };
	if (!isNil "CO_origReveal") then { bcombat_fnc_reveal = CO_origReveal; CO_origReveal = nil; };
	if (!isNil "CO_origAlertRaise") then { bcombat_fnc_alert_raise = CO_origAlertRaise; CO_origAlertRaise = nil; };
	if (!isNil "CO_origDangerEsc") then { bcombat_fnc_danger = CO_origDangerEsc; CO_origDangerEsc = nil; };
	if (!isNil "CO_origFsmTrigger") then { bcombat_fnc_fsm_trigger = CO_origFsmTrigger; CO_origFsmTrigger = nil; };
	if (!isNil "CO_origTaskSet") then { bcombat_fnc_task_set = CO_origTaskSet; CO_origTaskSet = nil; };
	if (!isNil "CO_origTaskFireEngage") then { bcombat_fnc_task_fire_engage = CO_origTaskFireEngage; CO_origTaskFireEngage = nil; };
	if (!isNil "CO_origTaskSelfClear") then { bcombat_fnc_task_self_clear = CO_origTaskSelfClear; CO_origTaskSelfClear = nil; };
	if (!isNil "CO_origTaskClear") then { bcombat_fnc_task_clear = CO_origTaskClear; CO_origTaskClear = nil; };
	CO_curBatch = 0;
	CO_batchEvents = createHashMap;
};
