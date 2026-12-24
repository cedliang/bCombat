// bCombat gives its own COMBAT order back once Arma's alarm has lapsed and the squad has been quiet, and only its own.
// Cases run side by side, 500 m apart (the one with an opponent 1 km from the rest), then the two that change something for everybody, alone.
//   R1 AWARE squad ordered into COMBAT by bCombat: back to AWARE, record gone
//   R2 SAFE squad raised to AWARE by a shot it heard, then to COMBAT: back to SAFE
//   R3 a soldier borrowing AWARE for a long stride is handed back with the rest, and the stride does not undo it
//   R4 soldiers join a SAFE squad between its raise to AWARE and the one to COMBAT: each gets back what he came with
//   R5 a member lies unconscious with a cover hold still claimed: the squad does not wait for him
//   R6 maintenance passes further apart than twice the clock: handed back all the same
//   K1 mission COMBAT before any bCombat order: stays COMBAT, no record
//   K2 newer order (STEALTH) after ours: stays STEALTH, record dropped
//   K3 a waypoint that sets COMBAT becomes current after ours: stays COMBAT, record dropped
//   K4 Arma's alarm up (opponent in view): no hand-back while it lasts, hand-back after it lapses
//   K5 a soldier on a cover move and its hold: no hand-back until bCombat lets him go
//   K6 bCombat's danger trigger keeps firing: no hand-back until it has been quiet
//   K7 setting off: the order stays, and goes back once the setting is on again
//   K8 no waypoint: a squad with nowhere to go keeps bCombat's COMBAT
//   K9 raised to AWARE by a shot it heard, long quiet, then the mission orders AWARE: back to AWARE, not to SAFE
//   K10 mission COMBAT with the leader borrowing AWARE for a stride: no record, stays COMBAT
// Fire from an enemy nobody can see or hear, on SAFE patrols beside (7500, 3875):
//   F1 near misses from 390 m: bCombat's order stays while they pass, for longer than the quiet, and goes back after them.
//      The first one gives it, so this also covers the record bcombat_fnc_react_safe_ambush makes
//   F2 hits from 440 m: the same
//   F3 near misses from a suppressed rifle 160 m away, too light for bcombat_fnc_danger: the same
//   F4 a hit that kills counts like any other
// Every squad but K8's has a MOVE waypoint and PATH off, so it stays in its place.
private _saved = [bcombat_combat_order_quiet, bcombat_combat_order_settle, bcombat_allow_combat_handback];
bcombat_combat_order_quiet = 3;
bcombat_combat_order_settle = 3;
bcombat_allow_combat_handback = true;

private _squad = {
	params ["_pos", "_beh", ["_route", true]];
	private _g = createGroup [west, true];
	{
		private _u = _g createUnit ["B_Soldier_F", _pos vectorAdd _x, [], 0, "NONE"];
		_u setPosATL (_pos vectorAdd _x);
		_u setDir 0;
		_u allowDamage false;
	} forEach [[0, 0, 0], [4, -4, 0], [-4, -4, 0]];
	{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach units _g;
	_g setBehaviour _beh;
	// A route to follow, which only a squad on the move gets its behaviour back for. They stay where they are.
	if (_route) then {
		private _wp = _g addWaypoint [_pos vectorAdd [0, 900, 0], 0];
		_wp setWaypointType "MOVE";
		{ _x disableAI "PATH" } forEach units _g;
	};
	_g
};
private _orders = { (units _this) apply { combatBehaviour _x } };
private _all = { params ["_g", "_beh"]; ((units _g) findIf { combatBehaviour _x != _beh }) < 0 };
private _record = { !isNil { _this getVariable "bcombat_combat_order" } };
// bCombat's own order, as incoming fire gives it.
private _order = { [leader _this, objNull] call bcombat_fnc_danger };
// A shot heard from 600 m, too far for bcombat_fnc_danger or a scout: it raises SAFE to AWARE.
private _hears = { [leader _this, BCT_coShooter, objNull, getPosATL BCT_coShooter, 600] call bcombat_fnc_hearing_leader };
private _back = { params ["_g", "_beh", ["_wait", 20]]; [{ [_g, _beh] call _all }, _wait, 0.2] call BCT_waitUntil };

// An enemy nobody perceives, with a suppressed rifle.
private _hidden = [east, [7825, 3650, 0]] call BCT_spawnUnit;
_hidden allowDamage false;
_hidden disableAI "ALL";
_hidden hideObjectGlobal true;
_hidden addPrimaryWeaponItem "muzzle_snds_H";
[[_hidden] call BCT_waitUnitInit, "hidden shooter initialized"] call BCT_assertTrue;
BCT_coShooter = _hidden;
// A round of his that passes the given metres from a soldier, as the Suppressed handler reports it. No round flies, so
// Arma raises no alarm of its own, which would keep the order too. test_combat_order_fire uses real rounds.
BCT_coPass = { params ["_u", "_metres"]; [_u, BCT_coShooter, getPosATL BCT_coShooter, _metres] call bcombat_fnc_bullet_incoming };
// A SAFE patrol takes one stimulus every 1.5 s for 18 s, six times the quiet.
BCT_coUnderFire = {
	params ["_g", "_label", "_stimulus"];
	// In detail range, as with a player near.
	{ _x setVariable ["bcombat_degradation_cache", [true, 1e9, bcombat_degradation_distance]]; _x setDir (_x getDir BCT_coShooter) } forEach units _g;
	_g setCombatMode "BLUE";
	private _l = leader _g;
	[_l, 2] call BCT_coPass;
	private _all = { ((units _g) findIf { combatBehaviour _x != _this }) < 0 };
	private _r = [];
	_r pushBack [[{ "COMBAT" call _all }, 3, 0.05] call BCT_waitUntil, format ["%1 the first near miss raised the patrol", _label]];
	private _left = -1;
	private _from = time;
	private _last = time;
	private _next = time + 1.5;
	while { time - _from < 18 } do {
		if (time >= _next) then { _l call _stimulus; _last = time; _next = time + 1.5 };
		if (_left < 0 && { !("COMBAT" call _all) }) then { _left = time - _from };
		sleep 0.1;
	};
	_r pushBack [_left < 0, format ["%1 order kept under fire (gone after %2 s)", _label, _left toFixed 1]];
	_r pushBack [[{ "SAFE" call _all }, 20, 0.1] call BCT_waitUntil, format ["%1 back to SAFE once the fire stopped (%2)", _label, (units _g) apply { combatBehaviour _x }]];
	_r pushBack [time - _last >= bcombat_combat_order_quiet - 0.5, format ["%1 waited %2 s after the last round", _label, (time - _last) toFixed 1]];
	_r
};

BCT_coResults = [];
BCT_coRunning = 0;
private _case = {
	params ["_label", "_pos", "_beh", "_code", ["_route", true]];
	BCT_coRunning = BCT_coRunning + 1;
	private _g = [_pos, _beh, _route] call _squad;
	// Each case returns a list of [condition, message] for the main thread to assert.
	[_label, _g, _code, _orders, _all, _record, _order, _back, _hears] spawn {
		params ["_label", "_g", "_code", "_orders", "_all", "_record", "_order", "_back", "_hears"];
		private _notes = [_g] call _code;
		BCT_coResults pushBack [_label, _notes];
		[units _g] call BCT_cleanup;
		BCT_coRunning = BCT_coRunning - 1;
	};
};

["R1", [4000, 7000, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	private _r = [];
	_r pushBack [[_g, "COMBAT"] call _all, format ["R1 bCombat's order reached everyone (%1)", _g call _orders]];
	_r pushBack [_g call _record, "R1 record kept"];
	_r pushBack [[_g, "AWARE"] call _back, format ["R1 back to AWARE (%1)", _g call _orders]];
	_r pushBack [!(_g call _record), "R1 record gone"];
	_r
}] call _case;

["R2", [4500, 7000, 0], "SAFE", {
	params ["_g"];
	private _r = [];
	_g call _hears;
	_r pushBack [[{ [_g, "AWARE"] call _all }, 2, 0.05] call BCT_waitUntil, format ["R2 the shot raised it to AWARE (%1)", _g call _orders]];
	sleep 1;
	_g call _order;
	_r pushBack [[_g, "COMBAT"] call _all, "R2 raised to COMBAT"];
	_r pushBack [[_g, "SAFE"] call _back, format ["R2 back to SAFE (%1)", _g call _orders]];
	_r
}] call _case;

["R3", [5000, 7000, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	private _u = (units _g) select 1;
	// A stride in progress: AWARE borrowed from our COMBAT, as bcombat_fnc_stride_try leaves it.
	_u setVariable ["bcombat_stride", [time + 60, -1, false]];
	_u setCombatBehaviour "AWARE";
	private _r = [];
	_r pushBack [[{ !(_g call _record) }, 20, 0.2] call BCT_waitUntil, "R3 handed back with a stride running"];
	_u setVariable ["bcombat_stride", nil];
	_r pushBack [!([_u] call bcombat_fnc_stride_restore), "R3 stride restore leaves the hand-back alone"];
	_r pushBack [[_g, "AWARE"] call _all, format ["R3 everyone AWARE (%1)", _g call _orders]];
	_r
}] call _case;

["R4", [4250, 7000, 0], "SAFE", {
	params ["_g"];
	private _old = createGroup [west, true];
	private _walker = _old createUnit ["B_Soldier_F", (getPosATL leader _g) vectorAdd [10, 0, 0], [], 0, "NONE"];
	_old setBehaviour "STEALTH";
	sleep 0.5;
	_g call _hears;
	[_walker] joinSilent _g;
	private _fresh = _g createUnit ["B_Soldier_F", (getPosATL leader _g) vectorAdd [-10, 0, 0], [], 0, "NONE"];
	{ _x disableAI "PATH"; _x allowDamage false } forEach [_walker, _fresh];
	sleep 1;
	private _r = [];
	private _before = _g call _orders;
	_r pushBack [_before isEqualTo ["AWARE", "AWARE", "AWARE", "STEALTH", "AWARE"], format ["R4 joiners come with an order of their own (%1)", _before]];
	_g call _order;
	_r pushBack [[_g, "COMBAT"] call _all, format ["R4 our order reached everyone (%1)", _g call _orders]];
	_r pushBack [[{ !(_g call _record) }, 20, 0.2] call BCT_waitUntil, "R4 handed back"];
	_r pushBack [(_g call _orders) isEqualTo ["SAFE", "SAFE", "SAFE", "STEALTH", "AWARE"], format ["R4 everyone has what he came with (%1)", _g call _orders]];
	deleteGroup _old;
	_r
}] call _case;

["R5", [4250, 6500, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	private _u = (units _g) select 2;
	_u enableAI "PATH";
	private _r = [];
	[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[(getPosATL _u) vectorAdd [-6, 6, 0], objNull, 2]]] call bcombat_fnc_task_set;
	private _holds = { [_u, "move"] call bcombat_fnc_owner_holds };
	_r pushBack [[{ call _holds && { !([_u] call bcombat_fnc_has_task) } }, 15, 0.05] call BCT_waitUntil, "R5 he holds his cover"];
	_u setUnconscious true;
	_r pushBack [[_g, "AWARE"] call _back, format ["R5 back to AWARE around him (%1)", _g call _orders]];
	_r pushBack [call _holds && { lifeState _u == "INCAPACITATED" }, "R5 his hold was still claimed"];
	_u setUnconscious false;
	_r pushBack [[{ !(call _holds) }, 20, 0.2] call BCT_waitUntil, "R5 his hold ends once he is up"];
	_r
}] call _case;

["K9", [4750, 7000, 0], "SAFE", {
	params ["_g"];
	_g call _hears;
	sleep (bcombat_combat_order_quiet + 1);
	_g setBehaviour "AWARE";
	sleep 0.5;
	_g call _order;
	private _r = [];
	_r pushBack [[_g, "COMBAT"] call _all, format ["K9 raised to COMBAT (%1)", _g call _orders]];
	_r pushBack [[{ !(_g call _record) }, 20, 0.2] call BCT_waitUntil, "K9 handed back"];
	_r pushBack [[_g, "AWARE"] call _all, format ["K9 the mission's AWARE came back (%1)", _g call _orders]];
	_r
}] call _case;

["K10", [4750, 6500, 0], "AWARE", {
	params ["_g"];
	_g setBehaviour "COMBAT";
	sleep 0.5;
	private _l = leader _g;
	_l setVariable ["bcombat_stride", [time + 60, -1, false]];
	_l setCombatBehaviour "AWARE";
	_g call _order;
	private _r = [[!(_g call _record), "K10 no record"]];
	_l setVariable ["bcombat_stride", nil];
	[_l] call bcombat_fnc_stride_restore;
	sleep 12;
	_r pushBack [[_g, "COMBAT"] call _all, format ["K10 mission COMBAT kept (%1)", _g call _orders]];
	_r
}] call _case;

["K1", [5500, 7000, 0], "AWARE", {
	params ["_g"];
	_g setBehaviour "COMBAT";
	_g call _order;
	sleep 12;
	[[[_g, "COMBAT"] call _all, format ["K1 mission COMBAT kept (%1)", _g call _orders]], [!(_g call _record), "K1 no record"]]
}] call _case;

["K2", [4000, 6500, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	sleep 1;
	_g setBehaviour "STEALTH";
	sleep 12;
	[[[_g, "STEALTH"] call _all, format ["K2 newer order kept (%1)", _g call _orders]], [!(_g call _record), "K2 record dropped"]]
}] call _case;

["K3", [4500, 6500, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	sleep 1;
	private _wp = _g addWaypoint [getPosATL leader _g, 0];
	_wp setWaypointType "HOLD";
	_wp setWaypointBehaviour "COMBAT";
	_g setCurrentWaypoint _wp;
	sleep 12;
	[[[_g, "COMBAT"] call _all, format ["K3 waypoint COMBAT kept (%1)", _g call _orders]], [!(_g call _record), "K3 record dropped"]]
}] call _case;

["K4", [6500, 7000, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	private _l = leader _g;
	private _eg = createGroup [east, true];
	private _s = _eg createUnit ["O_Soldier_F", (getPosATL _l) vectorAdd [0, 60, 0], [], 0, "CAN_COLLIDE"];
	_s allowDamage false;
	_s setDir 180;
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
	_eg setCombatMode "BLUE";
	_l reveal [_s, 4];
	private _r = [];
	private _up = [{ combatBehaviour _g == "COMBAT" }, 10, 0.1] call BCT_waitUntil;
	_r pushBack [_up, "K4 Arma raised its alarm"];
	// While the alarm is up, nothing goes back.
	private _kept = true;
	private _until = time + 12;
	while { time < _until } do {
		if !([_g, "COMBAT"] call _all) exitWith { _kept = false };
		sleep 0.2;
	};
	_r pushBack [_kept, format ["K4 order kept under the alarm (%1)", _g call _orders]];
	deleteVehicle _s;
	deleteGroup _eg;
	// Arma's alarm lapses about half a minute after he is gone.
	private _lapsed = [{ combatBehaviour _g != "COMBAT" }, 45, 0.2] call BCT_waitUntil;
	private _lapseAt = time;
	_r pushBack [_lapsed, "K4 Arma's alarm lapsed"];
	_r pushBack [[_g, "AWARE"] call _back, format ["K4 back to AWARE after the alarm (%1)", _g call _orders]];
	_r pushBack [time - _lapseAt >= bcombat_combat_order_settle - 0.5, format ["K4 waited %1 s after the lapse", (time - _lapseAt) toFixed 1]];
	_r
}] call _case;

["K5", [5000, 6500, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	private _u = (units _g) select 2;
	_u enableAI "PATH";
	private _busy = { [_u] call bcombat_fnc_has_task || { [_u, "move"] call bcombat_fnc_owner_holds } };
	private _r = [];
	private _started = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[(getPosATL _u) vectorAdd [-6, 6, 0], objNull, 2]]] call bcombat_fnc_task_set;
	_r pushBack [_started, "K5 cover move started"];
	// However long the move and the hold last, the order stays until bCombat lets him go.
	private _kept = true;
	private _from = time;
	waitUntil {
		sleep 0.1;
		if !([_g, "COMBAT"] call _all) then { _kept = false };
		!(call _busy) || { time - _from > 40 }
	};
	_r pushBack [_kept, format ["K5 order kept for the %1 s he was busy (%2)", (time - _from) toFixed 1, _g call _orders]];
	_r pushBack [!(call _busy), "K5 move and hold over"];
	_r pushBack [[_g, "AWARE"] call _back, format ["K5 back to AWARE after the hold (%1)", _g call _orders]];
	_r
}] call _case;

["K6", [5500, 6500, 0], "AWARE", {
	params ["_g"];
	private _r = [];
	private _kept = true;
	for "_k" from 1 to 8 do {
		_g call _order;
		sleep 1;
		if !([_g, "COMBAT"] call _all) then { _kept = false };
	};
	private _last = time - 1;
	_r pushBack [_kept, "K6 order kept while bCombat's trigger fires"];
	_r pushBack [[_g, "AWARE"] call _back, format ["K6 back to AWARE once quiet (%1)", _g call _orders]];
	_r pushBack [time - _last >= bcombat_combat_order_quiet - 0.5, format ["K6 waited %1 s after the last trigger", (time - _last) toFixed 1]];
	_r
}] call _case;

["K8", [3500, 7000, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	sleep 12;
	[[[_g, "COMBAT"] call _all, format ["K8 a squad with no route keeps COMBAT (%1)", _g call _orders]], [_g call _record, "K8 record kept"]]
}, false] call _case;

["F1", [7500, 3875, 0], "SAFE", {
	params ["_g"];
	[_g, "F1", { [_this, 2] call BCT_coPass }] call BCT_coUnderFire
}] call _case;

["F2", [7500, 3950, 0], "SAFE", {
	params ["_g"];
	[_g, "F2", { [_this, BCT_coShooter, 0.2, BCT_coShooter] call bcombat_fnc_eh_hit }] call BCT_coUnderFire
}] call _case;

["F3", [7760, 3800, 0], "SAFE", {
	params ["_g"];
	[_g, "F3", { [_this, 4] call BCT_coPass }] call BCT_coUnderFire
}] call _case;

["F4", [7600, 3950, 0], "AWARE", {
	params ["_g"];
	_g call _order;
	private _u = (units _g) select 1;
	sleep 1;
	_u allowDamage true;
	_u setDamage 1;
	private _r = [];
	isNil {
		_g setVariable ["bcombat_combat_order_stir", time - 2];
		[_u, BCT_coShooter, 1, BCT_coShooter] call bcombat_fnc_eh_hit;
	};
	_r pushBack [!alive _u && { time - (_g getVariable "bcombat_combat_order_stir") < 0.5 }, "F4 the killing round stirred the squad"];
	_r pushBack [[{ !(_g call _record) }, 20, 0.2] call BCT_waitUntil, "F4 handed back later"];
	[[_u]] call BCT_cleanup;
	_r
}] call _case;

[[{ BCT_coRunning == 0 }, 75, 0.5] call BCT_waitUntil, "side-by-side cases finished"] call BCT_assertTrue;
{
	_x params ["_label", "_notes"];
	{ _x call BCT_assertTrue } forEach _notes;
} forEach BCT_coResults;

// K7 alone, because it switches the setting for everybody.
bcombat_allow_combat_handback = false;
private _g = [[4000, 7000, 0], "AWARE"] call _squad;
_g call _order;
sleep 9;
[[_g, "COMBAT"] call _all, format ["K7 order kept with the setting off (%1)", _g call _orders]] call BCT_assertTrue;
bcombat_allow_combat_handback = true;
[[_g, "AWARE"] call _back, format ["K7 back to AWARE once on again (%1)", _g call _orders]] call BCT_assertTrue;
[units _g] call BCT_cleanup;

// R6: what a pass takes grows with the mission. Every pass waits 2.5 s here, five times the clock.
private _savedClock = bcombat_features_clock;
BCT_coTick = bcombat_fnc_maintenance_tick;
bcombat_features_clock = 0.5;
bcombat_fnc_maintenance_tick = { sleep 2.5; call BCT_coTick };
_g = [[4000, 7000, 0], "AWARE"] call _squad;
_g call _order;
[[_g, "AWARE"] call _back, format ["R6 back to AWARE with the passes 3 s apart (%1)", _g call _orders]] call BCT_assertTrue;
bcombat_fnc_maintenance_tick = BCT_coTick;
bcombat_features_clock = _savedClock;
BCT_coTick = nil;
[units _g] call BCT_cleanup;

bcombat_combat_order_quiet = _saved select 0;
bcombat_combat_order_settle = _saved select 1;
bcombat_allow_combat_handback = _saved select 2;
[[_hidden]] call BCT_cleanup;
BCT_coShooter = nil;
BCT_coPass = nil;
BCT_coUnderFire = nil;
BCT_coResults = nil;
BCT_coRunning = nil;
