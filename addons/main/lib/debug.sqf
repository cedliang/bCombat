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
// Guarded by bcombat_diagnostic_overlays so production runs incur zero allocation overhead.
bcombat_fnc_increment_player_stat = {
	if (!bcombat_diagnostic_overlays) exitWith {};

	private _key = if (_this isEqualType []) then { _this param [0, "", [""]] } else { _this };
	if !(_key isEqualType "" && { _key != "" }) exitWith {};

	bcombat_stats set [_key, (bcombat_stats getOrDefault [_key, 0]) + 1];
};

// Local-only HUD stats readout reading from bcombat_stats (never touches `player`).
bcombat_fnc_stats = {
	if (!hasInterface) exitWith {};

	if (!scriptDone bcombat_stats_handle) exitWith {};

	bcombat_stats_handle = [] spawn {
		while { bcombat_diagnostic_overlays } do {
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

// ---- The paths the overlay draws ----
// bCombat's own runs keep their path in the hop record. Arma's plans cannot be read, only heard: PathCalculated names each one
// as it is made. So the machine that runs a soldier's AI listens while a viewer keeps asking about him, and stops
// bcombat_debug_watch_linger seconds after the last request. Without a viewer there is no handler, no record and no loop.
//
// Arma reports the plans of ordinary orders, waypoints and followers who plan their own way (planning modes "LEADER PLANNED"
// and "FORMATION PLANNED"), and he keeps within 1.5 m of them. In COMBAT it plans about 25 m at a time. Followers in step
// with their leader ("DoNotPlanFormation") have no plan (docs/research/probes/overlay_paths).
//
// bcombat_debug_watch (HashMap, machine-local): "eh" the handler, "asked" when a viewer last asked, "plan" Arma's newest plan as
// [points ASL, planning mode, destination, time], "way" the same thinned out (AGL), "hop" the running hop and its path as first
// seen, "rev" and "path" what viewers were last sent.
bcombat_debug_watch_linger = 10;
// Points of one Arma plan sent at most, and how far a dropped point may lie off the line drawn without it.
bcombat_debug_path_points = 40;
bcombat_debug_path_slack = 0.3;
// Farther than this from a plan he is no longer on it.
bcombat_debug_path_stray = 6;
if (isNil "bcombat_debug_watched") then {
	bcombat_debug_watched = [];
	bcombat_debug_watch_pfh = -1;
	bcombat_debug_path_seq = 0;
};

bcombat_fnc_debug_watch = {
	params ["_unit"];
	private _watch = _unit getVariable "bcombat_debug_watch";
	if (isNil "_watch") then {
		_watch = createHashMapFromArray [["plan", []], ["way", []], ["hop", []], ["rev", ""], ["path", []]];
		_watch set ["eh", _unit addEventHandler ["PathCalculated", {
			params ["_unit", "_path"];
			private _watch = _unit getVariable "bcombat_debug_watch";
			if (isNil "_watch") exitWith {};
			(expectedDestination _unit) params [["_dest", []], ["_mode", ""]];
			_watch set ["plan", [_path, _mode, _dest, time]];
			_watch set ["way", []];
		}]];
		_unit setVariable ["bcombat_debug_watch", _watch];
		bcombat_debug_watched pushBack _unit;
		if (bcombat_debug_watch_pfh < 0) then {
			bcombat_debug_watch_pfh = [{
				{
					private _watch = _x getVariable "bcombat_debug_watch";
					if (!isNil "_watch" && { !alive _x || { time - (_watch get "asked") > bcombat_debug_watch_linger } }) then { [_x] call bcombat_fnc_debug_unwatch; };
				} forEach +bcombat_debug_watched;
				bcombat_debug_watched = bcombat_debug_watched - [objNull];
				if (bcombat_debug_watched isEqualTo []) then {
					[bcombat_debug_watch_pfh] call CBA_fnc_removePerFrameHandler;
					bcombat_debug_watch_pfh = -1;
				};
			}, 1] call CBA_fnc_addPerFrameHandler;
		};
	};
	_watch set ["asked", time];
	_watch
};

bcombat_fnc_debug_unwatch = {
	params ["_unit"];
	private _watch = _unit getVariable "bcombat_debug_watch";
	if (isNil "_watch") exitWith {};
	_unit removeEventHandler ["PathCalculated", _watch get "eh"];
	_unit setVariable ["bcombat_debug_watch", nil];
	bcombat_debug_watched = bcombat_debug_watched - [_unit];
};

// How far _point is from the leg _a to _b, and how far along the leg its nearest point is.
bcombat_fnc_debug_off_leg = {
	params ["_point", "_a", "_b"];
	private _leg = _b vectorDiff _a;
	private _len = vectorMagnitude _leg;
	if (_len < 0.01) exitWith { [_point vectorDistance _a, 0] };
	private _along = (((_point vectorDiff _a) vectorDotProduct _leg) / _len) max 0 min _len;
	[_point vectorDistance (_a vectorAdd (_leg vectorMultiply (_along / _len))), _along]
};

// How far _point is from a path, and the metres left along the path from there.
bcombat_fnc_debug_path_left = {
	params ["_points", "_point"];
	private _off = 1e9;
	private _left = 0;
	for "_i" from 1 to count _points - 1 do {
		private _a = _points select (_i - 1);
		private _b = _points select _i;
		([_point, _a, _b] call bcombat_fnc_debug_off_leg) params ["_away", "_along"];
		private _len = _a vectorDistance _b;
		if (_away <= _off) then { _off = _away; _left = _len - _along; } else { _left = _left + _len; };
	};
	[_off, _left]
};

// Arma strings points along a straight stretch too. Only the bends are worth sending, and a few dozen of them.
bcombat_fnc_debug_path_thin = {
	params ["_points"];
	private _kept = [_points select 0];
	private _from = 0;
	private _last = count _points - 1;
	for "_i" from 1 to _last - 1 do {
		private _a = _points select _from;
		private _b = _points select (_i + 1);
		// No look back farther than a dozen points: a long straight plan would be compared with itself over and over.
		private _bend = _i - _from >= 12;
		for "_k" from _from + 1 to _i do {
			if (_bend) exitWith {};
			_bend = (([_points select _k, _a, _b] call bcombat_fnc_debug_off_leg) select 0) > bcombat_debug_path_slack;
		};
		if (_bend) then { _kept pushBack (_points select _i); _from = _i; };
	};
	_kept pushBack (_points select _last);
	_kept select [0, bcombat_debug_path_points]
};

// Arma's plan for the way the soldier is on now, as AGL points, else []. A plan goes with the order it was made for: once
// the destination or the planning mode is another, he has reached its end, or he is well away from it, it is dropped.
bcombat_fnc_debug_plan = {
	params ["_unit", "_watch"];
	(_watch get "plan") params [["_path", []], ["_mode", ""], ["_dest", []]];
	if (_path isEqualTo []) exitWith { [] };
	(expectedDestination _unit) params [["_destNow", []], ["_modeNow", ""]];
	private _way = _watch get "way";
	private _stands = count _path > 1 && { _modeNow == _mode } && { _mode in ["LEADER PLANNED", "FORMATION PLANNED"] }
		// A follower's place moves on while he walks, and an attacked man too.
		&& { _mode == "FORMATION PLANNED" || { currentCommand _unit in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] } || { _dest distance2D _destNow < 1 } }
		&& {
			if (_way isEqualTo []) then {
				_way = [_path apply { ASLToAGL _x }] call bcombat_fnc_debug_path_thin;
				_watch set ["way", _way];
			};
			([_way, ASLToAGL getPosASL _unit] call bcombat_fnc_debug_path_left) params ["_off", "_left"];
			_left > 1 && { _off < bcombat_debug_path_stray }
		};
	if (!_stands) exitWith {
		_watch set ["plan", []];
		_watch set ["way", []];
		[]
	};
	_way
};

// The whole path of the running hop (AGL). A route starts with where he set off. A short hop keeps only its one or two end
// points, so it starts where the overlay first saw him on it.
bcombat_fnc_debug_hop_path = {
	params ["_unit", "_watch", "_hop"];
	if ("route" in _hop) exitWith { (_hop get "route") apply { ASLToAGL _x } };
	(_watch get "hop") params [["_seen", createHashMap], ["_path", []]];
	if !(_seen isEqualRef _hop) then {
		private _legs = _hop get "path";
		_path = ([getPosASL _unit] + (_legs select [_hop get "leg", count _legs])) apply { ASLToAGL _x };
		_watch set ["hop", [_hop, _path]];
	};
	_path
};

// --- Routines ---
// A routine is the how of one kind of place: the corner, the look on a squadmate's sighting, later others. Each one registers
// itself here once, with a name and one function that says where a soldier stands in it. The overlay then writes the name
// and the step over his head and marks the routine's places, so a new routine needs nothing more than its registration:
//   ["corner", { params ["_unit"]; ... }] call bcombat_fnc_routine_register
// The function runs on the soldier's own machine. It returns [] for a soldier who is not in the routine, and otherwise
// [step, places]: the routine's own word for the step he is at, and its places as [[position AGL, label], ...], or [].
bcombat_routines = [];
bcombat_fnc_routine_register = {
	params [["_name", "", [""]], ["_status", {}, [{}]]];
	bcombat_routines = (bcombat_routines select { (_x select 0) != _name }) + [[_name, _status]];
};

// The routine a soldier is in, as [name, step, places], or [] for none. The first one registered that claims him.
bcombat_fnc_routine_of = {
	params [["_unit", objNull, [objNull]]];
	private _found = [];
	{
		private _is = [_unit] call (_x select 1);
		if (_is isNotEqualTo []) exitWith { _found = [_x select 0, _is select 0, _is param [1, []]]; };
	} forEach bcombat_routines;
	_found
};

// Sample on the AI owner, where currentCommand, task handles and cover state are authoritative.
// Returns [suppression, label, move, onward, path, routine]:
//   move    [destination (AGL or the attacked man), kind, metres to go along the path or -1], [] when he goes nowhere
//   onward  where Arma is to walk him once the hop that opens the move is over, [destination, kind], else []
//   path    [true for bCombat's own, false for Arma's plan, points (AGL)], [] when none is known
//   routine [name, step, places] of the routine he is in (bcombat_fnc_routine_of), [] for none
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
		if ([_unit] call bcombat_fnc_is_stopped) then {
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
	private _onward = [];
	private _path = [];
	private _watch = _unit getVariable ["bcombat_debug_watch", createHashMapFromArray [["plan", []], ["way", []], ["hop", []]]];
	private _hop = _unit getVariable "bcombat_hop";
	if (!isNil "_hop") then {
		private _hopDest = ASLToAGL (_hop get "dest");
		_moveInfo = [_hopDest, ["hop", "direct route"] select ("route" in _hop)];
		_path = [true, [_unit, _watch, _hop] call bcombat_fnc_debug_hop_path];
		if (_cover isNotEqualTo [] && { _cover distance2D _hopDest > 2 }) then { _onward = [_cover, "cover"]; };
		// Whatever Arma planned before the hop is over. A plan made during it belongs to the next order.
		if (((_watch get "plan") param [3, 0]) <= (_hop get "start")) then { _watch set ["plan", []]; };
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
		private _plan = [_unit, _watch] call bcombat_fnc_debug_plan;
		if (_plan isNotEqualTo []) then {
			// A follower can be on his way to his place without a command. A step or two there is no move.
			if (_moveInfo isEqualTo [] && { currentCommand _unit == "" } && { (_plan select 0) distance2D (_plan select -1) > 5 }) then {
				_moveInfo = [_plan select -1, "move"];
			};
			if (_moveInfo isNotEqualTo []) then { _path = [false, _plan]; };
		};
	};
	if (_path isNotEqualTo []) then {
		private _points = _path select 1;
		private _dest = _moveInfo select 0;
		if (_dest isEqualType objNull) then { _dest = ASLToAGL getPosASL _dest; };
		// To the end of the path, and on in a straight line where the plan stops short.
		_moveInfo pushBack ((([_points, ASLToAGL getPosASL _unit] call bcombat_fnc_debug_path_left) select 1) + ((_points select -1) distance2D _dest));
	} else {
		if (_moveInfo isNotEqualTo []) then { _moveInfo pushBack -1; };
	};
	[_level, format ["%1 | task %2 | FSM %3 | sup %4%5%6%7%8%9%10", _cmd, _taskLabel, _danger, str _level + _alertLabel, _coverLabel, _pauseLabel, _lofLabel, _moveLabel, _logLabel, _decideLabel], _moveInfo, _onward, _path, [_unit] call bcombat_fnc_routine_of]
};

// One batched request per observing client. Only owners of nearby soldiers reply.
// _known names the path the viewer already has of each soldier, so that a path is sent once and not with every sample.
["bcombat_debug_sample_request", {
	params ["_viewer", "_units", ["_known", []]];
	if (isNull _viewer) exitWith {};
	private _rows = [];
	{
		if (local _x && { alive _x }) then {
			private _watch = [_x] call bcombat_fnc_debug_watch;
			private _sample = [_x] call bcombat_fnc_debug_unit_sample;
			private _path = _sample deleteAt 4;
			if (_path isNotEqualTo (_watch get "path")) then {
				bcombat_debug_path_seq = bcombat_debug_path_seq + 1;
				_watch set ["path", _path];
				// Two machines never use the same name.
				_watch set ["rev", ["", format ["%1:%2", clientOwner, bcombat_debug_path_seq]] select (_path isNotEqualTo [])];
			};
			private _rev = _watch get "rev";
			private _row = [_x, _sample, _rev];
			if (_rev != "" && { _rev != (_known param [_forEachIndex, ""]) }) then { _row pushBack _path; };
			_rows pushBack _row;
		};
	} forEach _units;
	if (_rows isNotEqualTo []) then {
		["bcombat_debug_sample_reply", _rows, _viewer] call CBA_fnc_targetEvent;
	};
}] call CBA_fnc_addEventHandler;

["bcombat_debug_sample_reply", {
	if (!bcombat_diagnostic_overlays) exitWith {};
	{
		_x params ["_unit", "_sample", ["_rev", ""], ["_path", []]];
		_unit setVariable ["bcombat_debug_sample", [diag_tickTime, _sample, _rev]];
		if (_path isNotEqualTo []) then { _unit setVariable ["bcombat_debug_path", [_rev, _path select 1, _path call bcombat_fnc_debug_path_lines]]; };
	} forEach _this;
}] call CBA_fnc_addEventHandler;

// The lines that draw a path, worked out once when it arrives: bCombat's own unbroken, Arma's dashed. They come in short pieces,
// because a line between two far points would run through a hill.
bcombat_fnc_debug_path_lines = {
	params ["_own", "_points"];
	private _total = 0;
	for "_i" from 1 to count _points - 1 do { _total = _total + ((_points select (_i - 1)) vectorDistance (_points select _i)); };
	private _step = (_total / 60) max ([1.1, 2] select _own);
	private _dash = _step * ([0.55, 1] select _own);
	private _lines = [];
	for "_i" from 1 to count _points - 1 do {
		private _a = (_points select (_i - 1)) vectorAdd [0, 0, 0.35];
		private _b = (_points select _i) vectorAdd [0, 0, 0.35];
		private _len = _a vectorDistance _b;
		if (_len < 0.05) then { continue; };
		private _dir = (_b vectorDiff _a) vectorMultiply (1 / _len);
		// Each leg starts with a piece and is divided evenly, so that a bend always shows.
		for "_d" from 0 to (_len - 0.01) step _step do {
			_lines pushBack [_a vectorAdd (_dir vectorMultiply _d), _a vectorAdd (_dir vectorMultiply ((_d + _dash) min _len))];
		};
	};
	_lines
};

// A straight dashed line and the marker at its end. No path is known there, so the line is faint.
bcombat_fnc_debug_draw_straight = {
	params ["_start", "_end", "_color"];
	private _vec = _end vectorDiff _start;
	private _len = vectorMagnitude _vec;
	if (_len < 0.5) exitWith {};
	private _faint = +_color;
	_faint set [3, 0.35];
	private _dirVec = _vec vectorMultiply (1 / _len);
	private _step = (_len / 40) max 1.1;
	private _dash = _step * 0.55;
	for "_d" from 0 to _len step _step do {
		drawLine3D [_start vectorAdd (_dirVec vectorMultiply _d), _start vectorAdd (_dirVec vectorMultiply ((_d + _dash) min _len)), _faint, 4];
	};
};

bcombat_fnc_debug_move_color = {
	switch (_this) do {
		case "hop"; case "direct route": { [0.0, 0.85, 0.95, 1.0] };
		case "cover"; case "cover moveTo": { [0.1, 0.45, 1.0, 1.0] };
		case "attack": { [1.0, 0.1, 0.1, 1.0] };
		default { [1.0, 0.65, 0.0, 1.0] };
	}
};

bcombat_fnc_debug_draw_marker = {
	params ["_kind", "_at", "_metres", "_color"];
	private _icon = ["\a3\ui_f\data\map\markers\military\objective_ca.paa", "\a3\ui_f\data\map\markers\military\destroy_ca.paa"] select (_kind == "attack");
	drawIcon3D [_icon, _color, _at, 0.65, 0.65, 0, format ["%1 %2m", _kind, round _metres], 1, 0.028, "RobotoCondensed"];
};

// A soldier in a routine: its name and the step he is at over his head, and each of its places marked and joined to him.
// Violet, which no move and no level of suppression uses.
bcombat_fnc_debug_draw_routine = {
	params ["_pos", "_routine"];
	_routine params ["_name", "_step", ["_places", []]];
	private _color = [0.75, 0.5, 1.0, 1.0];
	drawIcon3D ["", _color, _pos vectorAdd [0, 0, 2.6], 0, 0, 0, format ["%1: %2", toUpper _name, _step], 2, 0.036, "RobotoCondensedBold"];
	private _from = _pos vectorAdd [0, 0, 0.5];
	{
		_x params ["_at", ["_label", ""]];
		private _mark = _at vectorAdd [0, 0, 0.2];
		drawIcon3D ["\a3\ui_f\data\map\markers\military\box_ca.paa", _color, _mark, 0.45, 0.45, 0, _label, 1, 0.028, "RobotoCondensed"];
		if (_from distance _mark > 0.6) then { drawLine3D [_from, _mark, _color, 4]; };
	} forEach _places;
};

// A soldier's move: his path where one is known, a faint straight line for the rest, and the marker where he is going. The
// marker shows the metres to go along the path. Without a path they are the straight distance.
bcombat_fnc_debug_draw_move = {
	params ["_unit", "_pos", "_moveInfo", "_onward", "_rev"];
	_moveInfo params ["_dest", "_kind", ["_metres", -1]];
	if (_dest isEqualType objNull) then { _dest = if (alive _dest) then { ASLToAGL (getPosASLVisual _dest) } else { [] }; };
	if (_dest isEqualTo []) exitWith {};
	private _color = _kind call bcombat_fnc_debug_move_color;
	private _end = [_dest select 0, _dest select 1, (_dest param [2, 0]) + ([0.35, 1.2] select (_kind == "attack"))];
	(_unit getVariable ["bcombat_debug_path", []]) params [["_has", ""], ["_points", []], ["_lines", []]];
	if (_rev != "" && { _rev == _has }) then {
		{ drawLine3D [_x select 0, _x select 1, _color, 4]; } forEach _lines;
		private _stop = (_points select -1) vectorAdd [0, 0, 0.35];
		if (_stop distance2D _end > 3) then { [_stop, _end, _color] call bcombat_fnc_debug_draw_straight; };
	} else {
		private _start = _pos vectorAdd [0, 0, 0.5];
		_metres = _start vectorDistance _end;
		[_start, _end, _color] call bcombat_fnc_debug_draw_straight;
	};
	if (_metres >= 0.5) then { [_kind, _end, _metres, _color] call bcombat_fnc_debug_draw_marker; };
	if (_onward isEqualTo []) exitWith {};
	_onward params ["_next", "_nextKind"];
	private _nextColor = _nextKind call bcombat_fnc_debug_move_color;
	private _nextEnd = [_next select 0, _next select 1, (_next param [2, 0]) + 0.35];
	[_end, _nextEnd, _nextColor] call bcombat_fnc_debug_draw_straight;
	[_nextKind, _nextEnd, _metres + (_end distance2D _nextEnd), _nextColor] call bcombat_fnc_debug_draw_marker;
};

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
	// Another viewer's next request starts the listening again.
	{ [_x] call bcombat_fnc_debug_unwatch; } forEach +bcombat_debug_watched;
	{ _x setVariable ["bcombat_debug_path", nil]; } forEach allUnits;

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
			if (!bcombat_enable || { !bcombat_diagnostic_overlays } || { visibleMap }) exitWith {};

			private _camPos = positionCameraToWorld [0, 0, 0];
			private _maxDistSqr = 150 * 150;

			{
				if (alive _x && { !(_x isKindOf "VirtualMan_F") } && { _x getVariable ["bcombat_initialized", false] }) then {
					private _pos = ASLToAGL (getPosASLVisual _x);
					if ((_camPos distanceSqr _pos) <= _maxDistSqr) then {
						(_x getVariable ["bcombat_debug_sample", [-10, []]]) params ["_sampleTime", "_sample", ["_rev", ""]];
						if (diag_tickTime - _sampleTime > 2) then { continue; };
						_sample params ["_level", "_label", ["_moveInfo", []], ["_onward", []], ["_routine", []]];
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

						if (_moveInfo isNotEqualTo []) then { [_x, _pos, _moveInfo, _onward, _rev] call bcombat_fnc_debug_draw_move; };
						if (_routine isNotEqualTo []) then { [_pos, _routine] call bcombat_fnc_debug_draw_routine; };
					};
				};
			} forEach (missionNamespace getVariable ["bcombat_debug_nearby", []]);
		}];
	};

	if (scriptDone bcombat_debug_marker_handle) then {
		bcombat_debug_marker_handle = [] spawn {
			while { bcombat_diagnostic_overlays } do {
				if (bcombat_enable && { !visibleMap } && { !isNull player }) then {
					bcombat_debug_nearby = ((positionCameraToWorld [0, 0, 0]) nearEntities ["CAManBase", 150]) select {
						alive _x && { !isPlayer _x } && { _x getVariable ["bcombat_initialized", false] }
					};
					if (bcombat_debug_nearby isNotEqualTo []) then {
						private _known = bcombat_debug_nearby apply { (_x getVariable ["bcombat_debug_path", [""]]) select 0 };
						["bcombat_debug_sample_request", [player, bcombat_debug_nearby, _known], bcombat_debug_nearby] call CBA_fnc_targetEvent;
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

		while { bcombat_diagnostic_overlays } do {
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
