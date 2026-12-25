// The corner routine in a hold without a leader, and against the rule that lays a holder down (docs/plans/corner_routine.md#the-merged-build).
// Lanes of tests\corner_fixture.sqf, both dev features' code as it is; nothing here changes it.
//   locked      his leader is dead and no other is named: he is held by the lock (bcombat_fnc_cover_lock). What the routine does, until and after
//               a leader is named
//   stride      the same hold without the routine; two seconds in he is asked for the step to the corner, with the lock's cap on his speed
//   strideFree  the same with the cap taken off for the step
//   strideStop  the same step under an ordinary STOP
//   duck        an ordinary hold in which he has been told to stay and lie down, as a man under fire who decides to stay. With the routine
//   duckAlone   the same without the routine
//   sentFire    an ordinary hold without the routine: a moveTo, and at once a fire task
//   ordered     an ordinary hold without the routine, in view of his enemy: he has fired and gets a doMove
//   [CUL] [lane, side, [[seconds since the hold, state, why, command, forced speed, does somebody lead], ... at every change]]
//   [CUS] [lane, side, result of the step, seconds, metres to go at the start, metres off the mark at its end, five seconds later, his own combat
//         mode before "BLUE" was given and half a second after, does somebody lead by then]
//   [CUD] [lane, side, frames by [seated or not, stance], seats, turns, what ended the routine]
//   [CUM] [lane, side, metres on six seconds later, command, forced speed]
private _names = ["bcombat_dev_body", "bcombat_degradation_distance", "bcombat_allow_grenades", "bcombat_allow_halt_cover"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;
// The hold must not end because its cap is off for a moment.
CU_review = bcombat_fnc_cover_lock_review;
bcombat_fnc_cover_lock_review = { if ((_this select 0) getVariable ["CU_free", false]) exitWith { true }; _this call CU_review };
private _cases = [];
{
	_x params ["_label", "_many", "_seconds"];
	for "_i" from 1 to _many do { _cases pushBack [_label, "corner", [1, -1] select (_i mod 2), "YELLOW", _seconds]; };
} forEach [["locked", 4, 60], ["stride", 4, 60], ["strideFree", 4, 60], ["strideStop", 4, 60], ["duck", 3, 22], ["duckAlone", 3, 22], ["sentFire", 2, 40], ["ordered", 6, 40]];
private _lanes = [_cases, [1200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{
	private _u = _x get "u";
	private _label = _x get "label";
	private _unled = _label in ["locked", "stride", "strideFree"];
	_x insert [["unled", _unled], ["log", []], ["frames", createHashMap], ["key", []]];
	_all append ([_u, _x get "e"] + (_x get "things"));
	[[_u, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
	private _side = _x get "mirror";
	private _origin = _x get "origin";
	// Behind the lane's walls, so that nobody sees the leader fall.
	private _men = [[-3, -21], [-12, -24]] apply {
		private _man = (group _u) createUnit ["B_Soldier_F", ([_origin, _side] + _x) call BCT_cornerAt, [], 0, "CAN_COLLIDE"];
		_man allowDamage false;
		_man allowFleeing 0;
		{ _man disableAI _x; } forEach ["PATH", "TARGET", "AUTOTARGET", "FSM"];
		_all pushBack _man;
		_man
	};
	(_men select 0) setRank "LIEUTENANT";
	(_men select 1) setRank "SERGEANT";
	(group _u) selectLeader (_men select 0);
	_x set ["chief", _men select 0];
	// A combat mode given to a squad without a leader does not reach its men, so his leave to fire comes before.
	if (_unled) then { _u disableAI "PATH"; _u doFollow (_men select 0); (group _u) setCombatMode "YELLOW"; };
} forEach _lanes;
sleep 6;
isNil { { if (_x get "unled") then { (_x get "chief") allowDamage true; (_x get "chief") setDamage 1; }; } forEach _lanes; };
sleep 1;
CU_hold = {
	params ["_lane"];
	private _u = _lane get "u";
	private _e = _lane get "e";
	private _at = getPosATL _u;
	_u reveal [_e, 4];
	[_u, _at, "incoming fire", -1] call bcombat_fnc_cover_begin;
	[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
	if (_lane get "unled") then { [_u, _at] call bcombat_fnc_cover_lock; } else { [_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued; };
	[_u] call bcombat_fnc_cover_end_move;
	[_u, time + (_lane get "seconds"), time + (_lane get "seconds"), 4, _e] call bcombat_fnc_cover_hold_begin;
	_u enableAI "PATH";
	(group _u) setCombatMode (_lane get "mode");
	_lane set ["heldAt", time];
	_lane set ["r", _u getVariable ["bcombat_corner", createHashMap]];
	if !((_lane get "label") in ["locked", "duck"]) then { [_u, "probe"] call bcombat_fnc_corner_release; };
};
isNil { { [_x] call CU_hold; } forEach _lanes; };
CU_tick = {
	params ["_lane"];
	private _u = _lane get "u";
	private _label = _lane get "label";
	private _since = time - (_lane get "heldAt");
	private _r = _u getVariable ["bcombat_corner", createHashMap];
	if (_label == "locked") then {
		private _key = [_r getOrDefault ["state", "none"], _r getOrDefault ["why", ""], currentCommand _u, getForcedSpeed _u toFixed 2, parseNumber (alive leader _u)];
		if (_key isNotEqualTo (_lane get "key")) then { _lane set ["key", _key]; (_lane get "log") pushBack ([parseNumber (_since toFixed 1)] + _key); };
	};
	// Does a combat mode of his own reach him while nobody leads? The pulse against an ATTACK needs that.
	if (_label == "stride" && { _since > 0.5 } && { !("own" in _lane) } && { !alive leader _u }) then { _lane set ["own", [unitCombatMode _u]]; _u setUnitCombatMode "BLUE"; };
	if ("own" in _lane && { count (_lane get "own") == 1 } && { _since > 1 }) then { (_lane get "own") append [unitCombatMode _u, parseNumber (alive leader _u)]; _u setUnitCombatMode "YELLOW"; };
	if (_label in ["duck", "duckAlone"]) then {
		_u setVariable ["bcombat_evasive_cover", ["stay", _lane get "e", getPosASL _u, time + 5, "Down", [], time + 5]];
		if (diag_frameNo mod 15 == 0) then { [_u] call bcombat_fnc_corner_state; private _st = [_u, 0, 0, 1e9] call bcombat_fnc_stance_set; if (_st != "") then { _u setUnitPosWeak _st; _u setVariable ["bcombat_stance", _st]; }; };
		private _key = str [["free", "seated"] select ([_u] call bcombat_fnc_corner_seated), stance _u];
		(_lane get "frames") set [_key, ((_lane get "frames") getOrDefault [_key, 0]) + 1];
	};
	if (_label in ["stride", "strideFree", "strideStop"] && { _since > 2 }) then {
		private _step = _lane getOrDefault ["step", createHashMap];
		if (count _step == 0) exitWith {
			private _mark = [_lane get "origin", _lane get "mirror", -0.45, -1.3] call BCT_cornerAt;
			_lane set ["mark", _mark];
			_lane set ["far", _u distance2D _mark];
			if (_label == "strideFree") then { _u setVariable ["CU_free", true]; _u forceSpeed -1; };
			_lane set ["stepAt", time];
			_lane set ["step", [_u, _mark, 0, createHashMapFromArray [["commands", [currentCommand _u, "STOP"] + bcombat_engine_attack_commands], ["boxes", false], ["pose", "Middle"]]] call bcombat_fnc_step_start];
		};
		if ((_step get "result") != "" && { !("ended" in _lane) }) then {
			_lane set ["ended", [_step get "result", parseNumber ((time - (_lane get "stepAt")) toFixed 2), parseNumber ((_lane get "far") toFixed 2), parseNumber ((_u distance2D (_lane get "mark")) toFixed 2)]];
			_lane set ["endedAt", time];
			if (_label == "strideFree") then { _u forceSpeed bcombat_cover_pause_speed; _u setVariable ["CU_free", false]; };
		};
		if ("ended" in _lane && { !("last" in _lane) } && { time > (_lane get "endedAt") + 5 }) then { _lane set ["last", parseNumber ((_u distance2D (_lane get "mark")) toFixed 2)]; };
	};
	if (_label == "ordered") then {
		if !("shot" in _lane) then {
			_lane set ["shot", -1];
			_u setPosASL ([_lane get "origin", _lane get "mirror", 0.6, -1.3] call BCT_cornerAt);
			_u addEventHandler ["Fired", { ((_this select 0) getVariable "BCT_lane") set ["shot", time]; }];
		};
		if ((_lane get "shot") >= 0 && { !("from" in _lane) }) then { _lane set ["from", getPosASL _u]; _lane set ["orderAt", time]; _u doMove (_u getRelPos [25, 180]); };
		if ("from" in _lane && { !("last" in _lane) } && { time > (_lane get "orderAt") + 6 }) then { _lane set ["last", [parseNumber ((_u distance2D (_lane get "from")) toFixed 1), currentCommand _u, getForcedSpeed _u]]; };
	};
	if (_label == "sentFire" && { _since > 2 }) then {
		if !("from" in _lane) then {
			_lane set ["from", getPosASL _u];
			_u moveTo (_u getRelPos [25, 180]);
			[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_lane get "e", 2]] call bcombat_fnc_task_set;
		};
		if (_since > 8 && { !("last" in _lane) }) then { _lane set ["last", [parseNumber ((_u distance2D (_lane get "from")) toFixed 1), currentCommand _u, getForcedSpeed _u]]; };
	};
};
private _until = time + 45;
private _named = false;
while { time < _until } do {
	isNil { { [_x] call CU_tick; } forEach _lanes; };
	// Arma names the next leader in its own time. After 25 s it is done for it.
	if (!_named && { time > _until - 20 }) then {
		_named = true;
		{
			private _u = _x get "u";
			if (_x get "unled" && { !alive leader _u }) then { (group _u) selectLeader (((units _u) select { alive _x && { _x != _u } }) select 0); };
		} forEach _lanes;
	};
	sleep 0.03;
};
{
	private _head = [_x get "label", _x get "mirror"];
	private _r = _x get "r";
	diag_log text format ["[CUO] %1", _head + [([_x get "u"] call BCT_ownerEntries) apply { [(_x select 0) toFixed 1] + (_x select [1, 6]) }]];
	switch (_x get "label") do {
		case "locked": { diag_log text format ["[CUL] %1", _head + [_x get "log"]]; };
		case "stride"; case "strideFree"; case "strideStop": { diag_log text format ["[CUS] %1", _head + (_x getOrDefault ["ended", ["never ended"]]) + [_x getOrDefault ["last", -1], _x getOrDefault ["own", []]]]; };
		case "duck"; case "duckAlone": { diag_log text format ["[CUD] %1", _head + [_x get "frames"] + (["seats", "turns", "result"] apply { _r getOrDefault [_x, -1] })]; };
		case "sentFire"; case "ordered": { diag_log text format ["[CUM] %1", _head + (_x getOrDefault ["last", []])]; };
	};
} forEach _lanes;
bcombat_fnc_cover_lock_review = CU_review;
[_all] call BCT_cleanup;
{ _x params ["_name", "_value"]; missionNamespace setVariable [_name, _value]; } forEach _saved;
bcombat_player_positions_until = -1;
[true, "probe"] call BCT_assertTrue;
