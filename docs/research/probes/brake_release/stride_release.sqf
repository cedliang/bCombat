// The same for a driven step (lib/step.sqf): a soldier who holds cover is attached or taken by a remote-control module in his stride, with
// nothing else locked. He is let go after 1.25 s. Each soldier gets one way of ending his stride:
//   left    nothing is played on him
//   later   his stride is ended half a second after he was taken, if nothing else has started on him
// Line: T who has him|pose sent with it|way|in his stride|how the step ended|animation as he is let go|m from there after 1, 3, 6 and 12 s|
//   s until he last moved|animation then|hands up in between
bcombat_degradation_distance = -1; bcombat_player_positions_until = -1; bcombat_dev_body = false;
HP_pose = "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon";
private _asked = "&& { !([_unit] call bcombat_fnc_body_taken) }";
private _source = toString bcombat_fnc_hop_let_go;
private _i = _source find _asked;
if (_i >= 0) then { bcombat_fnc_hop_let_go = compile ((_source select [0, _i]) + (_source select [_i + count _asked])); };
private _short = "if ([_unit] call bcombat_fnc_body_claimed) then";
private _long = "if ([_unit] call bcombat_fnc_body_claimed || { [_unit] call bcombat_fnc_body_taken }) then";
HP_later = bcombat_fnc_step_stop;
HP_left = bcombat_fnc_step_stop;
_source = toString bcombat_fnc_step_stop;
_i = _source find _short;
if (_i >= 0) then {
	HP_later = compile ((_source select [0, _i]) + _long + (_source select [_i + count _short]));
} else {
	_i = _source find _long;
	HP_left = compile ((_source select [0, _i]) + _short + (_source select [_i + count _long]));
};
(format ["T differ=%1", HP_later isNotEqualTo HP_left]) call HP_log;
bcombat_fnc_step_stop = { _this call ([HP_left, HP_later] select ((_this select 0) getVariable ["HP_way", "left"] == "later")) };
private _zeus = (createGroup [sideLogic, true]) createUnit ["Logic", [100, 100, 0], [], 0, "NONE"];
private _all = [_zeus]; private _threads = [];
private _arms = [];
{ private _who = _x; { private _pose = _x; { _arms append [[_who, _pose, _x], [_who, _pose, _x]]; } forEach ["left", "later"]; } forEach [false, true]; } forEach ["attach", "module"];
{
	private _p = [600 + 60 * (_forEachIndex mod 8), 600 + 60 * floor (_forEachIndex / 8), 0];
	private _u = [west, _p] call BCT_spawnUnit;
	_u allowDamage false; _u allowFleeing 0; _u setDir 0; (group _u) setBehaviour "COMBAT"; (group _u) setCombatMode "BLUE"; _all pushBack _u;
	_u setUnitPosWeak "Middle"; _u setVariable ["bcombat_stance", "Middle"]; doStop _u;
	_u setVariable ["HP_way", _x select 2];
	private _tie = createVehicle ["Land_HelipadEmpty_F", _p, [], 0, "CAN_COLLIDE"]; _all pushBack _tie;
	_threads pushBack ([_u, _x, _zeus, _tie] spawn {
		params ["_u", "_arm", "_zeus", "_tie"];
		_arm params ["_who", "_pose", "_way"];
		[_u, 8] call BCT_waitUnitInit;
		[_u, _u, getPosATL _u, [], time + 300, time + 300] call BCT_fakeCoverHold;
		private _ok = [{ currentCommand _u == "STOP" && { ([_u] call bcombat_fnc_step_pose) == "Middle" } }, 14] call BCT_waitUntil;
		sleep (1 + random 2);
		private _step = [_u, (getPosASL _u) vectorAdd [2.8, 0, 0], 0] call bcombat_fnc_step_start;
		_ok = _ok && { [{ (_step get "state") == "go" && { (_step get "jumps") >= 2 } && { (_step get "stopAt") < 0 } }, 6, 0.01] call BCT_waitUntil } && { (_step get "result") == "" };
		private _t0 = time;
		isNil {
			if (_who == "attach") then { _tie setPosASL getPosASL _u; _u attachTo [_tie]; } else { _u setVariable ["BIS_fnc_moduleRemoteControl_owner", _zeus]; };
			if (_pose) then { _u playMoveNow HP_pose; };
		};
		waitUntil { time >= _t0 + 1.25 };
		private _then = animationState _u;
		isNil { detach _u; _u setVariable ["BIS_fnc_moduleRemoteControl_owner", nil]; };
		private _at = getPosASL _u; private _t1 = time; private _moved = 0; private _up = false;
		private _dist = [1, 3, 6, 12] apply {
			while { time < _t1 + _x } do {
				if (vectorMagnitude velocity _u > 0.3) then { _moved = time - _t1; };
				if ((toLowerANSI animationState _u) find "mstpssur" >= 0) then { _up = true; };
				sleep 0.05;
			};
			(_u distance2D _at) toFixed 1
		};
		(["T", _who, _pose, _way, _ok, _step get "result", _then, _dist joinString "/", _moved toFixed 1, animationState _u, _up] joinString "|") call HP_log;
	});
} forEach _arms;
waitUntil { sleep 0.5; _threads findIf { !scriptDone _x } < 0 };
[_all] call BCT_cleanup;
true
