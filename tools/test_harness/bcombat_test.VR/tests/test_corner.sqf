// The corner routine (lib/corner.sqf), behind the dev feature Body. Each soldier holds cover near the corner of a house, the
// enemy along its far face. He knows of him by a report only.
//   C1: Seated just inside the edge, out for a burst and back, again and again, with the open side on either hand: he hits,
//       and fires nothing while hidden. The hold is as long as it was, and at its end everything is given back.
//   C2: In RED Arma puts an ATTACK over his STOP. The pulse takes it off, he stays where he is, no more than two a second.
//   C3: Given up at once, with everything returned: an order while he is hidden, an order while he is out, a PATH lock, captive,
//       the hold released. A cover move takes him out of a turn.
//   C4: Suppressed while out he goes back, and no turn is begun until it has worn off.
//       Fire that would have him run for cover sends him back to his corner, if the corner covers him from it.
//   C5: A grenade near him: hidden or out, he is the engine's.
//   C6: A mission that locks everything while he hides keeps it: FIREWEAPON comes back with ANIM and no sooner.
//   C7: A report that is wrong: turns that find nobody are few and then end.
//   C8: With the dev feature off nothing of this happens: no record, no lock, no command.
//   C9: 60 m off, where Arma looks for a man again only now and then, and after a sighting of his own a moment before: he comes
//       out when it is about to look, and the first turn brings a round.

private _saved = [bcombat_dev_body, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_grenades, bcombat_action_record];
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;

private _cases = [
	["right", "corner", 1], ["left", "corner", -1], ["wall", "wall", 1],
	["red", "corner", 1, "RED"], ["redLeft", "corner", -1, "RED"],
	["orderHidden"], ["orderOut", "corner", -1], ["path"], ["captive"], ["release", "corner", -1], ["cover"],
	["suppressed"], ["grenade"], ["posed", "corner", -1], ["nobody"], ["duck", "corner", -1], ["short", "corner", 1, "YELLOW", 14]
];
private _lanes = [_cases, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
private _ofName = { private _name = _this; _lanes select (_lanes findIf { (_x get "label") == _name }) };
private _of = { (_this select 0) call _ofName };
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, format ["every soldier kneels under his STOP (%1)", _lanes apply { [_x get "label", currentCommand (_x get "u"), animationState (_x get "u")] }]] call BCT_assertTrue;
// One of the men in RED has a leader, the other is alone. Arma gives both an ATTACK.
{
	private _u = (_x call _of) get "u";
	private _lead = (group _u) createUnit ["B_Soldier_F", ((_x call _of) get "origin") vectorAdd [-3, -12, 0], [], 0, "NONE"];
	(group _u) selectLeader _lead;
	_lead allowDamage false;
	{ _lead disableAI _x; } forEach ["PATH", "TARGET", "AUTOTARGET"];
	_all pushBack _lead;
} forEach [["red"]];
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
// The enemy of "nobody" is gone before the first look.
private _nobody = ["nobody"] call _of;
(_nobody get "e") setPosASL ([_nobody get "origin", 1, -3, 16] call BCT_cornerAt);

// What can only be seen while it happens, frame by frame.
private _watch = createHashMapFromArray [["violations", []], ["pulses", createHashMap], ["far", createHashMap]];
private _eye = [{
	params ["_args"];
	_args params ["_lanes", "_watch"];
	{
		private _lane = _x;
		private _u = _x get "u";
		if ("result" in (_x get "record") && { !("after" in _x) }) then {
			// A direct hop that takes him on has his MOVE off by its own hand.
			_x set ["after", ["FIREWEAPON", "MOVE"] select { !(_u checkAIFeature _x) && { _x != "MOVE" || { !([_u] call bcombat_fnc_hop_active) } } }];
			{ if (!isNil { _u getVariable _x }) then { (_lane get "after") pushBack _x; }; } forEach ["bcombat_corner_ai_state", "bcombat_step_ai_state", "bcombat_step"];
		};
		private _r = _u getVariable "bcombat_corner";
		if (isNil "_r") then { continue };
		private _state = _r get "state";
		if (_state == "hold" && { bcombat_corner_hush } && { _u checkAIFeature "FIREWEAPON" } && { time > (_r get "next") + 0.4 }) then {
			(_watch get "violations") pushBackUnique [_x get "label", "hidden with leave to fire"];
		};
		if (_state == "fire" && { !(_u checkAIFeature "FIREWEAPON") } && { _u checkAIFeature "ANIM" }) then { (_watch get "violations") pushBackUnique [_x get "label", "out without leave to fire"]; };
		if (_state in ["hold", "out", "fire", "back", "fix"]) then {
			private _far = _u distance2D ((_r get "offer") get "anchor");
			(_watch get "far") set [_x get "label", _far max ((_watch get "far") getOrDefault [_x get "label", 0])];
		};
	} forEach _lanes;
}, 0, [_lanes, _watch]] call CBA_fnc_addPerFrameHandler;

private _seated = [{ _lanes findIf { ((_x get "record") get "seats") == 0 || { ((_x get "record") get "state") in ["ask", "wait", "seat"] } } < 0 }, 12, 0.02] call BCT_waitUntil;
diag_log text format ["[BCT_CORNER] seated=%1 after %2 s", _seated, time - ((_lanes select 0) get "heldAt")];
[_seated, format ["C1 every soldier is seated (%1)", (_lanes select { ((_x get "record") get "seats") == 0 }) apply { [_x] call BCT_cornerState }]] call BCT_assertTrue;

// Each case waits for a state of the routine, acts, and looks again a moment later. All at once, or the holds would run out.
private _away = { _this doMove (_this getRelPos [25, 180]); };
private _shells = createHashMap;
private _acts = [
	["orderHidden", ["hold"], _away], ["orderOut", ["fire"], _away], ["path", ["out"], { _this disableAI "PATH"; }], ["captive", ["out", "fire"], { _this setCaptive true; }],
	["release", ["fire", "back", "fix"], { [_this, "move"] call bcombat_fnc_owner_release; }],
	["cover", ["out", "fire"], {
		private _to = _this getRelPos [9, 180];
		[_this, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_to, objNull, 0, createHashMap], objNull, "direct"]] call bcombat_fnc_task_set;
	}],
	["duck", ["fire"], {
		private _dispatch = {
			params ["_u", "_from"];
			[createHashMapFromArray [["unit", _u], ["priority", bcombat_task_prio_cover], ["enemy", (_u getVariable "BCT_lane") get "e"],
				["trigger", "incoming fire"], ["incoming", true], ["anchor", [true, _from, 0]]], [_u getRelPos [9, 180], 1, 0, createHashMap]] call bcombat_fnc_cover_dispatch
		};
		private _lane = _this getVariable "BCT_lane";
		private _behind = [[_lane get "origin", _lane get "mirror", -1, -30] call BCT_cornerAt, 1.4] call { params ["_at", "_up"]; _at vectorAdd [0, 0, _up] };
		_this setVariable ["BCT_ducks", [[_this, true, _behind] call bcombat_fnc_corner_duck, [_this, aimPos (_lane get "e")] call _dispatch, [_this] call bcombat_fnc_task_get_name]];
	}],
	["posed", ["hold"], { _this disableAI "ALL"; }],
	["suppressed", ["fire"], { _this setSuppression 1; }],
	["grenade", ["out", "fire", "hold"], {
		private _shell = createVehicle ["Sign_Sphere10cm_F", (getPosATL _this) vectorAdd [2, -3, 0], [], 0, "CAN_COLLIDE"];
		_this setVariable ["BCT_shell", _shell];
		_this setVariable ["bcombat_grenade_evade", [[_shell], time + 4, -1]];
	}]
];
private _acted = createHashMap;
private _actBy = time + 25;
private _turnsUnderFire = 0;
while { time < _actBy && { count _acted < count _acts || { time < selectMax (values _acted) + 5 } } } do {
	isNil {
		{
			_x params ["_name", "_states", "_act"];
			private _u = (_name call _ofName) get "u";
			if !(_name in _acted) then {
				if (([_u] call bcombat_fnc_corner_state) in _states) then { _u call _act; _acted set [_name, time]; };
			} else {
				if (_name == "suppressed" && { time < (_acted get _name) + 5 }) then {
					_u setSuppression 1;
					if (time > (_acted get _name) + 0.3 && { ([_u] call bcombat_fnc_corner_state) in ["out", "fire"] }) then { _turnsUnderFire = _turnsUnderFire + 1; };
				};
				if (time >= (_acted get _name) + 0.4 && { !((_name + " checked") in _shells) }) then {
					_shells set [_name + " checked", true];
					private _lane = _name call _ofName;
					private _r = _lane get "record";
					private _off = ["MOVE", "FIREWEAPON", "ANIM", "PATH"] select { !(_u checkAIFeature _x) };
					private _state = format ["%1, features off %2", [_lane] call BCT_cornerState, _off];
					switch (_name) do {
						case "suppressed": { [(_r get "backWhy") == "suppressed" && { (_r get "state") in ["back", "fix", "hold"] }, "C4 suppressed he goes back. " + _state] call BCT_assertTrue; };
						case "duck": {
							private _was = _u getVariable "BCT_ducks";
							[_was isEqualTo [false, "", "bcombat_fnc_task_corner"] && { (_r get "backWhy") == "incoming fire" } && { (_r get "state") in ["back", "fix", "hold"] },
								format ["C4 under fire his corner covers him from, he goes back and does not run (%1). %2", _was, _state]] call BCT_assertTrue;
						};
						case "grenade": {
							[!([_u] call bcombat_fnc_corner_acting) && { _off isEqualTo [] } && { isNil { _u getVariable "bcombat_corner_ai_state" } }, "C5 with a grenade near he is the engine's. " + _state] call BCT_assertTrue;
						};
						case "posed": { ["result" in _r && { count _off == 4 }, "C6 the lock of everything stands. " + _state] call BCT_assertTrue; };
						default { ["result" in _r && { _lane getOrDefault ["after", [""]] isEqualTo [] }, format ["C3 %1: given up, everything returned. %2, not returned %3", _name, _state, _lane getOrDefault ["after", ["no end"]]]] call BCT_assertTrue; };
					};
				};
			};
		} forEach _acts;
	};
	sleep 0.01;
};
[count _acted, count _acts, format ["fixture: every case came up (%1)", keys _acted]] call BCT_assertEqual;
[_turnsUnderFire, 0, "C4 no turn is begun or gone on with while suppressed"] call BCT_assertEqual;
((["suppressed"] call _of) get "u") setSuppression 0;
private _posed = (["posed"] call _of) get "u";
[!(_posed checkAIFeature "FIREWEAPON") && { !(_posed checkAIFeature "MOVE") }, "C6 the lock of everything still stands"] call BCT_assertTrue;
_posed enableAI "ANIM";
[[{ _posed checkAIFeature "FIREWEAPON" }, 12] call BCT_waitUntil, "C6 FIREWEAPON is back once ANIM is"] call BCT_assertTrue;

// --- C1, C2, C7: let the holds run out ---
[{ _lanes findIf { !("result" in (_x get "record")) } < 0 }, 60] call BCT_waitUntil;
[_eye] call CBA_fnc_removePerFrameHandler;
{ diag_log text ("[BCT_CORNER] " + ([_x] call BCT_cornerState) + format [", furthest %1, pulses %2", (_watch get "far") getOrDefault [_x get "label", -1], (_x get "record") getOrDefault ["pulses", 0]]); } forEach _lanes;
{
	private _lane = [_x] call _of;
	private _r = _lane get "record";
	private _state = [_lane] call BCT_cornerState;
	[(_r get "turns") >= 3, "C1 he takes turns. " + _state] call BCT_assertTrue;
	[(_lane get "hits") >= 3, "C1 he hits. " + _state] call BCT_assertTrue;
	[(_lane get "hidden"), 0, "C1 no round while hidden. " + _state] call BCT_assertEqual;
	[((_watch get "far") getOrDefault [_x, 99]) <= 1.4, format ["C1 never further than a step from the spot (%1 m). %2", (_watch get "far") get _x, _state]] call BCT_assertTrue;
	[_lane getOrDefault ["after", ["no end"]], [], "C1 everything is returned at the end. " + _state] call BCT_assertEqual;
} forEach ["right", "left", "wall", "red", "redLeft"];
[_watch get "violations", [], "C1 leave to fire follows the state"] call BCT_assertEqual;
private _pulsed = ["red", "redLeft"] apply { ((_x call _ofName) get "record") getOrDefault ["pulses", 0] };
[selectMax _pulsed > 0, format ["C2 an ATTACK came and was taken off (%1)", _pulsed]] call BCT_assertTrue;
{
	private _lane = [_x] call _of;
	private _pulses = (_lane get "record") getOrDefault ["pulses", 0];
	[_pulses <= (_lane get "seconds"), format ["C2 the pulse is bounded (%1). %2", _pulses, [_lane] call BCT_cornerState]] call BCT_assertTrue;
	[unitCombatMode (_lane get "u"), "RED", "C2 his combat mode is as it was"] call BCT_assertEqual;
} forEach ["red", "redLeft"];
{
	private _u = (_x call _ofName) get "u";
	[!([animationState _u] call bcombat_fnc_lean_adjusted), format ["C3 %1: not left in a lean (%2)", _x, animationState _u]] call BCT_assertTrue;
} forEach ["orderOut", "path", "captive", "release", "cover"];
private _short = ["short"] call _of;
[(_short get "record") get "result" in ["hold at its cap", "hold over"], "C1 the hold is no longer than it was. " + ([_short] call BCT_cornerState)] call BCT_assertTrue;
[((_nobody get "record") get "turns") <= 5, "C7 turns that find nobody are few. " + ([_nobody] call BCT_cornerState)] call BCT_assertTrue;
{ _all pushBack ((_x get "u") getVariable ["BCT_shell", objNull]); } forEach _lanes;
[_all] call BCT_cleanup;
[[{ bcombat_corners isEqualTo [] && { bcombat_corner_pfh == -1 } }, 2] call BCT_waitUntil, "no routine and no handler is left"] call BCT_assertTrue;

// --- C8 ---
bcombat_dev_body = false;
_lanes = [[["off", "corner", 1, "YELLOW", 10], ["offLeft", "corner", -1, "YELLOW", 10]], [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
_all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
[{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
private _touched = false;
private _end = time + 6;
while { time < _end } do {
	{
		private _u = _x get "u";
		if (!isNil { _u getVariable "bcombat_corner" } || { !isNil { _u getVariable "bcombat_step" } } || { !isNil { _u getVariable "bcombat_corner_ai_state" } } || { !(_u checkAIFeature "MOVE") }) then { _touched = true; };
	} forEach _lanes;
	sleep 0.02;
};
[!_touched, "C8 with the dev feature off nothing happens"] call BCT_assertTrue;
[_all] call BCT_cleanup;

// --- C9 ---
bcombat_dev_body = true;
_lanes = [["near", 1], ["nearLeft", -1], ["again", 1], ["againLeft", -1]] apply { [_x select 0, "corner", _x select 1, "YELLOW", 24] };
_lanes = [_lanes, [3200, 5200, 0], 60] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
_all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
[{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
isNil { {
	(_x get "u") setPosASL ([_x get "origin", _x get "mirror", 2, -2.5] call BCT_cornerAt);
	(_x get "u") reveal [_x get "e", 4];
} forEach _lanes; };
private _saw = [{ _lanes findIf { ((_x get "u") targetKnowledge (_x get "e")) select 2 < 0 } < 0 }, 10] call BCT_waitUntil;
[_saw, "fixture: he has seen the enemy from the open"] call BCT_assertTrue;
sleep 1;
isNil { {
	(_x get "u") setPosASL ([_x get "origin", _x get "mirror", -1.1, -1.7] call BCT_cornerAt);
	(_x get "u") setDir 0;
} forEach _lanes; };
sleep 1;
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
[{ _lanes findIf { ((_x get "record") get "turns") < 1 && { !("result" in (_x get "record")) } } < 0 }, 24, 0.02] call BCT_waitUntil;
private _shot = _lanes select { (_x get "rounds") > 0 };
{ diag_log text ("[BCT_CORNER] far: " + ([_x] call BCT_cornerState)); } forEach _lanes;
[count _shot >= 3, format ["C9 the first turn brings a round (%1)", _lanes apply { [_x] call BCT_cornerState }]] call BCT_assertTrue;
[_lanes findIf { (_x get "hidden") > 0 } < 0, "C9 no round while hidden"] call BCT_assertTrue;
[_all] call BCT_cleanup;

_saved params ["_dev", "_detail", "_initiative", "_grenades"];
bcombat_dev_body = _dev;
bcombat_degradation_distance = _detail;
bcombat_allow_initiative = _initiative;
bcombat_allow_grenades = _grenades;
bcombat_player_positions_until = -1;
