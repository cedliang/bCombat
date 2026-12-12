// Local to the dedicated benchmark. Both sides use the same observers and legacy read API.
// Older builds omit drive and pressure on protected decisions. Use -1 for both in that case.
// EVENT fields: time, unit, kind, magnitude, raw before/after, recovery deadline.
// SAMPLE fields: second, unit, leader, elapsed, alert, suppression, age, error, distance,
// recovery multiplier, drive, pressure, Press, winner, margin, posture deadline, recovery deadline.
BCB_moraleBegin = {
	BCB_saveAlert = bcombat_fnc_alert_raise;
	BCB_saveTrigger = bcombat_fnc_fsm_trigger;
	BCB_saveAccum = bcombat_fnc_suppression_accumulate;
	BCB_saveRecover = bcombat_fnc_suppression_recover;
	bcombat_fnc_alert_raise = {
		private _subject = _this select 0;
		(_subject getVariable ["bcombat_alert", []]) params [["_level", 0], ["_at", 0]];
		private _before = _level * 0.5 ^ ((time - _at) / bcombat_alert_half_life);
		private _result = _this call BCB_saveAlert;
		if (_result) then {
			diag_log format ["[BCB_EVENT] %1", [time, netId _subject, _this param [2, "alert"], _this select 1, _before, (_subject getVariable "bcombat_alert") select 0, _subject getVariable ["bcombat_suppression_next_recover", -1]]];
		};
		_result
	};
	bcombat_fnc_fsm_trigger = {
		private _bcbEvent = _this param [1, 0];
		_this call BCB_saveTrigger
	};
	bcombat_fnc_suppression_accumulate = {
		private _subject = _this select 0;
		private _before = _subject getVariable ["bcombat_suppression_level", 0];
		private _result = _this call BCB_saveAccum;
		private _kind = if (!isNil "_bcbEvent" && { _bcbEvent == 11 }) then { "hit" } else { ["posture", "pass"] select ((_this select 1) > 0) };
		diag_log format ["[BCB_EVENT] %1", [time, netId _subject, _kind, _this select 1, _before, _subject getVariable ["bcombat_suppression_level", 0], _subject getVariable ["bcombat_suppression_next_recover", -1]]];
		_result
	};
	bcombat_fnc_suppression_recover = {
		private _subject = _this select 0;
		private _before = _subject getVariable ["bcombat_suppression_level", 0];
		private _result = _this call BCB_saveRecover;
		diag_log format ["[BCB_EVENT] %1", [time, netId _subject, "recover", 0, _before, _result, _subject getVariable ["bcombat_suppression_next_recover", -1]]];
		_result
	};
};
BCB_moraleEnd = {
	bcombat_fnc_alert_raise = BCB_saveAlert;
	bcombat_fnc_fsm_trigger = BCB_saveTrigger;
	bcombat_fnc_suppression_accumulate = BCB_saveAccum;
	BCB_saveAccum = nil;
	bcombat_fnc_suppression_recover = BCB_saveRecover;
	BCB_saveAlert = nil;
	BCB_saveTrigger = nil;
	BCB_saveRecover = nil;
};
BCB_moraleSample = {
	{
		private _u = _x;
		private _last = _u getVariable ["BCB_sampleTime", -100];
		if (!alive _u || { time - _last < 0.95 }) then { continue };
		_u setVariable ["BCB_sampleTime", time];
		private _e = _u findNearestEnemy _u;
		([_u, _e] call bcombat_fnc_get_target_knowledge) params ["_known", "_age", "_err", "_point"];
		private _range = if (_known && { _point isNotEqualTo [] }) then { _u distance2D _point } else { -1 };
		(_u getVariable ["bcombat_cover_decision", []]) params ["", ["_choice", ""], ["_opts", []], "", ["_inputs", [0,0]]];
		private _press = -999;
		private _scores = _opts apply { if ((_x select 0) == "press") then { _press = _x select 1; }; _x select 1 };
		_scores sort false;
		private _margin = if (count _scores >= 2) then { (_scores select 0) - (_scores select 1) } else { -1 };
		diag_log format ["[BCB_SAMPLE] %1", [time, netId _u, _u == leader _u, [time - _last, 0] select (_last < 0),
			[_u] call bcombat_fnc_alertness, _u getVariable ["bcombat_suppression_level", 0], _age, _err, _range,
			[_u] call bcombat_fnc_suppression_recovery_factor, _inputs param [0, -1], _inputs param [1, -1], _press, _choice, _margin,
			_u getVariable ["bcombat_suppression_timeout_mid", -1], _u getVariable ["bcombat_suppression_next_recover", -1]]];
	} forEach _this;
};
