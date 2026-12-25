// A soldier is claimed in the middle of a direct hop, and carried or taken by a remote-control module as well. Who ends his stride, and
// what is left of it once he is let go? Each soldier gets one case and one way of braking:
//   master   the brake half a second after the claim, whoever has him by then
//   drop     the same, but given up when he is attached or has a remote-control owner then
//   wait     the same, but held back until he is let go, 10 s at most
//   same     bCombat as built, for the brake that comes at once
//   ask      that brake given up when he is attached or has a remote-control owner
// Times are from the claim. He is let go after 1.25 s. After 20 s everything is unlocked and he is ordered 25 m away.
// Line: B case|brake|in his stride|s until he last moved, after being let go|m from there after 1, 3, 6 and 20 s|animation as he is let go|
//   after 20 s|hands up after 9 s|m gone towards the order in 8 s
bcombat_degradation_distance = -1; bcombat_player_positions_until = -1; bcombat_allow_smoke_grenades = false; bcombat_allow_driven_movement = true;
HP_pose = "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon";
private _asked = "&& { !([_unit] call bcombat_fnc_body_taken) }";
HP_drop = bcombat_fnc_hop_let_go;
private _source = toString bcombat_fnc_hop_let_go;
if (_source find _asked < 0) then {
	private _at = "&& { [_unit, true] call bcombat_fnc_hop_may_brake }";
	private _i = _source find _at;
	HP_drop = compile ((_source select [0, _i]) + _asked + (_source select [_i]));
};
_source = toString HP_drop;
private _i = _source find _asked;
HP_master = compile ((_source select [0, _i]) + (_source select [_i + count _asked]));
HP_wait = {
	params ["_unit", "_hop"];
	private _left = [_hop get "moveL", false];
	_unit setVariable ["bcombat_hop_left", _left];
	private _eh = _unit addEventHandler ["AnimChanged", {
		params ["_unit", ["_anim", ""]];
		private _left = _unit getVariable ["bcombat_hop_left", []];
		if (_left isNotEqualTo [] && { toLowerANSI _anim != (_left select 0) }) then { _left set [1, true]; };
	}];
	private _end = {
		params ["_unit", "_hop", "_left", "_eh"];
		if (isNull _unit) exitWith {};
		_unit removeEventHandler ["AnimChanged", _eh];
		_unit setVariable ["bcombat_hop_left", nil];
		if (!(_left select 1) && { !([_unit] call bcombat_fnc_hop_active) } && { toLowerANSI (animationState _unit) == (_left select 0) } && { [_unit, true] call bcombat_fnc_hop_may_brake }) then {
			_unit playMoveNow (_hop get "stop");
		};
	};
	private _at = time + 0.5;
	[{ params ["_unit", "", "_left", "", "_at"]; time >= _at && { (_left select 1) || { !([_unit] call bcombat_fnc_body_taken) } } }, _end, [_unit, _hop, _left, _eh, _at], 10, _end] call CBA_fnc_waitUntilAndExecute;
};
bcombat_fnc_hop_let_go = { _this call (switch ((_this select 0) getVariable ["HP_brake", ""]) do { case "drop": { HP_drop }; case "wait": { HP_wait }; default { HP_master }; }) };
HP_may = bcombat_fnc_hop_may_brake;
bcombat_fnc_hop_may_brake = {
	private _unit = _this select 0;
	if (_unit getVariable ["HP_brake", ""] == "ask" && { [_unit] call bcombat_fnc_body_taken }) exitWith { false };
	_this call HP_may
};

// [case, what claims him, who has him, from when, his locks end with it, pose, brakes]. Pose: s from the claim, -1 none, -2 as he is let go.
private _three = ["master", "drop", "wait"];
private _two = ["same", "ask"];
private _cases = [
	["locked", "ANIM", "", 0, false, -1, ["master"]],
	["captive", "captive", "", 0, false, -1, ["master"]],
	["locked, attached", "ANIM", "attach", 0.25, false, -1, _three],
	["captive, attached", "captive", "attach", 0.25, false, -1, _three],
	["both, attached, all ends", "both", "attach", 0.25, true, -1, _three],
	["locked, module", "ANIM", "bis", 0.25, false, -1, _three],
	["captive, module", "captive", "bis", 0.25, false, -1, _three],
	["both, attached, pose 0.25", "both", "attach", 0.25, false, 0.25, _three],
	["both, attached, pose 0.4", "both", "attach", 0.25, false, 0.4, _three],
	["both, attached, pose on release", "both", "attach", 0.25, false, -2, _three],
	["attached alone", "", "attach", 0, false, -1, _two],
	["module alone", "", "bis", 0, false, -1, _two],
	["attached alone, pose 0", "", "attach", 0, false, 0, _two],
	["module alone, pose 0", "", "bis", 0, false, 0, _two]
];
private _arms = [];
{ private _c = _x; { _arms pushBack [_c, _x]; } forEach (_c select 6); } forEach _cases;
private _zeus = (createGroup [sideLogic, true]) createUnit ["Logic", [100, 100, 0], [], 0, "NONE"];
private _all = [_zeus]; private _threads = [];
{
	private _p = [600 + 120 * (_forEachIndex mod 6), 600 + 30 * floor (_forEachIndex / 6), 0];
	private _u = [west, _p] call BCT_spawnUnit;
	_u allowDamage false; _u allowFleeing 0; _u setDir 90; (group _u) setBehaviour "AWARE"; (group _u) setCombatMode "BLUE"; _all pushBack _u;
	_u setVariable ["HP_brake", _x select 1];
	private _tie = createVehicle ["Land_HelipadEmpty_F", _p, [], 0, "CAN_COLLIDE"]; _all pushBack _tie;
	_threads pushBack ([_u, _p, _x select 0, _x select 1, _zeus, _tie] spawn {
		params ["_u", "_p", "_case", "_brake", "_zeus", "_tie"];
		_case params ["_name", "_claim", "_who", "_from", "_ends", "_poseAt"];
		[_u, 8] call BCT_waitUnitInit; sleep (3 + random 6);
		[_u, [_u, _p vectorAdd [10, 0, 0]] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start;
		private _ok = [{ [_u] call bcombat_fnc_hop_active && { ((_u getVariable "bcombat_hop") get "runAt") >= 0 } && { vectorMagnitude velocity _u > 2 } }, 8, 0.01] call BCT_waitUntil;
		sleep (0.1 + random 0.5);
		_ok = _ok && { [_u] call bcombat_fnc_hop_active };
		private _take = [{ params ["_u", "_who", "_tie", "_zeus"]; if (_who == "attach") then { _tie setPosASL getPosASL _u; _u attachTo [_tie]; }; if (_who == "bis") then { _u setVariable ["BIS_fnc_moduleRemoteControl_owner", _zeus]; }; }, [_u, _who, _tie, _zeus]];
		private _t0 = time;
		isNil {
			if (_claim in ["captive", "both"]) then { _u setCaptive true; };
			if (_claim == "ANIM") then { _u disableAI "ANIM"; };
			if (_claim == "both") then { { _u disableAI _x } forEach ["MOVE", "AUTOTARGET", "TARGET", "ANIM"]; };
			if (_from == 0) then { (_take select 1) call (_take select 0); };
			if (_poseAt == 0) then { _u playMoveNow HP_pose; };
			// Something of bCombat's own stops the run in the same frame, as an order or another task does.
			if (_claim == "") then { [_u, "test"] call bcombat_fnc_hop_stop; };
		};
		if (_from > 0) then { [_take select 0, _take select 1, _from] call CBA_fnc_waitAndExecute; };
		if (_poseAt > 0) then { [{ _this playMoveNow HP_pose; }, _u, _poseAt] call CBA_fnc_waitAndExecute; };
		waitUntil { time >= _t0 + 1.25 };
		private _then = animationState _u;
		isNil {
			detach _u;
			_u setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
			if (_ends) then { _u setCaptive false; { _u enableAI _x } forEach ["MOVE", "AUTOTARGET", "TARGET", "ANIM"]; };
			if (_poseAt == -2) then { _u playMoveNow HP_pose; };
		};
		private _at = getPosASL _u; private _t1 = time; private _moved = 0; private _dist = []; private _up = false;
		{
			while { time < _t1 + _x } do { if (vectorMagnitude velocity _u > 0.5) then { _moved = time - _t1; }; if (time - _t0 > 8.9 && { time - _t0 < 9.1 }) then { _up = (toLowerANSI animationState _u) find "mstpssur" >= 0; }; sleep 0.05; };
			_dist pushBack ((_u distance2D _at) toFixed 1);
		} forEach [1, 3, 6, 20];
		private _last = animationState _u;
		_u setCaptive false; { _u enableAI _x } forEach ["MOVE", "AUTOTARGET", "TARGET", "ANIM"];
		private _f = getPosASL _u; private _goal = _u getPos [25, 0];
		_u doMove _goal; sleep 8;
		(["B", _name, _brake, _ok, _moved toFixed 1, _dist joinString "/", _then, _last, _up, ((_f distance2D _goal) - (_u distance2D _goal)) toFixed 1] joinString "|") call HP_log;
	});
} forEach _arms;
waitUntil { sleep 0.5; _threads findIf { !scriptDone _x } < 0 };
[_all] call BCT_cleanup;
true
