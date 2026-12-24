// The first hop of a run to cover by a soldier who stands upright (dev feature Body; bcombat_fnc_hop_upright_wanted and
// the "kneel" branches of lib/hop.sqf). Every soldier stands still when he is given the cover.
//   U1: Off, he runs crouched, as before the dev feature.
//   U2: On, he runs upright and ends on one knee at the spot, with everything he was locked in given back: ready or in one
//       of Arma's idle animations, cover ahead or behind, a barrier behind the spot. A mission's UP leaves out the kneel.
//   U3: On, ended in the run by a leg hit, a new order, a PATH lock, captivity: the hop ends for that reason and leaves
//       nothing locked. The new order is carried out.
//   U4: On, who gets the crouched hop, by the dry run: on his way down, his pistol in hand, a later hop of the run, a
//       mission's MIDDLE, a man close past the spot, a corner on the way, the part or the dev feature off. With a man
//       1.4 m past the spot he still runs upright, but brakes earlier.
//   U5: On, he begins to go down between the dry run and the start: he runs crouched.

call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";
private _savedDetail = bcombat_degradation_distance;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_direct_hop;
private _savedSides = +bcombat_allowed_sides;
private _savedDev = bcombat_dev_body;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = true;
bcombat_allowed_sides = [west];

private _base = [6440, 2200, 0];
private _upright = "amovpercmrunsraswrfldf";
private _crouched = "AmovPknlMrunSrasWrflDf";
private _cleanup = [];
private _new = {
	params ["_label", "_gait", "_bearing", "_dist", ["_more", []]];
	private _u = [_base vectorAdd [14 * count _cleanup, 0, 0], _gait] call BCT_msRunner;
	_cleanup pushBack _u;
	_u allowDamage false;
	createHashMapFromArray ([["label", _label], ["unit", _u], ["bearing", _bearing], ["dist", _dist]] + _more)
};

private _off = ["U1 off", "stand", 0, 6] call _new;
private _arrive = [
	["U2 ready, ahead", "stand", 0, 6] call _new,
	["U2 ready, behind", "stand", 170, 6] call _new,
	["U2 idle, ahead", "idle", 0, 6] call _new,
	["U2 idle, beside", "idle", -90, 4] call _new,
	["U2 a barrier behind the spot", "idle", 0, 6, [["barrier", true]]] call _new,
	["U2 mission UP", "stand", 0, 6, [["stanceOrder", "UP"]]] call _new
];
private _cut = [
	["U3 leg hit", "stand", 0, 10, [["why", "wounded"], ["act", { params ["_u"]; _u allowDamage true; _u setHitPointDamage ["HitLegs", 0.7]; _u allowDamage false; }]]] call _new,
	["U3 new order", "stand", 0, 10, [["why", "order"], ["act", { params ["_u", "_rec"]; private _to = (getPosATL _u) vectorAdd [0, -30, 0]; _rec set ["to", _to]; _u doMove _to; }]]] call _new,
	["U3 path lock", "stand", 0, 10, [["why", "cannot reposition"], ["act", { params ["_u"]; _u disableAI "PATH"; }]]] call _new,
	["U3 captive", "stand", 0, 10, [["why", "not eligible"], ["act", { params ["_u"]; _u setCaptive true; }]]] call _new
];
{ _x set ["actFrom", "runAt"]; } forEach _cut;
private _asked = ["U4", "stand", 0, 6] call _new;
private _late = ["U5", "stand", 0, 6] call _new;
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _cleanup;

// ============================================================================
// U1, U2: he gets there
// ============================================================================
bcombat_dev_body = false;
[[_off], 6] call BCT_msRunBatch;
private _hop = _off getOrDefault ["hop", createHashMap];
[[_hop getOrDefault ["move", ""], "kneel" in _hop, _hop getOrDefault ["result", ""]], [_crouched, false, "arrived"], "U1: with the dev feature off he runs crouched"] call BCT_assertEqual;

bcombat_dev_body = true;
{
	if ("barrier" in _x) then {
		private _wall = createVehicle ["Land_CncBarrier_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
		_wall setPosATL ((getPosATL (_x get "unit")) vectorAdd [0, 6.95, 0]);
		_cleanup pushBack _wall;
	};
} forEach _arrive;
[_arrive, 7] call BCT_msRunBatch;
{
	private _rec = _x;
	private _u = _rec get "unit";
	private _label = _rec get "label";
	private _hop = _rec getOrDefault ["hop", createHashMap];
	private _first = ([_u] call BCT_msNotes) param [0, ["", ""]];
	private _clock = { ((_hop getOrDefault [_this, -1]) - (_hop getOrDefault ["start", 0])) toFixed 2 };
	diag_log text format ["[BCOMBAT_TEST] INFO test_upright_start %1: first=%2 result=%3 miss=%4 ran at %5 s, ended at %6 s", _label, _first,
		_hop getOrDefault ["result", "none"], (_rec getOrDefault ["miss", -1]) toFixed 2, "runAt" call _clock, "endedAt" call _clock];
	[_first select 0, "direct hop", format ["%1: a hop is the first order", _label]] call BCT_assertEqual;
	[(toLowerANSI (_hop getOrDefault ["move", ""])) find _upright == 0, format ["%1: he runs upright (%2)", _label, _hop getOrDefault ["move", ""]]] call BCT_assertTrue;
	[_hop getOrDefault ["result", ""], "arrived", format ["%1: the hop ends at the spot", _label]] call BCT_assertEqual;
	[(_rec getOrDefault ["miss", 99]) <= 1, format ["%1: he ends at the spot (%2 m)", _label, (_rec getOrDefault ["miss", 99]) toFixed 2]] call BCT_assertTrue;
	if ("barrier" in _rec) then { [_hop getOrDefault ["short", 0], 0.5, format ["%1: he brakes half a metre earlier", _label]] call BCT_assertEqual; };
	[_rec getOrDefault ["low", false], _label != "U2 mission UP", format ["%1: on one knee at the spot, unless the mission wants him up (stance=%2 unitPos=%3)", _label, stance _u, unitPos _u]] call BCT_assertEqual;
	[_u] call bcombat_fnc_task_clear;
} forEach _arrive;
[{ (_arrive findIf { [_x get "unit"] call bcombat_fnc_has_task }) < 0 }, 4, 0.05] call BCT_waitUntil;
sleep 0.2;
{
	private _u = _x get "unit";
	[[_u] call BCT_msRestored, format ["%1: MOVE, PATH, TARGET, AUTOTARGET and the speed are back (MOVE=%2 speed=%3)", _x get "label", _u checkAIFeature "MOVE", getForcedSpeed _u]] call BCT_assertTrue;
} forEach _arrive;
[unitPos ((_arrive select 5) get "unit"), "Up", "U2: the mission's stance order is still there"] call BCT_assertEqual;

// ============================================================================
// U3: ended early
// ============================================================================
[_cut, 5] call BCT_msRunBatch;
{
	private _rec = _x;
	private _u = _rec get "unit";
	private _label = _rec get "label";
	private _hop = _rec getOrDefault ["hop", createHashMap];
	diag_log text format ["[BCOMBAT_TEST] INFO test_upright_start %1: result=%2 jump=%3", _label, _hop getOrDefault ["result", "none"], (_rec getOrDefault ["jump", 0]) toFixed 2];
	["acted" in _rec && { "kneel" in _hop } && { (_hop get "runAt") >= 0 }, format ["%1: it comes in his run", _label]] call BCT_assertTrue;
	[_hop getOrDefault ["result", ""], _rec get "why", format ["%1: the hop ends for that reason", _label]] call BCT_assertEqual;
	[(_rec getOrDefault ["jump", 0]) <= 0.5, format ["%1: no jump (%2 m)", _label, (_rec getOrDefault ["jump", 0]) toFixed 2]] call BCT_assertTrue;
	[_u] call bcombat_fnc_task_clear;
	[{ !([_u] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
	sleep 0.1;
	[isNil { _u getVariable "bcombat_hop_ai_state" } && { ["MOVE", "TARGET", "AUTOTARGET"] findIf { !(_u checkAIFeature _x) } < 0 }, format ["%1: nothing stays locked", _label]] call BCT_assertTrue;
} forEach _cut;
private _ordered = _cut select 1;
// From a stop it takes him three seconds and more to get 2 m nearer to a point behind him.
[[{ (_ordered get "unit") distance2D (_ordered getOrDefault ["to", [0, 0, 0]]) < 27 }, 10, 0.1] call BCT_waitUntil, format ["U3: the new order is carried out (%1 m left of 30)", ((_ordered get "unit") distance2D (_ordered getOrDefault ["to", [0, 0, 0]])) toFixed 1]] call BCT_assertTrue;
[(_cut select 2 get "unit") checkAIFeature "PATH", "U3: the mission's PATH lock is still there"] call BCT_assertFalse;

// ============================================================================
// U4: who runs crouched
// ============================================================================
private _u4 = _asked get "unit";
private _goal = (getPosATL _u4) vectorAdd [0, 6, 0];
_goal set [2, 0];
private _dry = {
	params [["_first", true]];
	private _plan = [_u4, _goal, "", -1, true, false, createHashMap, _first] call bcombat_fnc_hop_probe;
	[_plan get "why", _plan getOrDefault ["gait", ""], "kneel" in _plan]
};
private _stands = { [{ [_u4] call BCT_msSteady }, 15, 0.01] call BCT_waitUntil };
[_u4] call BCT_msRun;
private _mate = [west, (_base vectorAdd [-20, 15, 0])] call BCT_spawnUnit;
private _wall = createVehicle ["Land_CncWall4_F", (_base vectorAdd [-20, 0, 0]), [], 0, "CAN_COLLIDE"];
_cleanup append [_mate, _wall];
_mate disableAI "ALL";
[call _stands, "U4 he stands upright and ready"] call BCT_assertTrue;
[call _dry, ["", "upright", true], "U4 fixture: nothing speaks against the upright run"] call BCT_assertEqual;
[[false] call _dry, ["", "crouch", false], "U4 a later hop of the run"] call BCT_assertEqual;
{
	_x params ["_label", "_do", "_undo"];
	call _stands;
	private _out = [];
	isNil {
		call _do;
		_out = call _dry;
		call _undo;
	};
	[_out, ["", "crouch", false], format ["U4 %1", _label]] call BCT_assertEqual;
} forEach [
	["the part switched off", { bcombat_hop_upright_start = false; }, { bcombat_hop_upright_start = true; }],
	["the dev feature off", { bcombat_dev_body = false; }, { bcombat_dev_body = true; }],
	["a mission's MIDDLE", { _u4 setUnitPos "MIDDLE"; }, { _u4 setUnitPos "AUTO"; }],
	["his pistol in his hands", { _u4 selectWeapon handgunWeapon _u4; }, { _u4 selectWeapon primaryWeapon _u4; }]
];
private _short = { ([_u4, _goal, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe) getOrDefault ["short", 0] };
[call _short, 0, "U4 with the ground past the spot free he aims at the spot"] call BCT_assertEqual;
_mate setPosATL (_goal vectorAdd [0, 1.4, 0]);
sleep 0.1;
call _stands;
[[call _dry, call _short], [["", "upright", true], 0.5], "U4 with a man 1.4 m past the spot he brakes earlier"] call BCT_assertEqual;
_mate setPosATL (_goal vectorAdd [0, 0.9, 0]);
sleep 0.1;
call _stands;
[call _dry, ["", "crouch", false], "U4 a man 0.9 m past the spot"] call BCT_assertEqual;
_mate setPosATL (_base vectorAdd [-20, 15, 0]);
// A wall across the straight line that ends half a metre beyond it: the way goes round its end.
_wall setDir 0;
_wall setPosATL ((getPosATL _u4) vectorAdd [1.5, 4, 0]);
sleep 0.1;
call _stands;
private _bent = [_u4, (getPosATL _u4) vectorAdd [0, 8, 0], "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe;
[[_bent get "why", _bent getOrDefault ["gait", ""], count (_bent getOrDefault ["path", []])], ["", "crouch", 2], "U4 a corner on the way"] call BCT_assertEqual;
_wall setPosATL (_base vectorAdd [-20, 0, 0]);
sleep 0.1;

// Going down: the crouched run is quicker for him.
_u4 setVariable ["BCT_msGait", "kneel"];
call _stands;
[call _dry, ["", "crouch", false], "U4 on his way down"] call BCT_assertEqual;

// ============================================================================
// U5: he goes down before the start
// ============================================================================
private _u5 = _late get "unit";
[_u5] call BCT_msRun;
[[{ [_u5] call BCT_msSteady }, 15, 0.01] call BCT_waitUntil, "U5 he stands upright and ready"] call BCT_assertTrue;
private _to = (getPosATL _u5) vectorAdd [0, 6, 0];
_to set [2, 0];
private _plan = createHashMap;
_u5 setUnitPosWeak "MIDDLE";
_u5 playMoveNow "AmovPknlMstpSrasWrflDnon";
// The last dry run before he begins to go down.
private _goes = [{
	private _late = [_u5, _to, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe;
	if (_late getOrDefault ["gait", ""] == "upright") then { _plan = _late; };
	(toLowerANSI animationState _u5) find "_amovpknl" > 0
}, 4, 0.01] call BCT_waitUntil;
[_goes && { time - (_plan getOrDefault ["at", -9]) < 0.25 }, format ["U5 fixture: a fresh plan that says upright (%1)", _plan getOrDefault ["gait", "none"]]] call BCT_assertTrue;
private _started = [_u5, _plan] call bcombat_fnc_hop_start;
[[_started getOrDefault ["result", "none"], _started getOrDefault ["move", ""]], ["", _crouched], "U5: he runs crouched"] call BCT_assertEqual;
[_u5] call bcombat_fnc_hop_stop;
sleep 0.2;
[[_u5] call BCT_msRestored, "U5: everything is given back"] call BCT_assertTrue;

[_cleanup] call BCT_cleanup;
BCT_msBatch = nil;
bcombat_dev_body = _savedDev;
bcombat_allowed_sides = _savedSides;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
