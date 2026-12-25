// Takeovers of the build asked for while a runner's gait changes: how far does he leave the checked ground, by the
// animation he was in? Read with gait_change.py. Line S is a trial, I what getUnitMovesInfo said, how long he had been in
// his animation, the one before it and the time since his pace last changed, R the steps of one who left the ground.
call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
if (isNil "MS_waves") then { MS_waves = 4; };
MS_ground = bcombat_fnc_hop_stop_ground;
bcombat_fnc_hop_stop_ground = { private _t = diag_tickTime; private _r = _this call MS_ground; ["MS %1 %2", ((diag_tickTime - _t) * 1000) toFixed 2, count (_r select 1)] call MS_log; _r };
MS_kinds = ["start", "startsprint", "cap", "uncap", "slow", "steady", "steadysprint", "crouch", "getup", "kneel"];
for "_wave" from 1 to MS_waves do {
	MS_lanes = [];
	for "_i" from 0 to 59 do {
		private _kind = MS_kinds select (_i mod 10);
		private _gait = switch (_kind) do { case "startsprint"; case "steadysprint"; case "cap"; case "slow": { "sprint" }; case "crouch"; case "getup": { "crouch" }; default { "run" } };
		private _u = [[1000 + 62 * (_i mod 30), 1500 + 900 * floor (_i / 30), 0], _gait] call BCT_msRunner;
		_u allowDamage false;
		MS_lanes pushBack createHashMapFromArray [["i", _i], ["u", _u], ["kind", _kind], ["phase", 0], ["wait", random 0.6], ["bearing", ([1, -1] select (floor (_i / 10) mod 2)) * ([100, 135, 170] select floor random 3)]];
	};
	{ [[_x get "u"] call BCT_waitUnitInit, "init"] call BCT_assertTrue; } forEach MS_lanes;
	{ [_x get "u"] call BCT_msRun; } forEach MS_lanes;
	private _t = time;
	private _eh = addMissionEventHandler ["EachFrame", {
		{
			private _r = _x; private _u = _r get "u"; private _kind = _r get "kind";
			switch (_r get "phase") do {
				case 0: {
					private _go = if (_kind select [0, 5] == "start") then { vectorMagnitude velocity _u > 1 } else { [_u, true] call BCT_msSteady };
					if (_go) then {
						_r set ["phase", 1]; _r set ["at", time];
						switch (_kind) do {
							case "cap": { _u forceSpeed 4; };
							case "uncap": { _u forceSpeed -1; (group _u) setSpeedMode "FULL"; };
							case "slow": { _u forceSpeed 2; };
							case "getup": { _u setUnitPos "UP"; };
							case "kneel": { _u setUnitPos "MIDDLE"; };
						};
					};
				};
				case 1: {
					if (time - (_r get "at") >= (_r get "wait")) then {
						_r set ["phase", 2]; _r set ["asked", time];
						_u forceSpeed -1; _u setUnitPos "AUTO"; if (_kind == "crouch") then { _u setUnitPosWeak "MIDDLE"; };
						private _dir = getDir _u + (_r get "bearing");
						private _goal = (getPosATL _u) vectorAdd [7 * sin _dir, 7 * cos _dir, 0]; _goal set [2, 0];
						_r set ["goal", _goal]; _r set ["rows", []]; _r set ["pp", getPosASL _u];
						_u setVariable ["bcombat_owner_log", []];
						_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
						[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set;
					};
				};
				case 2: {
					[_u, _r] call BCT_msSample;
					private _hop = _r get "hop";
					if (!isNil "_hop" && { !("anim" in _r) }) then { _r set ["anim", MS_last getOrDefault [netId _u, "?"]]; _r set ["speed", vectorMagnitude velocity _u]; _r set ["info", MS_info getOrDefault [netId _u, []]]; };
					if (!isNil "_hop" && { !("stand" in _r) } && { (_hop get "takeover") == "turn" }) then { _r set ["stand", time - (_hop get "start")]; };
					if (!isNil "_hop") then { if (getPosASL _u distance2D (_r get "pp") > 0.01) then { (_r get "rows") pushBack [(time - (_hop get "start")) toFixed 2, (getPosASL _u distance2D (_r get "pp")) toFixed 2, animationState _u]; }; };
					_r set ["pp", getPosASL _u];
					if (time - (_r get "asked") > 6) then { _r set ["phase", 3]; };
				};
			};
			private _hist = MS_hist getOrDefault [netId _u, [], true];
			if (_hist isEqualTo [] || { (_hist select -1 select 1) != animationState _u }) then { _hist pushBack [time, animationState _u]; };
			private _hv = MS_vel getOrDefault [netId _u, [], true];
			private _vv = vectorMagnitude velocity _u;
			if (_hv isEqualTo [] || { abs ((_hv select -1 select 1) - _vv) > 0.05 }) then { _hv pushBack [time, _vv]; };
			MS_last set [netId _u, animationState _u];
			MS_info set [netId _u, [getUnitMovesInfo _u, time - (_hist select -1 select 0), if (count _hist > 1) then { _hist select -2 select 1 } else { "-" }, time - (_hv select -1 select 0)]];
		} forEach MS_lanes;
	}];
	MS_last = createHashMap; MS_hist = createHashMap; MS_vel = createHashMap; MS_info = createHashMap;
	waitUntil { sleep 0.25; time - _t > 60 || { (MS_lanes findIf { _x get "phase" < 3 }) < 0 } };
	removeMissionEventHandler ["EachFrame", _eh];
	{
		private _hop = _x getOrDefault ["hop", createHashMap];
		private _n = ([_x get "u"] call BCT_ownerEntries) select { (_x select 2) == "moving" };
		["S %1 %2 bearing=%3 taken=%4 speed=%5 anim=%6 stand=%7 off=%8 result=%9 note=%10", _wave * 100 + (_x get "i"), _x get "kind", _x get "bearing", "takeover" in _hop, (_x getOrDefault ["speed", -1]) toFixed 2, _x getOrDefault ["anim", "-"], (_x getOrDefault ["stand", -1]) toFixed 2, (_x getOrDefault ["off", 0]) toFixed 2, _hop getOrDefault ["result", "-"], ((_n param [0, []]) param [5, "-"]) splitString " " joinString "_"] call MS_log;
		["I %1 %2", _wave * 100 + (_x get "i"), _x getOrDefault ["info", []]] call MS_log;
		if ((_x getOrDefault ["off", 0]) > 0.25) then { ["R %1 %2", _wave * 100 + (_x get "i"), (_x get "rows") select [0, 9]] call MS_log; };
	} forEach MS_lanes;
	[MS_lanes apply { _x get "u" }] call BCT_cleanup;
	sleep 0.5;
};
true
