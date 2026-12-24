// -----------------------------------
// bCombat Debug, Telemetry & Diagnostics (MP-Safe)
// -----------------------------------
// DEBUG LEVELS (0-9 reserved):
//  0 = unclassified / startup messages
//  1 = bCombat FSM internal loop
//  3 = Target related messages
//  4 = Cover related messages
//  5 = suppression tracking events
//  6 = tasks
//  7 = stance
//  8 = suppression help / open fire / return fire
//  9 = Incoming fire messages
// 10 = Event Handlers
// 30 = Move to cover
// 40 = Suppressive fire
// 50 = danger (bcombat_fnc_danger)
// 60 = hearing (bcombat_fnc_soundalert)
// 70 = ownership: the decision log of lib/owner.sqf (cover requested, moving, holding, released, ...)
// 80 = renewed formation orders: who was asked about, who got one and what he did next (lib/maintenance.sqf)
// -----------------------------------

if (isNil "bcombat_stats") then {
	bcombat_stats = createHashMap;
};
if (isNil "bcombat_debug_markers") then {
	bcombat_debug_markers = createHashMap;
};
if (isNil "bcombat_debug_show_text") then {
	bcombat_debug_show_text = false;
};
if (isNil "bcombat_stats_handle") then {
	bcombat_stats_handle = scriptNull;
};
if (isNil "bcombat_debug_marker_handle") then {
	bcombat_debug_marker_handle = scriptNull;
};
if (isNil "bcombat_fps_handle") then {
	bcombat_fps_handle = scriptNull;
};

// True when messages of _level are written, for a message that takes work beyond formatting it.
bcombat_fnc_debug_on = {
	params ["_level"];
	bcombat_debug_enable && { _level in bcombat_debug_levels }
};

// Emits filtered RPT logs and strictly local systemChat (never globalChat).
// Accepts either a pre-formatted string or a lazy code block evaluated only when enabled.
bcombat_fnc_debug = {
	params [["_msg", "", ["", {}]], ["_level", 0, [0]]];

	if (!bcombat_debug_enable) exitWith {};
	if !(_level in bcombat_debug_levels) exitWith {};

	private _text = if (_msg isEqualType {}) then { call _msg } else { _msg };

	diag_log format ["%1 [%2 v%3] Frame:%4 L%5: %6", time, bcombat_short_name, bcombat_version, diag_frameNo, _level, _text];

	if (bcombat_debug_chat && { hasInterface }) then {
		systemChat format ["%1 - %2", time, _text];
	};
};

// Headless-safe telemetry counter backed by missionNamespace HashMap `bcombat_stats`.
// Guarded by bcombat_dev_mode so production runs incur zero allocation overhead.
bcombat_fnc_increment_player_stat = {
	if (!bcombat_dev_mode) exitWith {};

	private _key = if (_this isEqualType []) then { _this param [0, "", [""]] } else { _this };
	if !(_key isEqualType "" && { _key != "" }) exitWith {};

	bcombat_stats set [_key, (bcombat_stats getOrDefault [_key, 0]) + 1];
};

// Local-only HUD stats readout reading from bcombat_stats (never touches `player`).
bcombat_fnc_stats = {
	if (!hasInterface) exitWith {};

	if (!scriptDone bcombat_stats_handle) exitWith {};

	bcombat_stats_handle = [] spawn {
		while { bcombat_dev_mode } do {
			private _smoke = format ["%1/%2", bcombat_stats getOrDefault ["bcombat_stats_throw_smoke", 0],
				bcombat_stats getOrDefault ["bcombat_stats_smoke_released", 0]];
			private _cover = bcombat_stats getOrDefault ["bcombat_stats_move_cover", 0];
			private _fire = bcombat_stats getOrDefault ["bcombat_stats_fire", 0];
			private _retFire = bcombat_stats getOrDefault ["bcombat_stats_return_fire", 0];
			private _sup = bcombat_stats getOrDefault ["bcombat_stats_suppress", 0];
			private _lof = bcombat_stats getOrDefault ["bcombat_stats_lof_blocked", 0];
			private _w6 = bcombat_stats getOrDefault ["bcombat_stats_watch_six", 0];
			private _hear = bcombat_stats getOrDefault ["bcombat_stats_hear", 0];
			private _gren = bcombat_stats getOrDefault ["bcombat_stats_hear_grenade", 0];
			private _b1 = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets1", 0];
			private _b2 = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0];
			private _b3 = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets3", 0];

			hintSilent format [
				"TIME: %1\n--------\ncover: %2 | smoke queued/released: %3\nfire: %4 | return: %5 | sup: %6\nlof blk: %7 | watch6: %8\nhear: %9 | grenade: %10\nbullets: %11 / %12 / %13",
				round time, _cover, _smoke, _fire, _retFire, _sup, _lof, _w6, _hear, _gren, _b1, _b2, _b3
			];
			sleep 1;
		};

		bcombat_stats_handle = scriptNull;
	};
};

// Sample on the AI owner, where currentCommand, task handles and cover state are authoritative.
bcombat_fnc_debug_unit_sample = {
	params ["_unit"];
	private _cmd = currentCommand _unit;
	if (_cmd == "") then { _cmd = "no cmd"; };
	if (lifeState _unit == "INCAPACITATED") then { _cmd = "down"; };
	private _task = [_unit] call bcombat_fnc_task_get_name;
	private _taskLabel = switch (_task) do {
		case "": { "idle" };
		case "bcombat_fnc_task_fire": {
			["fire", "overwatch"] select (_unit getVariable ["bcombat_stop_overwatch", false])
		};
		case "bcombat_fnc_task_move_to_cover": { "cover" };
		case "bcombat_fnc_task_throw": {
			((_unit getVariable ["bcombat_task", []]) param [3, []]) param [1, "frag"]
		};
		default { _task };
	};
	private _cover = [_unit] call bcombat_fnc_cover_target;
	private _handoff = [_unit] call bcombat_fnc_cover_hold;
	private _holding = (_handoff param [3, -1]) >= 0;
	private _coverLabel = if (_cover isNotEqualTo []) then {
		format [" | cover %1m", round (_unit distance2D _cover)]
	} else {
		["", " | holding cover"] select (_holding && { _cmd != "STOP" })
	};
	private _log = _unit getVariable ["bcombat_owner_log", []];
	// The cover's own newest entry explains a STOP; the newest entry of any activity goes in the label.
	private _last = [_unit, "cover"] call bcombat_fnc_owner_log_last;
	private _newest = [_unit] call bcombat_fnc_owner_log_last;
	private _pauseLabel = "";
	if (_cmd == "STOP") then {
		private _stopLabel = ["source unknown", "holding cover"] select _holding;
		// The frame a cover walk starts from, or ends in, STOP, before the move or the hold is on record.
		if (!_holding && { _task == "bcombat_fnc_task_move_to_cover" }) then { _stopLabel = "cover move"; };
		if ((_last param [2, ""]) == "retained" && { [_unit, "move"] call bcombat_fnc_owner_holds }) then {
			_stopLabel = format ["cover stop kept: %1", _last select 5];
		} else {
			if (!_holding) then {
				// A cover move that bCombat stopped short (still owning the move claim while a preempting task runs, or in the last 2 s).
				private _lastStop = [];
				{ if ((_x select 4) == "doStop") then { _lastStop = _x; }; } forEach _log;
				if (
					[_unit, "move"] call bcombat_fnc_owner_holds
					|| { (_lastStop param [2, ""]) in ["abandoned", "arrived"] && { time - (_lastStop select 0) <= 2 } }
				) then { _stopLabel = "cover move ended"; };
				// A STOP that outlived bCombat's doFollow hand-back: the soldier followed someone who was stopped.
				if (
					_stopLabel == "source unknown"
					&& { (_last param [2, ""]) == "released" }
					&& { ((_last param [4, ""]) find "doFollow") == 0 }
				) then {
					_stopLabel = format ["after cover hand-back %1s: %2", floor (time - (_last select 0)), _last select 4];
				};
			};
		};
		_cmd = format ["STOP (%1)", _stopLabel];
	} else {
		if (getForcedSpeed _unit == 0 && { [_unit] call bcombat_fnc_is_stopped }) then {
			// "short" is one close burst, "full" the long-standing pause.
			private _kind = (_unit getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["pauseKind", "full"];
			_pauseLabel = format [" | paused to fire (%1)", _kind];
		} else {
			// An engagement that chose not to stop this soldier on the move, in the last 3 s.
			(_unit getVariable ["bcombat_fire_move", [-100, 0]]) params ["_moveTime", "_moveDist"];
			if (_task == "bcombat_fnc_task_fire" && { time - _moveTime <= 3 }) then {
				_pauseLabel = format [" | fire on the move %1m %2m/s", _moveDist, (vectorMagnitude velocity _unit) toFixed 1];
			};
		};
	};
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _alert = round ([_unit] call bcombat_fnc_alertness);
	private _alertLabel = ["", format [" alert %1", _alert]] select (_alert > 0);
	private _danger = _unit getVariable ["bcombat_debug_danger_state", "idle"];
	if !(_unit checkAIFeature "FSM") then { _danger = "off"; };
	// A doMove can be superseded by Arma or the mission. Attribute only the order we issued.
	(_unit getVariable ["bcombat_debug_last_move", ["", -100]]) params ["_lastMove", "_issued"];
	private _moveLabel = if (time - _issued <= 20) then {
		format [" | last %1 %2s", _lastMove, floor (time - _issued)]
	} else { "" };
	private _lofLabel = if (_unit getVariable ["bcombat_lof_sidestep_active", false]) then {
		" | LOF sidestep"
	} else {
		["", " | LOF blocked"] select (_unit getVariable ["bcombat_lof_blocked", false])
	};
	// The newest decision-log entry, for 20 s: "cover released 3s: threat lost, doFollow anchor".
	private _logLabel = "";
	if (_newest isNotEqualTo [] && { time - (_newest select 0) <= 20 }) then {
		_newest params ["_logTime", "_activity", "_phase", "", "_outcome", "_reason"];
		private _detail = [_reason, _outcome] select (_reason == "");
		if (_reason != "" && { !(_outcome in ["", "none"]) }) then { _detail = format ["%1, %2", _reason, _outcome]; };
		_logLabel = format [" | %1 %2 %3s%4", _activity, _phase, floor (time - _logTime), ["", ": " + _detail] select (_detail != "")];
	};
	// The last cover decision, for 10 s: "decide press 6s [press 38 cover 31] d0.9 p0.1".
	private _decideLabel = "";
	(_unit getVariable ["bcombat_cover_decision", []]) params [["_decTime", -100], ["_decWinner", ""], ["_decScores", []], "", ["_decInputs", []]];
	if (time - _decTime <= 10) then {
		private _scoreText = (_decScores apply { format ["%1 %2", _x select 0, _x select 1] }) joinString " ";
		private _inputText = if (_decInputs isEqualTo []) then { "" } else {
			format [" d%1 p%2", (_decInputs select 0) toFixed 1, (_decInputs select 1) toFixed 1]
		};
		_decideLabel = format [" | decide %1 %2s [%3]%4", _decWinner, floor (time - _decTime), _scoreText, _inputText];
	};
	// Destination/target for 3D overlay dotted line + marker: cover hop, cover doMove, MOVE, or ATTACK target.
	private _moveInfo = [];
	if ([_unit] call bcombat_fnc_hop_active) then {
		private _hopDest = (_unit getVariable "bcombat_hop") getOrDefault ["dest", []];
		if (_hopDest isNotEqualTo []) then { _moveInfo = [ASLToAGL _hopDest, "hop"]; };
	} else {
		if (_cover isNotEqualTo []) then {
			// A cover move under an engine ATTACK runs as a moveTo: say so, it starts later and the ATTACK
			// may pull the soldier off it.
			_moveInfo = [_cover, ["cover", "cover moveTo"] select (([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo")];
		} else {
			private _rawCmd = currentCommand _unit;
			if (_rawCmd == "MOVE") then {
				(expectedDestination _unit) params [["_expPos", []], ["_expMode", ""]];
				if (_expPos isNotEqualTo [] && { _expMode != "DoNotPlan" } && { (_unit distance2D _expPos) > 1.0 }) then {
					_moveInfo = [_expPos, "move"];
				};
			} else {
				if (_rawCmd in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) then {
					private _atkTgt = assignedTarget _unit;
					if (isNull _atkTgt || { !alive _atkTgt }) then {
						_atkTgt = (_unit getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["enemy", objNull];
					};
					if (!isNull _atkTgt && { alive _atkTgt }) then {
						_moveInfo = [_atkTgt, "attack"];
					} else {
						(expectedDestination _unit) params [["_expPos", []], ["_expMode", ""]];
						if (_expPos isNotEqualTo [] && { _expMode != "DoNotPlan" } && { (_unit distance2D _expPos) > 1.0 }) then {
							_moveInfo = [_expPos, "attack"];
						};
					};
				};
			};
		};
	};
	[_level, format ["%1 | task %2 | FSM %3 | sup %4%5%6%7%8%9%10", _cmd, _taskLabel, _danger, str _level + _alertLabel, _coverLabel, _pauseLabel, _lofLabel, _moveLabel, _logLabel, _decideLabel], _moveInfo]
};

// One batched request per observing client. Only owners of nearby soldiers reply.
["bcombat_debug_sample_request", {
	params ["_viewer", "_units"];
	if (isNull _viewer) exitWith {};
	private _rows = (_units select { local _x && { alive _x } }) apply {
		[_x, [_x] call bcombat_fnc_debug_unit_sample]
	};
	if (_rows isNotEqualTo []) then {
		["bcombat_debug_sample_reply", _rows, _viewer] call CBA_fnc_targetEvent;
	};
}] call CBA_fnc_addEventHandler;

["bcombat_debug_sample_reply", {
	if (!bcombat_dev_mode) exitWith {};
	{
		_x params ["_unit", "_sample"];
		_unit setVariable ["bcombat_debug_sample", [diag_tickTime, _sample]];
	} forEach _this;
}] call CBA_fnc_addEventHandler;

// Removes all local Draw3D / marker / stats overlays cleanly.
bcombat_fnc_debug_stop = {
	if (!isNil "bcombat_debug_draw3d_eh") then {
		removeMissionEventHandler ["Draw3D", bcombat_debug_draw3d_eh];
		bcombat_debug_draw3d_eh = nil;
	};

	if (!scriptDone bcombat_debug_marker_handle) then {
		terminate bcombat_debug_marker_handle;
	};
	bcombat_debug_marker_handle = scriptNull;
	bcombat_debug_nearby = [];

	{
		deleteMarkerLocal _y;
	} forEach bcombat_debug_markers;
	bcombat_debug_markers = createHashMap;

	if (!scriptDone bcombat_stats_handle) then {
		terminate bcombat_stats_handle;
	};
	bcombat_stats_handle = scriptNull;
};

// Single hasInterface-only Draw3D MissionEH + *Local map marker overlay (zero global objects/markers).
bcombat_fnc_debug_balloons = {
	if (!hasInterface) exitWith {};

	if (isNil "bcombat_debug_draw3d_eh") then {
		bcombat_debug_draw3d_eh = addMissionEventHandler ["Draw3D", {
			if (!bcombat_enable || { !bcombat_dev_mode } || { visibleMap }) exitWith {};

			private _camPos = positionCameraToWorld [0, 0, 0];
			private _maxDistSqr = 150 * 150;

			{
				if (alive _x && { !(_x isKindOf "VirtualMan_F") } && { _x getVariable ["bcombat_initialized", false] }) then {
					private _pos = ASLToAGL (getPosASLVisual _x);
					if ((_camPos distanceSqr _pos) <= _maxDistSqr) then {
						(_x getVariable ["bcombat_debug_sample", [-10, []]]) params ["_sampleTime", "_sample"];
						if (diag_tickTime - _sampleTime > 2) then { continue; };
						_sample params ["_level", "_label", ["_moveInfo", []]];
						private _color = switch (true) do {
							case (fleeing _x): { [0.9, 0.0, 0.9, 0.95] };
							case (_level == 0): { [1, 1, 1, 0.9] };
							case (_level <= 25): { [0.1, 0.9, 0.1, 0.95] };
							case (_level <= 50): { [0.45, 0.7, 1.0, 0.95] };
							case (_level <= 75): { [0.95, 0.9, 0.1, 0.95] };
							default { [0.95, 0.15, 0.15, 0.95] };
						};

						if (bcombat_debug_show_text) then {
							_label = format ["%1 %2 %3 ac=%4 | %5", _x, behaviour _x, unitCombatMode _x, (_x skill "aimingAccuracy") toFixed 1, _label];
						} else {
							_label = format ["%1 %2 | %3", behaviour _x, unitCombatMode _x, _label];
						};

						private _iconPos = [_pos select 0, _pos select 1, (_pos select 2) + 2.2];
						drawIcon3D ["\a3\ui_f\data\map\markers\military\dot_ca.paa", _color, _iconPos, 0.6, 0.6, 0, _label, 1, 0.032, "RobotoCondensed"];

						if (_moveInfo isNotEqualTo []) then {
							_moveInfo params ["_destRef", "_moveKind"];
							private _isAtk = _moveKind == "attack";
							private _destPos = if (_destRef isEqualType objNull) then {
								if (!isNull _destRef && { alive _destRef }) then { ASLToAGL (getPosASLVisual _destRef) } else { [] }
							} else {
								_destRef
							};
							if (_destPos isNotEqualTo []) then {
								private _start = [_pos select 0, _pos select 1, (_pos select 2) + 0.5];
								private _end = [_destPos select 0, _destPos select 1, (_destPos param [2, 0]) + ([0.35, 1.2] select _isAtk)];
								private _vec = _end vectorDiff _start;
								private _len = vectorMagnitude _vec;
								if (_len >= 0.5) then {
									private _lineColor = switch (_moveKind) do {
										case "hop": { [0.0, 0.85, 0.95, 1.0] };
										case "cover": { [0.1, 0.45, 1.0, 1.0] };
										case "cover moveTo": { [0.1, 0.45, 1.0, 1.0] };
										case "attack": { [1.0, 0.1, 0.1, 1.0] };
										default { [1.0, 0.65, 0.0, 1.0] };
									};
									private _dirVec = _vec vectorMultiply (1 / _len);
									private _step = (_len / 40) max 1.1;
									private _dash = _step * 0.55;
									for "_d" from 0 to _len step _step do {
										drawLine3D [
											_start vectorAdd (_dirVec vectorMultiply _d),
											_start vectorAdd (_dirVec vectorMultiply ((_d + _dash) min _len)),
											_lineColor,
											4
										];
									};
									private _markerIcon = ["\a3\ui_f\data\map\markers\military\objective_ca.paa", "\a3\ui_f\data\map\markers\military\destroy_ca.paa"] select _isAtk;
									drawIcon3D [_markerIcon, _lineColor, _end, 0.65, 0.65, 0, format ["%1 %2m", _moveKind, round _len], 1, 0.028, "RobotoCondensed"];
								};
							};
						};
					};
				};
			} forEach (missionNamespace getVariable ["bcombat_debug_nearby", []]);
		}];
	};

	if (scriptDone bcombat_debug_marker_handle) then {
		bcombat_debug_marker_handle = [] spawn {
			while { bcombat_dev_mode } do {
				if (bcombat_enable && { !visibleMap } && { !isNull player }) then {
					bcombat_debug_nearby = ((positionCameraToWorld [0, 0, 0]) nearEntities ["CAManBase", 150]) select {
						alive _x && { !isPlayer _x } && { _x getVariable ["bcombat_initialized", false] }
					};
					if (bcombat_debug_nearby isNotEqualTo []) then {
						["bcombat_debug_sample_request", [player, bcombat_debug_nearby], bcombat_debug_nearby] call CBA_fnc_targetEvent;
					};
				};
				if (bcombat_enable && { visibleMap }) then {
					private _activeKeys = createHashMap;

					{
						if (alive _x && { !(_x isKindOf "VirtualMan_F") } && { _x getVariable ["bcombat_initialized", false] }) then {
							private _key = str _x;
							_activeKeys set [_key, true];

							private _marker = bcombat_debug_markers get _key;
							if (isNil "_marker") then {
								_marker = createMarkerLocal [format ["bcombat_local_m_%1", _key], getPosATL _x];
								_marker setMarkerShapeLocal "ICON";
								_marker setMarkerTypeLocal "mil_triangle";
								_marker setMarkerColorLocal (["ColorBlue", "ColorRed"] select ((side _x) getFriend west < 0.6));
								bcombat_debug_markers set [_key, _marker];
							};

							_marker setMarkerPosLocal (getPosATL _x);
							if (fleeing _x) then {
								_marker setMarkerTypeLocal "mil_dot";
							} else {
								_marker setMarkerTypeLocal "mil_triangle";
								_marker setMarkerDirLocal (getDir _x);
							};
						};
					} forEach allUnits;

					// Remove local markers for dead or deleted units
					private _staleKeys = [];
					{
						if !(_x in _activeKeys) then {
							deleteMarkerLocal _y;
							_staleKeys pushBack _x;
						};
					} forEach bcombat_debug_markers;

					{
						bcombat_debug_markers deleteAt _x;
					} forEach _staleKeys;
				};

				sleep 0.5;
			};

			{
				deleteMarkerLocal _y;
			} forEach bcombat_debug_markers;
			bcombat_debug_markers = createHashMap;
			bcombat_debug_marker_handle = scriptNull;
		};
	};
};

// Detailed 3D overlay toggle (reuses the single Draw3D MissionEH instead of spawning per-unit threads).
bcombat_fnc_debug_text = {
	if (!hasInterface) exitWith {};
	bcombat_debug_show_text = true;
	call bcombat_fnc_debug_balloons;
};

// Local-only FPS readout (no longer mutates bcombat_fnc_is_active).
bcombat_fnc_fps = {
	if (!hasInterface) exitWith {};
	if (!scriptDone bcombat_fps_handle) exitWith {};

	bcombat_fps_handle = [] spawn {
		sleep 1;

		private _min = -1;
		private _sum = 0;
		private _dt = 0;

		while { bcombat_dev_mode } do {
			private _t0 = diag_tickTime;
			sleep 0.1;
			private _t1 = diag_tickTime;
			private _step = (_t1 - _t0) max 0.001;

			_dt = _dt + _step;
			private _minfps = diag_fpsMin;
			_sum = _sum + (diag_fps * _step);

			if (_min == -1 || { _minfps < _min }) then {
				_min = _minfps;
			};

			private _msg = format ["Time: %1\nFPS: %2\nFPS MIN: %3\nFPS AVG: %4", round time, round diag_fps, round _min, round (_sum / _dt)];
			hintSilent _msg;
		};

		bcombat_fps_handle = scriptNull;
	};
};
