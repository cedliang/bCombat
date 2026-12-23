// Late orders probe: after a group comes back from the headless client, does the soldier walk the order he is then
// given? The expiry fixture's hand-back lane (tests/expiry_fixture.sqf, case "transfer"), several lanes per round:
// - bCombat on: the fixture's own steps, including bCombat's cover hold, its review and the two hand-backs at the cap.
// - bCombat off on both machines: the same lane, the same doStop, combat modes, stance and timing, without
//   bCombat's calls.
// A round may keep the group on the headless client for a few extra seconds before asking for it back, to test
// whether the walk he starts there (his STOP does not survive the transfer) matters. A "local" round makes no transfer:
// the server gives him doFollow to his leader instead, as if the STOP had been lost, waits as long, then the order.
// A "stay" round makes no transfer and gives the order at the cap. A round may delete the enemy at the cap, to test
// whether the stand after the order is the soldier engaging him. A round may switch bCombat's reveal of a seen enemy off
// on the server. Each lane logs what the soldier's group knew of the enemy when it was sent, and on the headless
// client when he got there.
// Logs per lane "[zz late] lane ..." with the round-trip marks, the soldier's distances at the order, when he set off
// and came within 49 m, and the fixture's verdict, then the trace on both machines (handback_trace.sqf).
// Register for one launch (docs/research/probes/late_orders/README.md). Needs --hc.
private _hcReady = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 20, 0.25] call BCT_waitUntil;
if (!_hcReady) exitWith { ["HC1 not connected"] call BCT_skip; };
private _hc = owner HC1;
call compile preprocessFileLineNumbers "tests\handback_trace.sqf";
private _was = bcombat_enable;
// As in the expiry fixture: server only.
private _saved = [bcombat_degradation_distance, bcombat_allow_halt_cover, bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
// [bCombat on, extra seconds on the headless client, "hc", "local" or "stay", enemy kept after the cap, reveal on]. The
// first launch (hla1) ran [[true, 0, "hc"], [false, 0, "hc"], [true, 6, "hc"], [false, 6, "hc"], [true, 6, "local"],
// [false, 6, "local"]], the second (hlb1) [[true, 0, "hc"], [false, 0, "hc"], [true, 0, "hc", false], [false, 0, "hc", false],
// [true, 0, "stay"], [false, 0, "stay"]].
private _rounds = missionNamespace getVariable ["BCT_lateRounds", [[true, 0, "hc"], [false, 0, "hc"], [true, 0, "hc", true, false],
	[true, 0, "hc"], [false, 0, "hc"], [true, 0, "hc", true, false]]];
private _savedReveal = bcombat_allow_reveal;
private _laneCount = missionNamespace getVariable ["BCT_lateLanes", 6];

BCT_lateLane = {
	params ["_on", "_dwell", "_base", "_hc", "_tag", ["_how", "hc"], ["_enemy", true]];
	private _res = createHashMapFromArray [["tag", _tag], ["on", _on], ["dwell", _dwell], ["how", _how], ["enemy", _enemy]];
	private _g = createGroup [west, true];
	private _ldr = _g createUnit ["B_Soldier_F", _base vectorAdd [17, -2, 0], [], 0, "CAN_COLLIDE"];
	_ldr disableAI "PATH";
	_ldr disableAI "FIREWEAPON";
	private _p = _base vectorAdd [0, -2.84, 0];
	private _u = _g createUnit ["B_Soldier_F", _p, [], 0, "CAN_COLLIDE"];
	_u setPosATL _p;
	_u setUnitPos "MIDDLE";
	_u setDir 0;
	_g setBehaviour "COMBAT";
	_g setCombatMode "BLUE";
	private _wp = _g addWaypoint [_base vectorAdd [0, 300, 0], 0];
	_wp setWaypointType "MOVE";
	_g setCurrentWaypoint _wp;
	doStop _u;
	private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	_e setDir 180;
	_e setUnitPos "UP";
	_e disableAI "PATH";
	(group _e) setCombatMode "BLUE";
	private _all = [_ldr, _u, _e];
	{ _x allowDamage false; _x allowFleeing 0; } forEach _all;
	if (_on) then { { [_x, 8] call BCT_waitUnitInit } forEach _all; };
	// As the fixture: crouched in STOP with a fresh personal sighting of the enemy. bcombat_fnc_sight_fix only reads the
	// engine's knowledge, so it holds with bCombat off too (the first launch, hla1, asked only knowsAbout > 0 there).
	_res set ["ready", [{
		currentCommand _u == "STOP" && { stance _u == "CROUCH" } && { ([_u, _u targetKnowledge _e, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
	}, 12, 0.05] call BCT_waitUntil];
	private _cap = 0;
	isNil {
		_cap = time + 0.6;
		private _wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_all pushBack _wall;
		if (_on) then {
			private _at = getPosATL _u;
			private _duty = [_g, leader _u, leader _u, false, currentWaypoint _g, count waypoints _g, _g call bcombat_fnc_group_get_waypoint];
			[_u, _at, "incoming fire"] call bcombat_fnc_cover_begin;
			[_u, leader _u, _at, [], false, _duty] call bcombat_fnc_cover_claim_move;
			[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
			[_u, time, _cap + 15, 5, _e] call bcombat_fnc_cover_hold_begin;
			[_u] call bcombat_fnc_cover_end_move;
			[_u, 70, time + 2, time + 4, time + 20] call bcombat_fnc_suppression_accumulate;
		};
	};
	waitUntil { time >= _cap };
	isNil {
		_cap = time;
		_g setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		_u setUnitPos "AUTO";
		if (!_enemy) then { deleteVehicle _e; };
		if (_on) then {
			_u setVariable ["bcombat_suppression_time", time];
			private _h = [_u] call bcombat_fnc_cover_hold;
			if (_h isNotEqualTo []) then { _h set [4, _cap] };
			[_u] call bcombat_fnc_task_rejoin;
			_res set ["review", ([_u, "review", []] call bcombat_fnc_cover_field) param [1, ""]];
			[_u] call bcombat_fnc_task_rejoin;
		};
	};
	private _pt = _base vectorAdd [-35, -40, 0];
	private _marks = [];
	private _mark = { _marks pushBack [_this, parseNumber ((time - _cap) toFixed 2)] };
	private _hcVar = "BCT_lateHc_" + _tag;
	private _srvVar = "BCT_lateSrv_" + _tag;
	private _cleanVar = "BCT_lateClean_" + _tag;
	missionNamespace setVariable [_hcVar, nil];
	if (_how == "hc") then {
		[[_u, _cap, 32, _hcVar, _pt], {
			call compile preprocessFileLineNumbers "tests\handback_trace.sqf";
			_this spawn BCT_handbackWatchRemote;
		}] remoteExec ["call", _hc];
	};
	[_u, _cap, 34, _srvVar, _pt] call BCT_handbackWatch;
	_res set ["cmdSent", currentCommand _u];
	if (!isNull _e) then { _res set ["knows", [parseNumber ((_u knowsAbout _e) toFixed 2), (_u targetKnowledge _e) select [0, 3]]]; };
	private _knowsVar = "BCT_lateKnows_" + _tag;
	missionNamespace setVariable [_knowsVar, nil];
	if (_how == "hc" && { !isNull _e }) then {
		[[_u, _e, _knowsVar, _cap], {
			_this spawn {
				params ["_u", "_e", "_v", "_cap"];
				private _end = diag_tickTime + 3;
				waitUntil { local _u || { diag_tickTime > _end } };
				missionNamespace setVariable [_v, [parseNumber ((time - _cap) toFixed 2), local _u, parseNumber ((_u knowsAbout _e) toFixed 2), (_u targetKnowledge _e) select [0, 3]]];
				publicVariableServer _v;
			};
		}] remoteExec ["call", _hc];
	};
	"send" call _mark;
	if (_how == "local") then {
		// No transfer: the STOP ends here, as the transfer ends it, and he walks to formation as long as a slow round trip.
		_u doFollow leader _u;
		sleep (1 + _dwell);
		"back" call _mark;
	};
	if (_how == "stay") then { "back" call _mark; };
	if (_how == "hc") then {
		_g setGroupOwner _hc;
		[{ !local _u && { !_on || { ([_u, "review", []] call bcombat_fnc_cover_field) isEqualTo [] && { !([_u, "move"] call bcombat_fnc_owner_holds) } } } }, 10] call BCT_waitUntil;
		"away" call _mark;
		// The fixture asks the headless client whether it holds anything: one message there and back.
		missionNamespace setVariable [_cleanVar, nil];
		[[_u, _cleanVar], { params ["_u", "_v"]; missionNamespace setVariable [_v, local _u]; publicVariableServer _v; }] remoteExec ["call", _hc];
		[{ missionNamespace getVariable [_cleanVar, false] }, 8] call BCT_waitUntil;
		"clean" call _mark;
		if (_dwell > 0) then { sleep _dwell; "dwelt" call _mark; };
		_g setGroupOwner 2;
		"return" call _mark;
		[{ local _u && { !_on || { _u getVariable ["bcombat_init_done", false] } } }, 10] call BCT_waitUntil;
		"back" call _mark;
	};
	private _d0 = _u distance2D _pt;
	_res set ["atOrder", [parseNumber (_d0 toFixed 1), parseNumber ((_u distance2D _ldr) toFixed 1), parseNumber ((vectorMagnitude velocity _u) toFixed 1),
		currentCommand _u, local group _u, animationState _u]];
	private _tOrder = time;
	if (local _u) then { _u doMove _pt; };
	private _setOff = -1;
	private _within = -1;
	private _still = 0;
	private _stillMax = 0;
	while { time < _tOrder + 22 } do {
		private _d = _u distance2D _pt;
		if (_setOff < 0 && { _d < _d0 - 2 }) then { _setOff = time - _tOrder };
		if (_within < 0 && { _d < 49 }) then { _within = time - _tOrder };
		if (vectorMagnitude velocity _u < 0.2 && { currentCommand _u == "MOVE" }) then { _still = _still + 0.1; _stillMax = _stillMax max _still } else { _still = 0 };
		sleep 0.1;
	};
	// The fixture's check: from cap + 10.5 s for 10 s, MOVE to the point and within 49 m.
	_res set ["fixtureVerdict", _within >= 0 && { (_tOrder + _within) - _cap <= 20.5 }];
	_res set ["setOff", parseNumber (_setOff toFixed 1)];
	_res set ["within49", parseNumber (_within toFixed 1)];
	_res set ["stillMax", parseNumber (_stillMax toFixed 1)];
	_res set ["end", [parseNumber ((_u distance2D _pt) toFixed 1), currentCommand _u, expectedDestination _u]];
	_res set ["marks", _marks];
	_res set ["hcKnows", missionNamespace getVariable [_knowsVar, []]];
	missionNamespace setVariable [_knowsVar, nil];
	if (_how == "hc") then { [{ !isNil { missionNamespace getVariable _hcVar } }, 6] call BCT_waitUntil; };
	_res set ["server", missionNamespace getVariable [_srvVar, []]];
	_res set ["hc", missionNamespace getVariable [_hcVar, []]];
	_res set ["all", _all];
	missionNamespace setVariable [_hcVar, nil];
	missionNamespace setVariable [_srvVar, nil];
	missionNamespace setVariable [_cleanVar, nil];
	_res
};

{
	_x params ["_on", "_dwell", ["_how", "hc"], ["_enemy", true], ["_reveal", true]];
	bcombat_allow_reveal = _reveal;
	private _round = _forEachIndex;
	missionNamespace setVariable ["bcombat_enable", _on, true];
	sleep 1;
	private _results = [];
	private _handles = [];
	for "_i" from 0 to _laneCount - 1 do {
		private _base = [650 + _i * 1200, 800 + (_round mod 6) * 1300, 0];
		private _slot = createHashMap;
		_results pushBack _slot;
		_handles pushBack ([_on, _dwell, _base, _hc, format ["%1_%2", _round, _i], _slot, _how, _enemy] spawn {
			params ["_on", "_dwell", "_base", "_hc", "_tag", "_slot", "_how", "_enemy"];
			_slot merge ([_on, _dwell, _base, _hc, _tag, _how, _enemy] call BCT_lateLane);
		});
		sleep 2.5;
	};
	waitUntil { sleep 0.5; _handles findIf { !scriptDone _x } < 0 };
	{
		private _r = _x;
		diag_log text format ["[zz late] lane %1 bcombat=%2 dwell=%3%14 ready=%4 review=%5 sent=%6 marks=%7 atOrder=%8 setOff=%9 within49=%10 stillMax=%11 fixture=%12 end=%13",
			_r get "tag", _r get "on", _r get "dwell", _r get "ready", _r getOrDefault ["review", ""], _r get "cmdSent", _r get "marks", _r get "atOrder",
			_r get "setOff", _r get "within49", _r get "stillMax", _r get "fixtureVerdict", _r get "end",
			([" " + (_r get "how"), ""] select ((_r get "how") == "hc")) + ([" noenemy", ""] select (_r get "enemy")) + ([" noreveal", ""] select bcombat_allow_reveal)];
		diag_log text format ["[zz late] knows %1 sent=%2 hc=%3", _r get "tag", _r getOrDefault ["knows", []], _r getOrDefault ["hcKnows", []]];
		[format ["[zz late] server %1", _r get "tag"], [_r get "server"] call BCT_handbackText] call BCT_handbackLog;
		[format ["[zz late] hc %1", _r get "tag"], [_r get "hc"] call BCT_handbackText] call BCT_handbackLog;
		[_r get "all"] call BCT_cleanup;
	} forEach _results;
	sleep 2;
} forEach _rounds;
missionNamespace setVariable ["bcombat_enable", _was, true];
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_reveal = _savedReveal;
