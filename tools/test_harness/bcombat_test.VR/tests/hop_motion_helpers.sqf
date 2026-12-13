// Sample real root motion on every simulation frame through the last stride. This measures turns
// and pauses, not rendered frame rate. Cases are [travel angle relative to facing, metres, running,
// wall offset, use cover task, minimum run-up in metres]. A run-up separates an established
// stride from the first step on which the runner crosses the speed threshold.
params ["_cases", ["_scenario", ""], ["_row", 0], ["_timeout", 10]];

private _bench = _scenario != "";
private _cleanup = [];
private _units = [];
private _runs = [];
if (_bench) then { call BCB_beginIsolationCheck; };
{
	_x params ["_angle", "", ["_running", false], ["_wall", 0]];
	private _pos = if (_bench) then {
		[1100 + 3000 * _forEachIndex, 1700 + 450 * _row, 0]
	} else { [1400 + 100 * _forEachIndex, 7360, 0] };
	private _u = [west, _pos] call BCT_spawnUnit;
	_units pushBack _u;
	_cleanup pushBack _u;
	if (_bench) then { [_u, _forEachIndex] call BCB_watchTrialUnit; };
	_u allowFleeing 0;
	_u setDir ([90 - _angle, 90] select _running);
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "BLUE";
	if (_wall != 0) then {
		private _o = createVehicle ["Land_CncWall4_F", _pos vectorAdd [4, _wall, 0], [], 0, "CAN_COLLIDE"];
		_o setDir 90;
		_cleanup pushBack _o;
	};
} forEach _cases;
{ [[_x] call BCT_waitUnitInit, "Hop runner initialised"] call BCT_assertTrue; } forEach _units;
{
	_x params ["_angle", "_length", ["_running", false], "", ["_task", false], ["_runUp", 0]];
	private _u = _units select _forEachIndex;
	if (_running) then {
		// Start each soldier just before his own trial so he cannot finish the walk while
		// waiting for another runner. Measure the turn relative to the runner's facing.
		private _startPos = getPosATL _u;
		_u doMove (_startPos vectorAdd [45, 0, 0]);
		private _ready = [{
			private _v = velocity _u;
			vectorMagnitude _v > 3.5 && { _u distance2D _startPos >= _runUp }
				&& { cos (([0, 0, 0] getDir _v) - getDir _u) > cos 4 }
		}, 8, 0.03] call BCT_waitUntil;
		[_ready, format ["%1 trial %2 needs a forward run (cmd=%3 state=%4 velocity=%5 facing=%6)",
			_scenario, _forEachIndex, currentCommand _u, animationState _u, velocity _u, getDir _u]] call BCT_assertTrue;
	};
	// Sample the heading before the controller can turn, and the final error before a resumed
	// engine path can move the soldier. Use a separate result array to avoid a cyclic reference.
	isNil {
		if (!_running) then {
			_u switchMove "AmovPercMstpSrasWrflDnon";
			_u setDir (90 - _angle);
		};
		private _dir = getDir _u;
		private _bearing = [90, _dir + _angle] select _running;
		private _dest = (getPosATL _u) vectorAdd [_length * sin _bearing, _length * cos _bearing, 0];
		_dest set [2, 0];
		private _end = [];
		private _hop = createHashMap;
		if (_task) then {
			_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
			_u setVariable ["bcombat_owner_log", []];
			private _cover = [_dest, objNull, 2, createHashMap];
			[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_cover, objNull, "incoming fire"]] call bcombat_fnc_task_set;
		} else {
			private _onEnd = {
				params ["_unit", "", "_goal", "_out"];
				_out pushBack (_unit distance2D _goal);
			};
			private _plan = [_u, _dest] call bcombat_fnc_hop_probe;
			private _own = (expectedDestination _u) param [0, []];
			_hop = [_u, _plan, [], _own, [_onEnd, [_dest, _end]]] call bcombat_fnc_hop_start;
		};
		private _first = abs (((getDir _u - _dir + 540) mod 360) - 180);
		private _sample = createHashMapFromArray [
			["origin", getPosASL _u], ["right", [cos _bearing, -sin _bearing, 0]], ["drift", 0],
			["unit", _u], ["hop", _hop], ["error", _end], ["heading", getDir _u], ["time", time],
			["task", _task], ["start", time], ["goal", _dest], ["duration", "na"],
			["turn", _first], ["inStride", [0, _first] select _running], ["peak", _first], ["turnFrames", parseNumber (_first > 0.05)], ["gap", 0], ["moving", _running]
		];
		_runs pushBack _sample;
		_sample set ["observer", [{
			params ["_s"];
			private _h = _s get "hop";
			private _unit = _s get "unit";
			if (_s get "task") then {
				private _dist = _unit distance2D (_s get "goal");
				if (_dist <= 2 && { (_s get "duration") isEqualTo "na" }) then {
					_s set ["duration", time - (_s get "start")];
				};
				// A sprint can carry on past the cover even after the task reports a hold.
				// Sample the real stop one second after release, before the prior walk resumes.
				if !([_unit] call bcombat_fnc_has_task) then {
					if (isNil { _s get "finished" }) then { _s set ["finished", time]; };
					if (time - (_s get "finished") >= 1 && { (_s get "error") isEqualTo [] }) then {
						(_s get "error") pushBack _dist;
					};
				};
			};
			if (_s get "task" && { !((_s get "duration") isEqualTo "na") || { !isNil { _s get "finished" } } }) exitWith {};
			if (count _h > 0 && { (_h get "result") != "" || { (_h get "braking") != "" } }) exitWith {};
			private _dir = getDir _unit;
			private _change = abs (((_dir - (_s get "heading") + 540) mod 360) - 180);
			if (_change > 0.05) then {
				_s set ["turn", (_s get "turn") + _change];
				_s set ["peak", (_s get "peak") max _change];
				_s set ["turnFrames", (_s get "turnFrames") + 1];
				if (_s get "moving") then { _s set ["inStride", (_s get "inStride") + _change]; };
			};
			_s set ["heading", _dir];
			private _offset = abs (((getPosASL _unit) vectorDiff (_s get "origin")) vectorDotProduct (_s get "right"));
			_s set ["drift", (_s get "drift") max _offset];
			private _speed = vectorMagnitude velocity _unit;
			if (_speed > 1.5) then { _s set ["moving", true]; };
			if (_s get "moving" && { _speed < 1 }) then {
				_s set ["gap", (_s get "gap") + time - (_s get "time")];
			};
			_s set ["time", time];
		}, 0, _sample] call CBA_fnc_addPerFrameHandler];
	};
} forEach _cases;
[{
	(_runs findIf {
		if (_x get "task") then { (_x get "error") isEqualTo [] } else { ((_x get "hop") get "result") == "" }
	}) < 0
}, _timeout, 0.05] call BCT_waitUntil;
if (_bench) then {
	_units call BCB_sampleTrialTargets;
	[_scenario] call BCB_endIsolationCheck;
};
{
	[_x get "observer"] call CBA_fnc_removePerFrameHandler;
	private _u = _x get "unit";
	private _h = _x get "hop";
	if (_x get "task") then {
		private _log = [_u] call BCT_ownerEntries;
		private _arrived = (_log findIf { (_x select 2) in ["arrived", "holding"] }) >= 0;
		_x set ["result", ["missed", "arrived"] select _arrived];
		private _first = _log findIf { (_x select 2) == "moving" };
		_x set ["native", _first >= 0 && { ((_log select _first) select 4) == "doMove" }];
		_x set ["delay", "na"];
	} else {
		if ((_h get "result") == "") then { [_u, "timeout"] call bcombat_fnc_hop_stop; };
		private _animAt = _h getOrDefault ["animAt", -1];
		_x set ["result", _h get "result"];
		_x set ["delay", if (_animAt < 0) then { "na" } else { _animAt - (_h get "start") }];
		if (!isNil { _h get "endedAt" }) then { _x set ["duration", (_h get "endedAt") - (_h get "start")]; };
	};
	_x set ["miss", (_x get "error") param [0, "na"]];
	_x set ["released", (_u checkAIFeature "PATH" && { _u checkAIFeature "MOVE" } && { getForcedSpeed _u < 0 }
		&& { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } })];
} forEach _runs;
[_cleanup] call BCT_cleanup;
_runs
