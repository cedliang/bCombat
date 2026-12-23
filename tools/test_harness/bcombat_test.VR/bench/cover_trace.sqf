// Observer for research runs: logs every cover decision of a west soldier, with each option it weighed, as [BCA]
// lines for docs/research/probes/cover_ahead/read.py. It wraps bcombat_fnc_cover_choose, calls the original
// unchanged and only reads its result, so the decision is the same. With BCB_traceShadow it then repeats the same
// candidate search (bcombat_fnc_cover_pool) with every protection base raised by 1000 points, which keeps the
// candidates an ordinary search drops for scoring at or below zero, and logs those too. The shadow search costs one
// more search per decision and slows the server a little; it changes no state that the decision reads.
// Lines stay short because the RPT cuts a line at about 1 kB.
//   dec   one per decision: time, unit, trial, leader, command, waypoint, base, threat point, slot, situation inputs
//   opt   one per option the decision scored (stay, continue, press, smoke, cover), with the cover terms
//   sh    one per shadow candidate, score less the 1000 offset, same terms (no path or engage term: those are
//         priced on finalists only)
//   log   one per new owner-log entry of a west soldier, from the bench's own sampling loop
BCB_traceShadow = true;

BCB_traceInstall = {
	if (!isNil "BCB_traceOriginal") exitWith {};
	BCB_traceOriginal = bcombat_fnc_cover_choose;
	BCB_traceSeq = 0;
	bcombat_fnc_cover_choose = {
		private _result = _this call BCB_traceOriginal;
		[_result] call BCB_traceDecision;
		_result
	};
};

BCB_traceRemove = {
	if (isNil "BCB_traceOriginal") exitWith {};
	bcombat_fnc_cover_choose = BCB_traceOriginal;
	BCB_traceOriginal = nil;
};

BCB_tracePos = {
	params ["_p"];
	if (count _p < 2) exitWith { "na,na" };
	format ["%1,%2", (_p select 0) toFixed 1, (_p select 1) toFixed 1]
};

BCB_traceTerms = {
	params ["_terms"];
	if !(_terms isEqualType createHashMap) exitWith { "" };
	(["base", "bonus", "travel", "exposure", "direction", "vertical", "slot", "route", "path", "engage", "switch"] select { _x in _terms })
		apply { format ["%1=%2", _x, (_terms get _x) toFixed 2] } joinString " "
};

BCB_traceDecision = {
	params ["_result"];
	_result params ["_best", "_options", "_cover", "_counts", "_s"];
	private _unit = _s get "unit";
	if (isNull _unit || { side group _unit != west }) exitWith {};
	BCB_traceSeq = BCB_traceSeq + 1;
	private _id = BCB_traceSeq;
	private _grp = group _unit;
	private _wp = currentWaypoint _grp;
	private _wpLive = _wp < count waypoints _grp;
	private _wpPos = if (_wpLive) then { waypointPosition [_grp, _wp] } else { [] };
	private _wpType = if (_wpLive) then { waypointType [_grp, _wp] } else { "" };
	(_s get "anchor") params ["_placed", "_point", "_error"];
	private _radius = bcombat_cover_radius;
	private _reach = ((_radius select 0) max (_radius select 1)) max 1;
	if (_s get "inMotion") then { _reach = _reach min (14 + ((_reach - 14) max 0) * (_s get "drive")); };
	if !(_placed) then { _reach = _reach min 5; };
	diag_log format [
		"[BCA] dec id=%1 t=%2 tr=%3 u=%4 lead=%5 cmd=%6 wpt=%7 wp=%8 base=%9 thr=%10 slot=%11 form=%12 head=%13 trig=%14 search=%15 intent=%16 drive=%17 raw=%18 pres=%19 sup=%20 mot=%21 spd=%22 reach=%23 win=%24 attack=%25 duty=%26 dutyKind=%27",
		_id, time toFixed 2, _unit getVariable ["BCB_trial", -1], netId _unit, [0, 1] select (_unit == leader _unit),
		currentCommand _unit, _wpType, [_wpPos] call BCB_tracePos, [_s get "base"] call BCB_tracePos,
		[[[], _point] select _placed] call BCB_tracePos, [_s get "slot"] call BCB_tracePos, [formationPosition _unit] call BCB_tracePos,
		[_s get "heading"] call BCB_tracePos, _s get "trigger", _s get "search", _s get "intent",
		(_s get "drive") toFixed 3, (_s get "raw") toFixed 2, (_s get "pressure") toFixed 3, (_s get "suppression") toFixed 1,
		[0, 1] select (_s get "inMotion"), (_s get "speed") toFixed 2, _reach toFixed 1, _options find _best,
		[0, 1] select ([_unit] call bcombat_fnc_in_engine_attack),
		[(_s getOrDefault ["duty", []]) param [0, []]] call BCB_tracePos, (_s getOrDefault ["duty", []]) param [1, ""]
	];
	{
		_x params ["_kind", "_score", ["_payload", []]];
		if (_kind == "cover" || { _kind in ["stay", "continue"] }) then {
			private _meta = _payload select 3;
			diag_log format ["[BCA] opt id=%1 i=%2 k=%3 s=%4 pos=%5 cls=%6 h=%7 eng=%8 route=%9 %10",
				_id, _forEachIndex, _kind, _score toFixed 2, [_payload select 0] call BCB_tracePos, _meta getOrDefault ["class", ""],
				_meta getOrDefault ["height", ""], _meta getOrDefault ["engage", ""], _meta getOrDefault ["routeStatus", ""],
				[_meta getOrDefault ["terms", createHashMap]] call BCB_traceTerms];
		} else {
			diag_log format ["[BCA] opt id=%1 i=%2 k=%3 s=%4", _id, _forEachIndex, _kind, _score toFixed 2];
		};
	} forEach _options;
	if (BCB_traceShadow && { (_s get "search") == "ready" } && { (_s get "trigger") != "contact" } && { _placed }) then {
		private _pool = [];
		isNil {
			private _saved = [bcombat_cover_hard_low, bcombat_cover_hard_full, bcombat_cover_soft];
			bcombat_cover_hard_low = (_saved select 0) + 1000;
			bcombat_cover_hard_full = (_saved select 1) + 1000;
			bcombat_cover_soft = (_saved select 2) + 1000;
			_pool = [_s] call bcombat_fnc_cover_pool;
			bcombat_cover_hard_low = _saved select 0;
			bcombat_cover_hard_full = _saved select 1;
			bcombat_cover_soft = _saved select 2;
		};
		{
			_x params ["_score", "_ret"];
			private _meta = _ret select 3;
			private _parts = _meta getOrDefault ["parts", []];
			private _terms = if (_parts isEqualType [] && { count _parts >= 7 }) then { [+_parts] call bcombat_fnc_cover_terms } else { createHashMap };
			if ("base" in _terms) then { _terms set ["base", (_terms get "base") - 1000]; };
			diag_log format ["[BCA] sh id=%1 s=%2 pos=%3 cls=%4 h=%5 obj=%6 %7", _id, (_score - 1000) toFixed 2,
				[_ret select 0] call BCB_tracePos, _meta getOrDefault ["class", ""], _meta getOrDefault ["height", ""],
				typeOf (_ret select 1), [_terms] call BCB_traceTerms];
		} forEach (_pool param [4, []]);
	};
};
