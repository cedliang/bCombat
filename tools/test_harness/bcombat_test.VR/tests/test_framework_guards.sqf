// What a mission framework does to a soldier in the middle of a bCombat action must stand. Scripted stand-ins replay
// the calls that public frameworks make. No framework is loaded.
//
// F1  a surrender during the dash of a cover move: hands go up, and the features it locked stay locked
// F2  the same between two of the dash's checks, on a dash of its own
// F3  the same while the dash brakes
// F4  a revive or radio animation (ANIM and four more features locked, not captive) during a dash: it plays on, and
//     the framework's own release leaves nothing locked
// F5  only ANIM locked during a dash: MOVE waits with it, then comes back without anybody's help
// F6  captive during a dash, with nothing locked and no pose: he is left alone at first, then bCombat ends its own
//     stride, which would carry him on, and nothing stays off
// F7  a soldier whose animation is locked is not thrown prone under fire. A free one is
// F8  ANIM locked on an ordinary run to cover: no movement command until it is unlocked
// F9  features owed across a later action and a second one, a feature the mission had locked before, and a guard it
//     had posed before with his features left on
// F10 the pose comes a little after the claim, or once the dash has been wound up: it stands, and no handler is left.
//     Between 0.3 and 0.5 s it can be lost, which bcombat_fnc_hop_let_go explains
// F11 claimed without a pose, and attached or taken by a remote-control module while bCombat waits to end his stride: it is
//     ended all the same, and he does not run on once he is let go
private _saved = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_allow_smoke_grenades", "bcombat_stance_prone_min_distance",
	"bcombat_allow_prone_rolls", "bcombat_allow_driven_movement", "bcombat_allow_cover", "bcombat_allow_lean"] apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_stance_prone_min_distance = 0;
bcombat_allow_prone_rolls = false;
bcombat_allow_driven_movement = true;
bcombat_allow_cover = true;

BCT_fg_features = ["MOVE", "TARGET", "AUTOTARGET", "ANIM"];
BCT_fg_state = { params ["_u"]; BCT_fg_features apply { _u checkAIFeature _x } };
// The calls of a framework's surrender, in its order. The transition is played once.
BCT_fg_surrender = {
	params ["_u"];
	_u setCaptive true;
	_u stop true;
	{ _u disableAI _x } forEach ["MOVE", "AUTOTARGET", "TARGET", "ANIM"];
	_u setUnitPos "UP";
	_u playMoveNow "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon";
	[_u] joinSilent (createGroup [side group _u, true]);
};
BCT_fg_medic = {
	params ["_u"];
	_u playMoveNow "AinvPknlMstpSnonWnonDnon_medic1";
	{ _u disableAI _x } forEach ["ANIM", "AUTOTARGET", "FSM", "MOVE", "TARGET"];
};
// Runs a soldier into a dash and returns its record once he is well into his stride, or an empty one.
BCT_fg_dash = {
	params ["_u", "_dest", "_inTask"];
	private _hop = createHashMap;
	if (_inTask) then {
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2], objNull, "incoming fire"]] call bcombat_fnc_task_set;
	} else {
		_hop = [_u, [_u, _dest] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start;
	};
	private _running = [{ [_u] call bcombat_fnc_hop_active && { ((_u getVariable "bcombat_hop") get "runAt") >= 0 } && { vectorMagnitude velocity _u > 2 } }, 8, 0.01] call BCT_waitUntil;
	if (_running) then { _hop = _u getVariable ["bcombat_hop", _hop]; };
	[_running, format ["dash under way (%1)", _hop getOrDefault ["result", "none"]]] call BCT_assertTrue;
	_hop
};
BCT_fg_handsUp = { params ["_u"]; (toLowerANSI animationState _u) find "mstpssur" >= 0 };

private _cleanup = [];
private _soldier = {
	params ["_p", ["_side", west]];
	private _u = [_side, _p] call BCT_spawnUnit;
	_u allowDamage false;
	_u allowFleeing 0;
	_u setDir 90;
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "BLUE";
	_cleanup pushBack _u;
	_u
};
private _threads = [];
private _run = {
	params ["_label", "_index", "_code"];
	private _p = [9510 + 45 * _index, 300, 0];
	private _u = [_p] call _soldier;
	_threads pushBack ([_label, _u, _p vectorAdd [10, 0, 0], _code] spawn {
		params ["_label", "_u", "_dest", "_code"];
		[[_u, 8] call BCT_waitUnitInit, format ["%1 unit init", _label]] call BCT_assertTrue;
		sleep 3;
		[_label, _u, _dest] call _code;
	});
};

private _surrendered = {
	params ["_label", "_u", "_dest", "_inTask", "_before"];
	private _hop = [_u, _dest, _inTask] call BCT_fg_dash;
	if ((_hop getOrDefault ["result", "none"]) != "") exitWith {};
	[_u, _hop] call _before;
	private _brakedBefore = _hop get "braked";
	isNil { [_u] call BCT_fg_surrender; };
	private _up = [{ [_u] call BCT_fg_handsUp }, 7, 0.05] call BCT_waitUntil;
	sleep 1.5;
	diag_log format ["[BCOMBAT_TEST] INFO test_framework_guards: %1 ended '%2' braked=%3 anim=%4 features=%5", _label, _hop get "result", _hop get "braked", animationState _u, [_u] call BCT_fg_state];
	[_up && { [_u] call BCT_fg_handsUp }, format ["%1 the surrender pose must play and stay (%2)", _label, animationState _u]] call BCT_assertTrue;
	[_hop get "braked", _brakedBefore, format ["%1 no stop animation after the surrender", _label]] call BCT_assertEqual;
	[[_u] call BCT_fg_state, [false, false, false, false], format ["%1 features the surrender locked (MOVE, TARGET, AUTOTARGET, ANIM)", _label]] call BCT_assertEqual;
	// The cover task that runs a dash can see the claim first.
	[(_hop get "result") in ["not eligible", "cannot reposition"], format ["%1 how the dash ended (%2)", _label, _hop get "result"]] call BCT_assertTrue;
	[!([_u] call bcombat_fnc_has_task) && { getForcedSpeed _u == -1 }, format ["%1 task and speed cap released", _label]] call BCT_assertTrue;
};
BCT_fg_surrendered = _surrendered;

["F1", 0, { params ["_label", "_u", "_dest"]; [_label, _u, _dest, true, {}] call BCT_fg_surrendered; }] call _run;
["F2", 1, { params ["_label", "_u", "_dest"]; [_label, _u, _dest, false, { (_this select 1) set ["nextCheck", time + 1]; }] call BCT_fg_surrendered; }] call _run;
["F3", 2, {
	params ["_label", "_u", "_dest"];
	[_label, _u, _dest, false, { params ["_u", "_hop"]; isNil { [_u, _hop, "timeout"] call bcombat_fnc_hop_end; }; [(_hop get "braking") == "timeout", "F3 braking"] call BCT_assertTrue; }] call BCT_fg_surrendered;
}] call _run;
["F4", 3, {
	params ["_label", "_u", "_dest"];
	private _hop = [_u, _dest, true] call BCT_fg_dash;
	if ((_hop getOrDefault ["result", "none"]) != "") exitWith {};
	isNil { [_u] call BCT_fg_medic; };
	private _on = [{ "medic1" in toLowerANSI animationState _u }, 6, 0.05] call BCT_waitUntil;
	[_on, format ["F4 the medic animation plays (%1)", animationState _u]] call BCT_assertTrue;
	private _broken = [{ !("medic1" in toLowerANSI animationState _u) }, 2.5, 0.05] call BCT_waitUntil;
	diag_log format ["[BCOMBAT_TEST] INFO test_framework_guards: F4 ended '%1' braked=%2 anim=%3 features=%4", _hop get "result", _hop get "braked", animationState _u, [_u] call BCT_fg_state];
	[_broken, format ["F4 nothing replaces the medic animation (%1)", animationState _u]] call BCT_assertFalse;
	[_hop get "braked", "F4 no stop animation over it"] call BCT_assertFalse;
	[[_u] call BCT_fg_state, [false, false, false, false], "F4 features the revive locked"] call BCT_assertEqual;
	isNil { { _u enableAI _x } forEach ["ANIM", "AUTOTARGET", "FSM", "MOVE", "TARGET"]; };
	sleep (bcombat_features_clock + 1);
	[[_u] call BCT_fg_state, [true, true, true, true], "F4 nothing stays locked after the revive"] call BCT_assertEqual;
}] call _run;
["F5", 4, {
	params ["_label", "_u", "_dest"];
	private _hop = [_u, _dest, false] call BCT_fg_dash;
	if ((_hop getOrDefault ["result", "none"]) != "") exitWith {};
	_u disableAI "ANIM";
	[[{ (_hop get "result") != "" }, 1, 0.01] call BCT_waitUntil, "F5 the dash ends"] call BCT_assertTrue;
	private _at = getPosASL _u;
	sleep (bcombat_features_clock + 1);
	[[_u] call BCT_fg_state, [false, false, false, false], "F5 MOVE, TARGET and AUTOTARGET wait while ANIM is locked"] call BCT_assertEqual;
	[_u distance2D _at < 5 && { vectorMagnitude velocity _u < 0.2 }, format ["F5 he does not run on under the lock (%1 m)", _u distance2D _at]] call BCT_assertTrue;
	_u enableAI "ANIM";
	private _back = [{ [_u] call BCT_fg_state isEqualTo [true, true, true, true] }, bcombat_features_clock + 2, 0.05] call BCT_waitUntil;
	[_back, format ["F5 all come back once ANIM is unlocked (%1)", [_u] call BCT_fg_state]] call BCT_assertTrue;
	private _from = getPosASL _u;
	_u doMove (_u getPos [25, 90]);
	[[{ _u distance2D _from > 5 }, 10, 0.1] call BCT_waitUntil, "F5 he walks again"] call BCT_assertTrue;
}] call _run;
["F6", 5, {
	params ["_label", "_u", "_dest"];
	private _hop = [_u, _dest, false] call BCT_fg_dash;
	if ((_hop getOrDefault ["result", "none"]) != "") exitWith {};
	private _from = getPosASL _u;
	_u setCaptive true;
	[[{ (_hop get "result") != "" }, 1, 0.01] call BCT_waitUntil, "F6 the dash ends"] call BCT_assertTrue;
	[_hop get "braked", "F6 left alone at first"] call BCT_assertFalse;
	[[_u] call BCT_fg_state, [true, true, true, true], "F6 nothing stays off"] call BCT_assertEqual;
	private _still = [{ vectorMagnitude velocity _u < 0.2 }, 3, 0.05] call BCT_waitUntil;
	diag_log format ["[BCOMBAT_TEST] INFO test_framework_guards: F6 ran on %1 m, anim=%2", (_u distance2D _from) toFixed 1, animationState _u];
	[_still && { _u distance2D _from < 5 }, "F6 he comes to rest within 5 m"] call BCT_assertTrue;
}] call _run;
["F9", 6, {
	params ["_label", "_u"];
	private _names = ["MOVE", "TARGET", "AUTOTARGET"];
	isNil {
		[_u, "bcombat_hop_ai_state", _names, true, 20] call bcombat_fnc_save_ai_state;
		_u forceSpeed 20;
		_u disableAI "ANIM";
		[_u, "bcombat_hop_ai_state"] call bcombat_fnc_restore_ai_state;
	};
	[[_u] call BCT_fg_state, [false, false, false, false], "F9 owed under the lock"] call BCT_assertEqual;
	[getForcedSpeed _u, -1, "F9 the speed cap is not owed"] call BCT_assertEqual;
	isNil {
		[_u, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET"]] call bcombat_fnc_save_ai_state;
		_u enableAI "ANIM";
	};
	sleep (bcombat_features_clock + 1);
	[_u checkAIFeature "AUTOTARGET", "F9 an action that began under the lock keeps its features off"] call BCT_assertFalse;
	isNil { [_u, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state; };
	[[_u] call BCT_fg_state, [true, true, true, true], "F9 its end settles what was owed"] call BCT_assertEqual;
	isNil {
		[_u, "bcombat_hop_ai_state", _names] call bcombat_fnc_save_ai_state;
		_u disableAI "ANIM";
		[_u, "bcombat_hop_ai_state"] call bcombat_fnc_restore_ai_state;
		_u enableAI "ANIM";
		[_u, "bcombat_task_ai_state", ["AUTOTARGET"]] call bcombat_fnc_save_ai_state;
	};
	[[_u] call BCT_fg_state, [true, true, false, true], "F9 the next action settles first, then takes its own"] call BCT_assertEqual;
	isNil { [_u, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state; };
	[[_u] call BCT_fg_state, [true, true, true, true], "F9 and gives its own back"] call BCT_assertEqual;
	isNil {
		_u disableAI "TARGET";
		[_u, "bcombat_hop_ai_state", _names] call bcombat_fnc_save_ai_state;
		_u disableAI "ANIM";
		[_u, "bcombat_hop_ai_state"] call bcombat_fnc_restore_ai_state;
		_u enableAI "ANIM";
	};
	sleep (bcombat_features_clock + 1);
	[[_u] call BCT_fg_state, [true, false, true, true], "F9 a feature locked before the action stays locked"] call BCT_assertEqual;
	isNil {
		{ _u enableAI _x } forEach _names;
		_u disableAI "ANIM";
		[_u, "bcombat_task_ai_state", ["AUTOTARGET"], true, 0] call bcombat_fnc_save_ai_state;
		_u forceSpeed 0;
		[_u, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
	};
	[[_u] call BCT_fg_state, [true, true, true, false], "F9 a guard posed before the action gets his features back"] call BCT_assertEqual;
	[getForcedSpeed _u, -1, "F9 and his speed"] call BCT_assertEqual;
	private _speeds = [];
	isNil {
		_u forceSpeed -3;
		_speeds pushBack (getForcedSpeed _u);
		[_u, "bcombat_task_ai_state", [], true, 0] call bcombat_fnc_save_ai_state;
		_u forceSpeed 0;
		[_u, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
		_speeds pushBack (getForcedSpeed _u);
		[_u, "bcombat_task_ai_state", []] call bcombat_fnc_save_ai_state;
		_u forceSpeed 5;
		[_u, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
		_speeds pushBack (getForcedSpeed _u);
		_u forceSpeed -1;
	};
	diag_log format ["[BCOMBAT_TEST] INFO test_framework_guards: F9 forced speed -3 reads %1, after an action %2", _speeds select 0, _speeds select 1];
	[_speeds select 1, _speeds select 0, "F9 any speed a mission forced comes back"] call BCT_assertEqual;
	[_speeds select 2, 5, "F9 a speed that was not saved is left alone"] call BCT_assertEqual;
}] call _run;
{
	[format ["F10 pose %1 s late", _x], 7 + _forEachIndex, {
		params ["_label", "_u", "_dest"];
		private _hop = [_u, _dest, false] call BCT_fg_dash;
		if ((_hop getOrDefault ["result", "none"]) != "") exitWith {};
		private _late = parseNumber ((_label splitString " ") select 2);
		isNil { _u setCaptive true; { _u disableAI _x } forEach ["MOVE", "AUTOTARGET", "TARGET", "ANIM"]; };
		[{ _this playMoveNow "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon"; }, _u, _late] call CBA_fnc_waitAndExecute;
		private _up = [{ [_u] call BCT_fg_handsUp }, 7, 0.05] call BCT_waitUntil;
		[_up, format ["%1: the pose stands (%2)", _label, animationState _u]] call BCT_assertTrue;
		[isNil { _u getVariable "bcombat_hop_left" }, format ["%1: nothing left behind", _label]] call BCT_assertTrue;
	}] call _run;
} forEach [0.1, 0.2, 0.7];
{
	_x params ["_claim", "_who"];
	[format ["F11 %1, %2", _claim, _who], 10 + _forEachIndex, {
		params ["_label", "_u", "_dest"];
		private _hop = [_u, _dest, false] call BCT_fg_dash;
		if ((_hop getOrDefault ["result", "none"]) != "") exitWith {};
		private _tie = createVehicle ["Land_HelipadEmpty_F", getPosATL _u, [], 0, "CAN_COLLIDE"];
		private _claimed = time;
		isNil { if ("captive" in _label) then { _u setCaptive true; } else { _u disableAI "ANIM"; }; };
		sleep 0.2;
		isNil {
			if ("attached" in _label) then { _tie setPosASL getPosASL _u; _u attachTo [_tie]; } else { _u setVariable ["BIS_fnc_moduleRemoteControl_owner", _tie]; };
		};
		private _taken = time - _claimed;
		waitUntil { sleep 0.02; time > _claimed + 1.25 };
		isNil { detach _u; _u setVariable ["BIS_fnc_moduleRemoteControl_owner", nil]; };
		private _at = getPosASL _u;
		sleep 3;
		private _text = format ["%1: he runs on %2 m in 3 s, anim=%3", _label, (_u distance2D _at) toFixed 1, animationState _u];
		diag_log ("[BCOMBAT_TEST] INFO test_framework_guards: " + _text);
		[_taken < 0.45, format ["%1: fixture, taken %2 s after the claim", _label, _taken toFixed 2]] call BCT_assertTrue;
		[_u distance2D _at < 1 && { vectorMagnitude velocity _u < 0.2 }, _text] call BCT_assertTrue;
		deleteVehicle _tie;
	}] call _run;
} forEach [["locked", "attached"], ["captive", "attached"], ["locked", "module"]];

// F7: 60 m from the shooter, in the open. The free soldier shows that the drop would come.
private _shooter = [[9570, 440, 0], east] call _soldier;
_shooter disableAI "ALL";
private _fire = [];
{
	private _u = [[9540 + 30 * _forEachIndex, 380, 0]] call _soldier;
	_fire pushBack (_x + [_u]);
} forEach [["free", []], ["ANIM", ["ANIM"]], ["revive", ["ANIM", "AUTOTARGET", "FSM", "MOVE", "TARGET"]]];
{ [_x select 2, 8] call BCT_waitUnitInit; (_x select 2) setDir ((_x select 2) getDir _shooter); (_x select 2) reveal [_shooter, 4]; } forEach _fire;
sleep 3;
{
	_x params ["_label", "_locks", "_u"];
	{ _u disableAI _x } forEach _locks;
	_u setVariable ["BCT_fg_moves", []];
	_u addEventHandler ["AnimChanged", { params ["_u", "_a"]; (_u getVariable "BCT_fg_moves") pushBack toLowerANSI _a; }];
	[_u, 1, 90, time + 20, time + 25, time + 30, _shooter] call bcombat_fnc_fsm_trigger;
} forEach _fire;
sleep 2.5;
{
	_x params ["_label", "", "_u"];
	private _dropped = (_u getVariable "BCT_fg_moves") findIf { "ppnemstpsraswrfldnon" in _x } >= 0;
	[_dropped, _label == "free", format ["F7 %1: thrown prone (%2)", _label, _u getVariable "BCT_fg_moves"]] call BCT_assertEqual;
	[toUpper unitPos _u, "DOWN", format ["F7 %1: suppression still asks for the stance", _label]] call BCT_assertEqual;
} forEach _fire;

// F8: hops off, so the run is a plain doMove.
{ waitUntil { sleep 0.1; scriptDone _x }; } forEach _threads;
bcombat_allow_driven_movement = false;
private _r = [[9510, 480, 0]] call _soldier;
[_r, 8] call BCT_waitUnitInit;
sleep 2;
[_r, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[9540, 480, 0], objNull, 2], objNull, "incoming fire"]] call bcombat_fnc_task_set;
[[{ currentCommand _r == "MOVE" && { vectorMagnitude velocity _r > 2 } }, 6, 0.02] call BCT_waitUntil, "F8 running to cover"] call BCT_assertTrue;
private _commands = [];
BCT_fg_commands = _commands;
private _eh = (group _r) addEventHandler ["CommandChanged", { params ["", "_command"]; BCT_fg_commands pushBack _command; }];
_r disableAI "ANIM";
private _over = [{ !([_r] call bcombat_fnc_has_task) }, 3, 0.02] call BCT_waitUntil;
sleep 1;
[_over, "F8 the walk to cover ends under the lock"] call BCT_assertTrue;
[_commands, [], "F8 no movement command while the animation is locked"] call BCT_assertEqual;
[[_r] call bcombat_fnc_describe_ineligibility, "ANIM lock", "F8 the reason bCombat gives"] call BCT_assertEqual;
(group _r) removeEventHandler ["CommandChanged", _eh];
_r enableAI "ANIM";
[[_r] call bcombat_fnc_can_reposition, "F8 free again after the lock"] call BCT_assertTrue;

{ missionNamespace setVariable _x; } forEach _saved;
[_cleanup] call BCT_cleanup;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_fg_features", "BCT_fg_state", "BCT_fg_surrender", "BCT_fg_medic", "BCT_fg_dash", "BCT_fg_handsUp", "BCT_fg_surrendered", "BCT_fg_commands"];
