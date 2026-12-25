// Whether a crouched, stopped soldier sets off on a short walk along his wall. The scene is that of the test fixture edge_fixture.sqf:
// he stands behind a concrete wall, knows of a passive enemy 75 m beyond it, and walks sideways to where he can see him.
//
// FO_params: [kind, lanes, [dx, dy], again]. "again" (raw) is what to do for a soldier who has not moved after 2 s: "" nothing,
// "moveTo" the same order again, "stop" doStop and the order again, "near" the order to a place 0.3 m further on, "away" a doMove
// to a place 25 m behind him. Kinds:
//   mod     bCombat decides and gives the walk itself (initiative_try), and gives it up after 4 s
//   raw     doStop, then the engine's moveTo alone to the place at [dx, dy] from him, the same in both arms
//   rawFar  raw, but the enemy is only created and never revealed
// A line per lane: seconds until he had gone 0.15 m and 0.5 m (-1: never in 20 s), when the plan was cleared; how far he is at 20 s
// from his start and from his goal; shots; lane; whether he was ordered again. Lanes slower than 1.5 s add a trace: a sample every quarter
// second, without those that repeat the last one.
FO_params params ["_kind", ["_lanesWanted", 60], ["_offset", [1.8, 0.03]], ["_again", ""]];
OD_again = _again;
private _isB = isClass (configFile >> "CfgPatches" >> "bcombat");
OD_isB = _isB;
if (_isB) then { bcombat_allowed_sides = [west]; bcombat_allow_initiative = false; bcombat_allow_halt_cover = false; };
OD_walks = [];
for "_k" from 0 to (_lanesWanted - 1) do {
	private _base = [400 + 460 * (_k % 16), 400 + 460 * floor (_k / 16), 0];
	private _at = _base vectorAdd [1.39, -2.45, 0];
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _at, [], 0, "CAN_COLLIDE"];
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _base vectorAdd [0, 75, 0], [], 0, "CAN_COLLIDE"];
	{ _x allowDamage false; _x allowFleeing 0; _x disableAI "PATH"; _x disableAI "AUTOCOMBAT"; (group _x) setBehaviour "COMBAT"; (group _x) setCombatMode "BLUE"; } forEach [_u, _e];
	_u setPosATL _at; _u setDir 0; _u setUnitPosWeak "Middle";
	if (_isB) then { _u setVariable ["bcombat_stance", "Middle"]; };
	_e setUnitPos "UP"; _e setDir 180;
	doStop _u;
	if (_isB) then { [group _u] call bcombat_fnc_group_halt_state; };
	private _lane = createHashMapFromArray [["u", _u], ["e", _e], ["base", _base], ["shots", 0], ["trace", []], ["next", 0]];
	_u setVariable ["OD_lane", _lane];
	_u addEventHandler ["Fired", { private _l = (_this select 0) getVariable "OD_lane"; _l set ["shots", (_l get "shots") + 1]; }];
	OD_walks pushBack _lane;
};
private _ready = {
	private _u = _x get "u";
	currentCommand _u == "STOP" && { animationState _u == "amovpknlmstpsraswrfldnon" } && { _kind == "rawFar" || { ((_u targetKnowledge (_x get "e")) select 2) >= 0 } }
};
private _until = time + 20;
waitUntil { sleep 0.25; time > _until || { ({ !(call _ready) } count OD_walks) == 0 } };
{ _x set ["ready", call _ready]; } forEach OD_walks;
{
	private _w = createVehicle ["Land_CncWall4_F", _x get "base", [], 0, "CAN_COLLIDE"];
	_w setDir 0; _w setPosATL (_x get "base");
	if (_kind == "mod") then {
		private _u = _x get "u";
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		private _at = getPosATL _u;
		isNil {
			bcombat_allow_halt_cover = true;
			[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
			[_u, _u, _at, []] call bcombat_fnc_cover_claim_move;
			[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
			[_u] call bcombat_fnc_cover_end_move;
			[_u, time + 4, time + 60, 4, _x get "e"] call bcombat_fnc_cover_hold_begin;
			[_u, _at, 30] call bcombat_fnc_cover_blacklist_add;
		};
	};
} forEach OD_walks;
sleep 3;
OD_sample = {
	params ["_lane"];
	private _u = _lane get "u";
	[((time - (_lane get "t")) toFixed 2), (_u distance2D (_lane get "start")) toFixed 2, animationState _u, currentCommand _u, (expectedDestination _u) select 1,
		unitReady _u, moveToCompleted _u, moveToFailed _u, getForcedSpeed _u, assignedTarget _u == (_lane get "e"),
		if (OD_isB) then { [_u] call bcombat_fnc_task_get_name } else { "" }]
};
OD_eh = addMissionEventHandler ["EachFrame", {
	{
		if !("times" in _x) then { continue };
		private _u = _x get "u";
		private _dt = time - (_x get "t");
		if (_dt > 20) then { if !("end" in _x) then { _x set ["end", getPosATL _u]; }; continue; };
		private _times = _x get "times";
		private _gone = _u distance2D (_x get "start");
		if (_gone >= 0.15 && { (_times select 0) < 0 }) then { _times set [0, _dt]; };
		if (_gone >= 0.5 && { (_times select 1) < 0 }) then { _times set [1, _dt]; };
		if (_dt > 0.2 && { (_times select 2) < 0 } && { (expectedDestination _u) select 1 == "DoNotPlan" }) then { _times set [2, _dt]; };
		if (OD_again != "" && { _dt > 2 } && { _gone < 0.15 } && { !("again" in _x) }) then {
			_x set ["again", _dt];
			switch (OD_again) do {
				case "moveTo": { _u moveTo (_x get "goal") };
				case "stop": { doStop _u; _u moveTo (_x get "goal"); };
				case "away": { _u doMove ((_x get "start") vectorAdd [0, -25, 0]) };
				case "near": { _u moveTo ((_x get "goal") vectorAdd [0.3, 0, 0]) };
			};
		};
		if (_dt >= (_x get "next")) then {
			_x set ["next", _dt + 0.25];
			private _sample = [_x] call OD_sample;
			private _trace = _x get "trace";
			if (_trace isEqualTo [] || { (_trace select -1 select [1, 20]) isNotEqualTo (_sample select [1, 20]) }) then { _trace pushBack _sample; };
		};
	} forEach OD_walks;
}];
{
	private _lane = _x;
	private _u = _lane get "u";
	private _e = _lane get "e";
	isNil {
		(group _u) setCombatMode "YELLOW"; _u setUnitCombatMode "YELLOW"; _u enableAI "PATH";
		private _result = "raw";
		_lane set ["t", time]; _lane set ["start", getPosATL _u];
		if (_kind == "mod") then {
			{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
			_u setVariable ["bcombat_initiative", nil]; _u setVariable ["bcombat_suppression_level", 0]; _u setVariable ["bcombat_disposition", 0.5];
			bcombat_allow_initiative = true;
			_result = [_u, _e, true] call bcombat_fnc_initiative_try;
			_lane set ["goal", (((_u getVariable ["bcombat_task", []]) param [3, []]) param [0, []])];
		} else {
			_lane set ["goal", (getPosATL _u) vectorAdd (_offset + [0])];
			_u moveTo (_lane get "goal");
		};
		_lane set ["result", _result];
		_lane set ["times", [-1, -1, -1]];
	};
	// One soldier a frame, as decisions come in play.
	uiSleep 0.01;
} forEach OD_walks;
sleep 22;
removeMissionEventHandler ["EachFrame", OD_eh];
{
	private _goal = _x get "goal";
	private _start = _x get "start";
	private _times = _x get "times";
	diag_log text format ["[OW] %1", [_kind, _x get "ready", _x get "result", if (_goal isEqualTo []) then { [] } else { ((_goal vectorDiff _start) select [0, 2]) apply { _x toFixed 2 } },
		_times apply { _x toFixed 2 }, ((_x get "end") distance2D _start) toFixed 2, if (_goal isEqualTo []) then { "" } else { ((_x get "end") distance2D _goal) toFixed 2 }, _x get "shots", _forEachIndex, "again" in _x]];
	if (((_times select 1) < 0 || { (_times select 1) > 1.5 }) && { (_x get "result") in ["raw", "shift"] }) then {
		private _lane = _forEachIndex;
		{ diag_log text format ["[OW LATE] %1 %2", _lane, _x]; } forEach (_x get "trace");
	};
} forEach OD_walks;
true
