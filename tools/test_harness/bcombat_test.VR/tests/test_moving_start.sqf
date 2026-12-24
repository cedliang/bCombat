// A hop that takes over a moving soldier (dev feature Body; bcombat_fnc_hop_takeover_wanted, bcombat_fnc_hop_stop_ground
// and the "takeover" branches of lib/hop.sqf). Every soldier runs along a waypoint when he is given the cover.
//   M1: Off, cover behind his shoulder is walked to: "no room to blend", as before the dev feature.
//   M2: On, an upright runner is taken over: stopped, turned, run to the spot over the checked ground, on one knee there,
//       with everything he was locked in given back. Two asked in one frame are both taken over.
//   M3: On, a crouched runner is taken over in the crouched run. A mission's MIDDLE gives an upright runner the crouched
//       run, its UP the upright run without the kneel.
//   M4: On, a body wound with sound legs is taken over, upright or crouched, and keeps to the checked ground.
//   M5: On, ended 0.2 s after the start by a leg hit, a new order, a PATH lock, captivity: the hop ends for that reason,
//       leaves nothing locked and does not set him back onto his old way. The new order is carried out. Where the way
//       from the place he came to stand is not free, he does not run it.
//   M6: On, who is refused, asked as a start that is vetoed at the last moment: cover ahead, ground of the stop or past
//       the spot not free, going down, another weapon, no leader, a mission's speed or stance,
//       the tactical pace that a run passes through.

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

private _cleanup = [];
private _base = [6440, 1560, 0];
private _log = { params ["_s"]; _s getVariable ["bcombat_owner_log", []] };
private _notes = { params ["_s"]; (([_s] call BCT_ownerEntries) select { (_x select 2) == "moving" }) apply { [_x select 4, _x select 5] } };

BCT_msAskCover = {
	params ["_u", "_rec"];
	[_u] call BCT_msFree;
	if ("stanceOrder" in _rec) then { _u setUnitPos (_rec get "stanceOrder"); };
	private _dir = getDir _u + (_rec get "bearing");
	private _goal = (getPosATL _u) vectorAdd [(_rec get "dist") * sin _dir, (_rec get "dist") * cos _dir, 0];
	_goal set [2, 0];
	_rec set ["goal", _goal];
	_rec set ["asked", time];
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
	_rec set ["accepted", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set];
};

// Runs a batch side by side: each soldier is asked once he is steady and followed for _seconds after it.
private _runBatch = {
	params ["_recs", "_seconds"];
	{ [_x get "unit"] call BCT_msRun; _x set ["phase", 0]; _x set ["born", time]; } forEach _recs;
	BCT_msBatch = [_recs, _seconds];
	private _eh = addMissionEventHandler ["EachFrame", {
		BCT_msBatch params ["_recs", "_seconds"];
		{
			private _rec = _x;
			private _u = _rec get "unit";
			switch (_rec get "phase") do {
				case 0: {
					if ([_u, true] call BCT_msSteady) then { [_u, _rec] call BCT_msAskCover; _rec set ["phase", 1]; };
					if (time - (_rec get "born") > 20) then { _rec set ["phase", 2]; };
				};
				case 1: {
					// Under fire until he is there, so that he does not get up at once.
					_u setVariable ["bcombat_suppression_time", time];
					[_u, _rec] call BCT_msSample;
					private _hop = _rec get "hop";
					if (!isNil "_hop") then {
						if ("act" in _rec && { !("acted" in _rec) } && { time - (_hop get "start") >= 0.2 }) then { [_u, _rec] call (_rec get "act"); _rec set ["acted", time]; };
						if ((_hop get "result") != "") then {
							if !("ended" in _rec) then { _rec set ["ended", time]; };
							if (stance _u == "CROUCH") then { _rec set ["low", true]; };
							if !("miss" in _rec) then { if (time - (_rec get "ended") > 0.2) then { _rec set ["miss", _u distance2D (_rec get "goal")]; }; };
						};
					};
					if (time - (_rec get "asked") >= _seconds) then { _rec set ["phase", 2]; };
				};
			};
		} forEach _recs;
	}];
	[{ (_recs findIf { (_x get "phase") < 2 }) < 0 }, 45, 0.1] call BCT_waitUntil;
	removeMissionEventHandler ["EachFrame", _eh];
	{ [("asked" in _x) && { _x get "accepted" }, format ["%1: a steady run and an accepted cover move (asked=%2 accepted=%3 speed=%4 anim=%5 body=%6 course=%7 steady=%8)", _x get "label", "asked" in _x, _x getOrDefault ["accepted", false],
		vectorMagnitude velocity (_x get "unit"), animationState (_x get "unit"), getDir (_x get "unit"), [0, 0, 0] getDir velocity (_x get "unit"), (_x get "unit") getVariable "BCT_msSteady"]] call BCT_assertTrue; } forEach _recs;
};
private _new = {
	params ["_label", "_gait", "_bearing", "_dist", ["_more", []]];
	private _u = [_base vectorAdd [12 * count _cleanup, 0, 0], _gait] call BCT_msRunner;
	_cleanup pushBack _u;
	_u allowDamage false;
	// A wounded soldier who carries a first aid kit may stop to treat himself.
	_u removeItems "FirstAidKit";
	private _rec = createHashMapFromArray ([["label", _label], ["unit", _u], ["bearing", _bearing], ["dist", _dist]] + _more);
	_rec
};
private _wound = {
	params ["_v", "_body", ["_legs", 0]];
	_v allowDamage true;
	_v setDamage _body;
	_v setHitPointDamage ["HitLegs", _legs];
	_v allowDamage false;
};

private _off = ["M1 off", "run", 135, 6] call _new;
private _arrive = [
	["M2 run, 135", "run", 135, 6] call _new,
	["M2 run, 135 to the left", "run", -135, 6] call _new,
	["M2 sprint, 180", "sprint", 180, 8] call _new,
	["M3 crouched run, 135", "crouch", 135, 6] call _new,
	["M3 mission MIDDLE", "run", 135, 6, [["stanceOrder", "MIDDLE"]]] call _new,
	["M3 mission UP", "run", 135, 6, [["stanceOrder", "UP"]]] call _new,
	["M4 body wound", "run", 135, 6] call _new,
	["M4 body wound, crouched", "crouch", 135, 6] call _new
];
private _cut = [
	["M5 leg hit", "run", 135, 8, [["why", "wounded"], ["act", { params ["_u"]; _u allowDamage true; _u setHitPointDamage ["HitLegs", 0.7]; _u allowDamage false; }]]] call _new,
	["M5 new order", "run", 135, 8, [["why", "order"], ["act", { params ["_u", "_rec"]; private _to = (getPosATL _u) vectorAdd [-30, 0, 0]; _rec set ["to", _to]; _u doMove _to; }]]] call _new,
	["M5 path lock", "run", 135, 8, [["why", "cannot reposition"], ["act", { params ["_u"]; _u disableAI "PATH"; }]]] call _new,
	["M5 captive", "run", 135, 8, [["why", "not eligible"], ["act", { params ["_u"]; _u setCaptive true; }]]] call _new,
	["M5 way shut", "run", 135, 8, [["why", "blocked"], ["act", {
		// As if he had been carried elsewhere, with a wall between him and the spot.
		params ["_u", "_rec"];
		(_rec get "hop") set ["ground", []];
		private _wall = createVehicle ["Land_CncWall4_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
		private _goal = _rec get "goal";
		private _dir = _goal getDir _u;
		_wall setDir _dir;
		_wall setPosATL (_goal vectorAdd [2.5 * sin _dir, 2.5 * cos _dir, 0]);
		_rec set ["wall", _wall];
	}]]] call _new
];
private _asked = ["M6", "run", 135, 6] call _new;
private _askedDown = ["M6 going down", "run", 135, 6] call _new;
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _cleanup;

// ============================================================================
// M1: off
// ============================================================================
bcombat_dev_body = false;
[[_off], 1.5] call _runBatch;
private _first = ([_off get "unit"] call _notes) param [0, ["", ""]];
[_first select 0 == "doMove" && { "no room to blend" in (_first select 1) }, format ["M1: with the dev feature off he is given a doMove that says why (log=%1)", [_off get "unit"] call _log]] call BCT_assertTrue;
["hop" in _off, "M1: no hop may run"] call BCT_assertFalse;

// ============================================================================
// M2-M4: taken over
// ============================================================================
bcombat_dev_body = true;
{ [(_arrive select _x) get "unit", 0.7] call _wound; } forEach [6, 7];
[_arrive, 7] call _runBatch;
{
	private _rec = _x;
	private _u = _rec get "unit";
	private _label = _rec get "label";
	private _first = ([_u] call _notes) param [0, ["", ""]];
	[_first select 0 == "direct hop" && { "from motion" in (_first select 1) }, format ["%1: taken over in his run (log=%2)", _label, [_u] call _log]] call BCT_assertTrue;
	private _hop = _rec getOrDefault ["hop", createHashMap];
	if (count _hop > 0) then {
		diag_log text format ["[BCOMBAT_TEST] INFO test_moving_start %1: result=%2 off=%3 jump=%4 miss=%5 ran at %6 s, ended at %7 s", _label, _hop get "result",
			(_rec getOrDefault ["off", 0]) toFixed 2, (_rec getOrDefault ["jump", 0]) toFixed 2, (_rec getOrDefault ["miss", -1]) toFixed 2, ((_hop get "runAt") - (_hop get "start")) toFixed 2, ((_hop getOrDefault ["endedAt", -1]) - (_hop get "start")) toFixed 2];
		[_hop get "result", "arrived", format ["%1: the hop ends at the spot", _label]] call BCT_assertEqual;
		["takeover" in _hop && { count (_hop get "ground") >= 4 }, format ["%1: the record holds the ground that was checked", _label]] call BCT_assertTrue;
		[(_rec getOrDefault ["off", 0]) <= 0.3, format ["%1: he keeps to the checked ground (%2 m outside)", _label, (_rec getOrDefault ["off", 0]) toFixed 2]] call BCT_assertTrue;
		[(_rec getOrDefault ["miss", 99]) <= 1, format ["%1: he ends at the spot (%2 m)", _label, (_rec getOrDefault ["miss", 99]) toFixed 2]] call BCT_assertTrue;
		[(_rec getOrDefault ["jump", 0]) <= 0.5, format ["%1: no jump (%2 m)", _label, (_rec getOrDefault ["jump", 0]) toFixed 2]] call BCT_assertTrue;
		private _upright = _label find "crouched" < 0 && { _label find "M3 mission MIDDLE" < 0 };
		[(_hop get "move") == (["AmovPknlMrunSrasWrflDf", "AmovPercMrunSrasWrflDf"] select _upright), format ["%1: the run fits his posture (%2)", _label, _hop get "move"]] call BCT_assertTrue;
		[_rec getOrDefault ["low", false], _label != "M3 mission UP", format ["%1: on one knee at the spot, unless the mission wants him up (stance=%2 unitPos=%3)", _label, stance _u, unitPos _u]] call BCT_assertEqual;
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _arrive;
[{ (_arrive findIf { [_x get "unit"] call bcombat_fnc_has_task }) < 0 }, 4, 0.05] call BCT_waitUntil;
sleep 0.2;
{
	private _u = _x get "unit";
	[[_u] call BCT_msRestored, format ["%1: MOVE, PATH, TARGET, AUTOTARGET and the speed are back (MOVE=%2 speed=%3)", _x get "label", _u checkAIFeature "MOVE", getForcedSpeed _u]] call BCT_assertTrue;
} forEach _arrive;
[unitPos ((_arrive select 5) get "unit"), "Up", "M3: the mission's stance order is still there"] call BCT_assertEqual;

// ============================================================================
// M5: ended early
// ============================================================================
[_cut, 5] call _runBatch;
{
	private _rec = _x;
	private _u = _rec get "unit";
	private _label = _rec get "label";
	private _hop = _rec getOrDefault ["hop", createHashMap];
	diag_log text format ["[BCOMBAT_TEST] INFO test_moving_start %1: result=%2 jump=%3 off=%4 log=%5", _label, _hop getOrDefault ["result", "none"], (_rec getOrDefault ["jump", 0]) toFixed 2, (_rec getOrDefault ["off", 0]) toFixed 2, [_u] call _notes];
	["acted" in _rec && { "takeover" in _hop } && { (_hop get "runAt") < 0 }, format ["%1: it comes while he is being stopped", _label]] call BCT_assertTrue;
	[_hop getOrDefault ["result", ""], _rec get "why", format ["%1: the hop ends for that reason", _label]] call BCT_assertEqual;
	[(_rec getOrDefault ["jump", 0]) <= 0.5, format ["%1: no jump back onto his old way (%2 m)", _label, (_rec getOrDefault ["jump", 0]) toFixed 2]] call BCT_assertTrue;
	[_u] call bcombat_fnc_task_clear;
	[{ !([_u] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
	sleep 0.1;
	[isNil { _u getVariable "bcombat_hop_ai_state" } && { ["MOVE", "TARGET", "AUTOTARGET"] findIf { !(_u checkAIFeature _x) } < 0 }, format ["%1: nothing stays locked", _label]] call BCT_assertTrue;
} forEach _cut;
deleteVehicle ((_cut select 4) getOrDefault ["wall", objNull]);
private _ordered = _cut select 1;
[(_ordered get "unit") distance2D (_ordered getOrDefault ["to", [0, 0, 0]]) < 27, format ["M5: the new order is carried out (%1 m left of 30)", ((_ordered get "unit") distance2D (_ordered getOrDefault ["to", [0, 0, 0]])) toFixed 1]] call BCT_assertTrue;
[(_cut select 2 get "unit") checkAIFeature "PATH", "M5: the mission's PATH lock is still there"] call BCT_assertFalse;

// ============================================================================
// M6: who is refused
// ============================================================================
private _u6 = _asked get "unit";
private _veto = [{ false }, []];
[_u6] call BCT_msRun;
[_askedDown get "unit"] call BCT_msRun;
[[{ [_u6, true] call BCT_msSteady }, 20, 0.02] call BCT_waitUntil, "M6 a steady run"] call BCT_assertTrue;
[_u6] call BCT_msFree;
// The answer of the whole way to a start, given up at the last moment: "launch veto" says that he would have been taken over.
private _answer = {
	params ["_bearing", ["_dist", 6]];
	private _dir = ([0, 0, 0] getDir velocity _u6) + _bearing;
	private _goal = (getPosATL _u6) vectorAdd [_dist * sin _dir, _dist * cos _dir, 0];
	_goal set [2, 0];
	[_goal] call _answerAt
};
private _answerAt = {
	params ["_goal"];
	private _out = "";
	isNil {
		private _plan = [_u6, _goal, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe;
		_out = _plan get "why";
		if (_out == "") then { _out = ([_u6, _plan, [], [], [], _veto] call bcombat_fnc_hop_start) get "result"; };
	};
	_out
};
private _settled = { sleep 0.05; [{ [_u6, true] call BCT_msSteady }, 20, 0.02] call BCT_waitUntil; };
[[135] call _answer, "launch veto", "M6 fixture: nothing in the way"] call BCT_assertEqual;
sleep 0.05;
[[90.5] call _answer, "launch veto", "M6 cover square to his motion"] call BCT_assertEqual;
sleep 0.05;
[[-90.5] call _answer, "launch veto", "M6 cover square to his motion, on the left"] call BCT_assertEqual;
sleep 0.05;
{ [[_x] call _answer, "no room to blend", format ["M6 cover at %1 degrees", _x]] call BCT_assertEqual; } forEach [70, 85, -85];

// Asked by the dry run alone, without the cover move's word for it, he is refused as before.
private _plain = (getPosATL _u6) vectorAdd [0, -6, 0];
_plain set [2, 0];
[([_u6, _plain] call bcombat_fnc_hop_probe) get "why", "no room to blend", "M6 a hop that is not the first of a run to cover"] call BCT_assertEqual;

// One soldier a frame.
isNil {
	private _plan = [_u6, _plain, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe;
	private _one = ([_u6, _plan, [], [], [], _veto] call bcombat_fnc_hop_start) get "result";
	private _two = ([_u6, _plan, [], [], [], _veto] call bcombat_fnc_hop_start) get "result";
	[[_one, _two], ["launch veto", "next frame"], "M6 the ground is checked once a frame"] call BCT_assertEqual;
};
sleep 0.05;

// The ground. The obstacle is placed for where he will stand two frames on.
private _fwd = { [sin getDir _u6, cos getDir _u6, 0] };
private _here = getPosATL _u6;
private _side = [cos getDir _u6, -(sin getDir _u6), 0];
private _wall = createVehicle ["Land_CncWall4_F", (_base vectorAdd [-20, 0, 0]), [], 0, "CAN_COLLIDE"];
private _mate = [west, (_base vectorAdd [-20, 15, 0])] call BCT_spawnUnit;
_cleanup append [_wall, _mate];
_mate disableAI "ALL";
_wall setDir getDir _u6;
_wall setPosATL (_here vectorAdd ((call _fwd) vectorMultiply 1.9) vectorAdd (_side vectorMultiply 1.0));
private _goal = _here vectorAdd ((call _fwd) vectorMultiply -4.2) vectorAdd (_side vectorMultiply 4.2);
_goal set [2, 0];
sleep 0.03;
private _shut = [_goal] call _answerAt;
_wall setPosATL (_base vectorAdd [-20, 0, 0]);
[_shut, "stop not clear", "M6 a wall where he would slide"] call BCT_assertEqual;

call _settled;
_here = getPosATL _u6;
_goal = _here vectorAdd ((call _fwd) vectorMultiply -4.2) vectorAdd (_side vectorMultiply 4.2);
_goal set [2, 0];
private _stands = _here vectorAdd ((call _fwd) vectorMultiply 2);
private _beyond = _goal vectorAdd ((vectorNormalized (_goal vectorDiff _stands)) vectorMultiply 1.15);
_mate setPosATL _beyond;
sleep 0.03;
private _past = [_goal] call _answerAt;
_mate setPosATL (_base vectorAdd [-20, 15, 0]);
[_past, "not clear past the spot", "M6 a squadmate behind the spot"] call BCT_assertEqual;

private _near = [];
isNil { _near = [_u6, AGLToASL ((getPosATL _u6) vectorAdd ((call _fwd) vectorMultiply 1.8)), true, []] call bcombat_fnc_hop_stop_ground; };
[_near select 0, "stop too near", "M6 a stop that would end at the spot"] call BCT_assertEqual;

// What a mission or his own state forbids. Each is taken back in the same frame.
{
	_x params ["_label", "_do", "_undo", "_expected"];
	call _settled;
	private _out = "";
	private _behind = (getPosATL _u6) vectorAdd ((call _fwd) vectorMultiply -6);
	_behind set [2, 0];
	isNil {
		call _do;
		_out = [_behind] call _answerAt;
		call _undo;
	};
	[_out, _expected, format ["M6 %1", _label]] call BCT_assertEqual;
} forEach [
	["a mission's speed cap", { _u6 forceSpeed 2; }, { _u6 forceSpeed -1; }, "speed cap"],
	["a mission's DOWN", { _u6 setUnitPos "DOWN"; }, { _u6 setUnitPos "AUTO"; }, "mission stance"],
	["his pistol in his hands", { _u6 selectWeapon handgunWeapon _u6; }, { _u6 selectWeapon primaryWeapon _u6; }, "no room to blend"],
	["the part switched off", { bcombat_hop_takeover = false; }, { bcombat_hop_takeover = true; }, "no room to blend"],
	["the dev feature off", { bcombat_dev_body = false; }, { bcombat_dev_body = true; }, "no room to blend"]
];

// Upright at the tactical pace, which every run passes through in its first moments. The cap that holds him there is
// taken off for the question, since it would refuse him by itself.
call _settled;
_u6 forceSpeed 3;
private _slow = "never at that pace";
[{ (toLowerANSI animationState _u6) find "percmtac" >= 0 && { vectorMagnitude velocity _u6 >= bcombat_hop_moving_speed } }, 10, 0.02] call BCT_waitUntil;
isNil {
	private _behind = (getPosATL _u6) vectorAdd ((call _fwd) vectorMultiply -6);
	_behind set [2, 0];
	_u6 forceSpeed -1;
	if ((toLowerANSI animationState _u6) find "percmtac" >= 0) then { _slow = [_behind] call _answerAt; };
};
[_slow, "no room to blend", "M6 the tactical pace"] call BCT_assertEqual;

// Without a leader. The leader of the group dies and Arma has not named the next one.
call _settled;
private _chief = [west, (_base vectorAdd [-20, 30, 0])] call BCT_spawnUnit;
_cleanup pushBack _chief;
[_u6] joinSilent group _chief;
(group _chief) selectLeader _chief;
private _headless = "";
isNil {
	private _behind = (getPosATL _u6) vectorAdd ((call _fwd) vectorMultiply -6);
	_behind set [2, 0];
	_chief setDamage 1;
	if (!alive leader _u6 && { vectorMagnitude velocity _u6 >= bcombat_hop_moving_speed }) then { _headless = [_behind] call _answerAt; };
};
[_headless, "no room to blend", format ["M6 a squad whose leader has just died (leader alive=%1)", alive leader _u6]] call BCT_assertEqual;

// On his way down to prone, with the pace still in him.
private _down = _askedDown get "unit";
[{ [_down, true] call BCT_msSteady }, 20, 0.02] call BCT_waitUntil;
_down playMoveNow "AmovPpneMstpSrasWrflDnon";
private _seen = 0;
private _wanted = 0;
private _until = time + 2;
while { time < _until } do {
	if ((toLowerANSI animationState _down) find "ppne" >= 0 && { vectorMagnitude velocity _down >= bcombat_hop_moving_speed }) then {
		_seen = _seen + 1;
		if ([_down, (getPosASL _down) vectorAdd [0, -6, 0]] call bcombat_fnc_hop_takeover_wanted) then { _wanted = _wanted + 1; };
	};
	sleep 0.01;
};
[_seen > 0 && { _wanted == 0 }, format ["M6 going down to prone (%1 moments, wanted in %2)", _seen, _wanted]] call BCT_assertTrue;

[_cleanup] call BCT_cleanup;
BCT_msBatch = nil;
bcombat_dev_body = _savedDev;
bcombat_allowed_sides = _savedSides;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
