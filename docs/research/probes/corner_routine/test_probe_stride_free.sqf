// Does a stride need MOVE off? The step with the flag, with nothing, and with a forced speed of 0.001 that a script can tell from
// a mission's. Conditions: his STOP in YELLOW with a known enemy, seen ("stop") or behind a block ("blind"); Arma's ATTACK over his
// STOP in RED ("attack"), and the same with the pulse right before the step ("attack pulse").
// For lib/step.sqf as of 0697fe46, with these lines in the scratch build:
//   bcombat_fnc_step_tick, "turn": private _by = _step getOrDefault ["hold", "flag"]; the snapshot of MOVE only if _by == "flag",
//   and if (_by == "pace") then { _unit forceSpeed 0.001; };
//   bcombat_fnc_step_end: if ((_step getOrDefault ["hold", "flag"]) == "pace") then { _unit forceSpeed -1; };
// One line a step: [PSF] condition|held by|stance|mark|nth|command before|result|metres off the mark|seconds|degrees off|the same 1.5 s
// later|command then|MOVE|animation
private _savedDev = bcombat_dev_body;
bcombat_dev_body = false;
bcombat_step_hold_by = "flag";
private _walks = [["Middle", [0.65, 0], 0], ["Middle", [-0.65, 0], 0], ["Middle", [0, -1.2], 0], ["Middle", [-1.4, 0.6], 0], ["Up", [0.65, 0], 0], ["Up", [-1.5, 0], 0]];
{
	_x params ["_cond", "_reps"];
	for "_rep" from 1 to _reps do {
		private _all = [];
		private _lanes = [];
		{
			private _hold = _x;
			private _hi = _forEachIndex;
			{
				_x params ["_pose", "_mark", "_facing"];
				private _o = [2500 + 40 * _forEachIndex, 2500 + 250 * _hi, 0];
				private _u = [west, _o] call BCT_spawnUnit;
				private _e = [east, _o vectorAdd [0, 80, 0]] call BCT_spawnUnit;
				{ _all pushBack (createVehicle ["Land_VR_Block_01_F", _o vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"]); } forEach [[-20, 0], [-20, 20], [-20, 40], [-20, 60], [-20, 80]];
				{ _x allowDamage false; _x allowFleeing 0; (group _x) setBehaviour "COMBAT"; _x disableAI "FSM"; } forEach [_u, _e];
				(group _e) setCombatMode "BLUE";
				(group _u) setCombatMode (["YELLOW", "RED"] select ("attack" in _cond));
				{ _e disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "COVER"];
				_u setUnitPosWeak _pose; _u setVariable ["bcombat_stance", _pose];
				_u setDir 0; _e setDir 180;
				doStop _u;
				if (_cond == "blind") then { _all pushBack (createVehicle ["Land_VR_Block_05_F", _o vectorAdd [0, 9, 0], [], 0, "CAN_COLLIDE"]); };
				_lanes pushBack createHashMapFromArray [["u", _u], ["e", _e], ["hold", _hold], ["pose", _pose], ["mark", _mark], ["shots", 0]];
				_all append [_u, _e];
			} forEach _walks;
		} forEach (if (_cond == "attack pulse") then { ["none", "none", "none", "flag"] } else { ["flag", "none", "pace"] });
		{ [_x get "u", 8] call BCT_waitUnitInit; } forEach _lanes;
		{ [_x get "u", _x get "u", getPosATL (_x get "u"), [], time + 300, time + 300] call BCT_fakeCoverHold; } forEach _lanes;
		sleep 4;
		{ (_x get "u") reveal [_x get "e", 4]; } forEach _lanes;
		sleep 5;
		for "_k" from 0 to 3 do {
			isNil {
				{
					private _u = _x get "u";
					bcombat_step_hold_by = _x get "hold";
					private _m = (_x get "mark") vectorMultiply ([1, -1] select (_k mod 2 == 1));
					private _cmd = currentCommand _u;
					if (_cond == "attack pulse" && { [_u] call bcombat_fnc_in_engine_attack }) then { private _b = [_u] call bcombat_fnc_attack_pulse; _cmd = format ["%1>%2>%3", _cmd, _b, currentCommand _u]; };
					private _s = [_u, (getPosASL _u) vectorAdd (_m + [0]), getDir _u, createHashMapFromArray [["commands", ["STOP", "ATTACK", "ATTACKFIRE", "FIRE AT POSITION", "FIRE"]], ["pose", _x get "pose"]]] call bcombat_fnc_step_start;
					_s set ["hold", bcombat_step_hold_by];
					_x set ["s", _s]; _x set ["cmd", _cmd]; _x set ["dir", getDir _u];
				} forEach _lanes;
			};
			[{ _lanes findIf { ((_x get "s") get "result") == "" } < 0 }, 8, 0.02] call BCT_waitUntil;
			sleep 1.5;
			{
				private _u = _x get "u"; private _s = _x get "s";
				diag_log text format ["[PSF] %1|%2|%3|%4|%5|cmd %6|%7|err %8|took %9|faced off %10|1.5 s later %11 m|dir %12|cmd %13|MOVE %14|anim %15", _cond, _x get "hold", _x get "pose", _x get "mark", _k, _x get "cmd", _s get "result",
					(_s getOrDefault ["error", -1]) toFixed 2, ((_s getOrDefault ["end", -1]) - (_s get "start")) toFixed 2, (abs ([_s getOrDefault ["faced", 0], (_s get "plan") getOrDefault ["facing", 0]] call bcombat_fnc_step_angle)) toFixed 1,
					(_u distance2D (_s get "mark")) toFixed 2, (abs ([getDir _u, (_s get "plan") getOrDefault ["facing", 0]] call bcombat_fnc_step_angle)) toFixed 1, currentCommand _u, _u checkAIFeature "MOVE", animationState _u];
			} forEach _lanes;
			sleep ([1, 6] select (_cond == "attack pulse"));
		};
		[_lanes apply { _x get "u" }] call BCT_cleanup;
		{ if (!isNull _x) then { deleteVehicle _x } } forEach _all;
		sleep 1;
	};
} forEach [["stop", 2], ["blind", 2], ["attack", 2], ["attack pulse", 3]];
bcombat_step_hold_by = "flag";
bcombat_dev_body = _savedDev;
[true, "ran"] call BCT_assertTrue;
