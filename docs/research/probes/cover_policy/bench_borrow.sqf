// Mechanism control only. No tactical input, mission STOP by the mod,
// hand-back or cover task. A later edit distinguishes the two obligations.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _scenarios = [
	["borrow", 30, 9, true],
	["unmoved", 30, 9, false]
];
private _saved = [bcombat_degradation_distance,bcombat_allow_initiative,bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
{
	_x params ["_name","","","_use"];
	if !([_name] call BCB_runScenario) then { continue };
	private _rows = [];
	private _people = [];
	private _objects = [];
	call BCB_beginIsolationCheck;
	{
		private _idx = _forEachIndex;
		private _base = [920 + 3100 * (_idx mod 3),900 + 3100 * floor (_idx / 3),0];
		private _u = [west,_base] call BCT_spawnUnit;
		private _v = [east,_base vectorAdd [0,160,0]] call BCT_spawnUnit;
		[_u] call BCB_prepPassive;
		[_v] call BCB_prepUnarmed;
		_v disableAI "ALL";
		group _u setBehaviour "AWARE";
		_u setDir 0;
		{ [_x,_idx] call BCB_watchTrialUnit; } forEach [_u,_v];
		_people append [_u,_v];
		private _state = createHashMapFromArray [["step",0],["closest",99],["span",0],["rest",0],["open",true]];
		_rows pushBack [_u,_v,_x,_base vectorAdd [0,320,0],_base vectorAdd [-250,40,0],_state];
	} forEach ["route","point","route","point","route","point","late","stop","midEdit"];
	{ [[_x] call BCT_waitUnitInit,"standalone actor"] call BCT_assertTrue; } forEach _people;
	{ group (_x select 0) addWaypoint [_x select 3,0]; } forEach _rows;
	[[{ _rows findIf { !([_x select 0,_x select 3] call BCT_routePlan) } < 0 },6] call BCT_waitUntil,"initial plans"] call BCT_assertTrue;
	{ if ((_x select 2) == "point") then { (_x select 0) doMove (_x select 3); }; } forEach _rows;
	sleep 4;
	private _start = time;
	isNil {
		_start = time;
		{
			_x params ["_u","_v","_role","_north","","_r"];
			private _from = getPosATL _u;
			private _dest = _from vectorAdd [3,6.5,0];
			private _place = _from vectorAdd [5.5,9.5,0];
			private _wall = createVehicle ["Land_Stone_8m_F",_place,[],0,"CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL _place;
			_objects pushBack _wall;
			_r set ["open",[_u,_v] call BCB_isExposed];
			_r set ["origin",_from];
			_r set ["prev",_from];
			_r set ["dest",_dest];
			_r set ["speed",vectorMagnitude velocity _u];
			_r set ["aligned",[_u,_north] call BCT_routePlan];
			private _plan = [_u,_dest] call bcombat_fnc_hop_probe;
			_r set ["plan",_plan get "why"];
			private _hop = createHashMapFromArray [["result","control"]];
			if (_use && { (_plan get "why") == "" }) then { _hop = [_u,_plan] call bcombat_fnc_hop_start; };
			_r set ["hop",_hop];
		} forEach _rows;
	};
	private _handler = [{
		params ["_cases"];
		{
			_x params ["_u","","","","","_r"];
			private _pos = getPosATL _u;
			_r set ["step", (_r get "step") max (_pos distance2D (_r get "prev"))];
			_r set ["prev",_pos];
		} forEach _cases;
	},0,_rows] call CBA_fnc_addPerFrameHandler;
	waitUntil {
		sleep 0.05;
		private _t = time - _start;
		_people call BCB_sampleTrialTargets;
		{
			_x params ["_u","_v","_role","_north","_west","_r"];
			private _dist = _u distance2D (_r get "dest");
			private _hop = _r get "hop";
			_r set ["closest",(_r get "closest") min _dist];
			private _free = (_hop get "result") != "";
			if (_dist <= 2.2 && { !([_u,_v] call BCB_isExposed) }) then {
				private _since = _r getOrDefault ["since",time,true];
				_r set ["span", (_r get "span") max (time - _since)];
				if (_free && { vectorMagnitude velocity _u < 0.5 }) then {
					private _still = _r getOrDefault ["still",time,true];
					_r set ["rest", (_r get "rest") max (time - _still)];
				} else { _r deleteAt "still"; };
			} else { _r deleteAt "since"; _r deleteAt "still"; };
			if (_t >= 0.5 && { !("early" in _r) }) then {
				_r set ["early",!_free];
				switch (_role) do {
					case "late": { _u doMove (_north vectorAdd [300,-300,0]); };
					case "stop": { doStop _u; };
					case "midEdit": { [group _u,1] setWaypointPosition [_west vectorAdd [100,100,0],0]; };
				};
			};
			if (_t >= 7 && { !("turn" in _r) }) then {
				_r set ["turn",getPosATL _u];
				[group _u,1] setWaypointPosition [_west,0];
			};
		} forEach _rows;
		_t >= 20
	};
	[_handler] call CBA_fnc_removePerFrameHandler;
	{
		_x params ["_u","_v","_role","_north","_west","_r"];
		private _target = switch (_role) do {
			case "point": { _north }; case "late": { _north vectorAdd [300,-300,0] }; default { _west };
		};
		private _gain = ((_r get "turn") distance2D _target) - (_u distance2D _target);
		private _obey = if (_role == "stop") then {
			currentCommand _u == "STOP" && { _u distance2D (_r get "turn") < 1 }
		} else { _gain > 10 && { [_u,_target] call BCT_routePlan } };
		private _hop = _r get "hop";
		private _clean = isNil { _u getVariable "bcombat_hop" } && { isNil { _u getVariable "bcombat_hop_ai_state" } }
			&& { getForcedSpeed _u == -1 } && { (["MOVE","PATH","TARGET","AUTOTARGET"] findIf { !(_u checkAIFeature _x) }) < 0 };
		diag_log format ["[BORROW] %1",[_name,_forEachIndex,_role,_r get "origin",_r get "dest",_r get "plan",_hop get "result",
			_r get "turn",getPosATL _u,currentCommand _u,expectedDestination _u, _target, _hop getOrDefault ["endPos",[]]]];
		private _metrics = [["role",_role],["plan",parseNumber ((_r get "plan") == "")],["start",parseNumber ("start" in _hop)],
			["arrived",parseNumber ((_hop get "result") == "arrived")],["kept",parseNumber _obey],["gain",_gain],["clean",parseNumber _clean],
			["covered",parseNumber ((_r get "span") >= 1)],["paused",parseNumber ((_r get "rest") >= 1)]];
		{ _metrics pushBack [_x,_r get _x]; } forEach ["span","rest","step","closest","speed"];
		{ _metrics pushBack [_x,parseNumber (_r get _x)]; } forEach ["open","early","aligned"];
		[_name,_forEachIndex,_metrics] call BCB_emit;
	} forEach _rows;
	[_name] call BCB_endIsolationCheck;
	[_people + _objects] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
