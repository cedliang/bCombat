// The driven step (lib/step.sqf): one short walk played by script that ends at a mark. Each soldier holds cover on bCombat's own
// STOP. The step asks for Driven Movement alone. The corner routine is off here, so nothing else drives them.
//   T1: Steps of 0.4 to 2 m, kneeling and standing, in every direction: he ends at the mark, faces the way asked for, took
//       no less time than the walk's animation needs, and nothing of his was switched off.
//   T2: Refused before the first stride, and nothing changed: under each mission lock, a mission's stance, an order, captive,
//       wounded legs, a pistol in hand, Driven Movement off, a mark too far or where he stands, a wall or a man on the way.
//   T3: A lock or an order in the middle of a stride ends it: he stands within a second and a half, less than a metre further
//       on. So does a mission that puts him somewhere else, plays an animation on him or sends him on by a moveTo, and the
//       animation and the moveTo go on.
//       So does a man who comes into the rest of his way. One who stands a step beside it does not.
//   T4: What a mission locks in the middle of a stride stays locked: MOVE alone, and everything.
//   T5: The caller's own stop, death and deletion in the middle of a stride. No handler is left when the last step is over.

private _savedRoutine = bcombat_corner_routine;
private _savedDriven = bcombat_allow_driven_movement;
private _savedDetail = bcombat_degradation_distance;
bcombat_corner_routine = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

private _all = [];
private _base = [5400, 3300, 0];
private _spawn = {
	params ["_offset", ["_pose", "Middle"]];
	private _pos = _base vectorAdd _offset;
	private _u = [west, _pos] call BCT_spawnUnit;
	_u allowFleeing 0;
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_u setPosATL _pos;
	_u setDir 0;
	_u setUnitPosWeak _pose;
	_u setVariable ["bcombat_stance", _pose];
	_u setVariable ["BCT_pose", _pose];
	doStop _u;
	_all pushBack _u;
	_u
};

// [label, pose, mark right and ahead, facing]
private _walks = [
	["0.4 m to the right", "Middle", [0.4, 0], 0], ["0.65 m to the left", "Middle", [-0.65, 0], 0], ["1 m back", "Middle", [0, -1], 0],
	["1.2 m ahead", "Middle", [0, 1.2], 0], ["1.1 m aside and back, turning", "Middle", [0.8, -0.7], 40], ["2 m aslant", "Middle", [-1.6, 1.2], 330],
	["0.65 m to the right, standing", "Up", [0.65, 0], 0], ["1.5 m to the left, standing", "Up", [-1.5, 0], 0]
];
private _steppers = [];
{ _steppers pushBack ([[10 * _forEachIndex, 0, 0], _x select 1] call _spawn); } forEach _walks;
private _locked = [[0, 40, 0]] call _spawn;
private _broken = ["PATH", "FORMATION", "order", "captive", "stop", "dead", "deleted", "pose", "MOVE", "moved", "animation", "stance", "sent", "man", "beside"] apply { [_x, [[10 * count _all, 80, 0]] call _spawn] };
private _walkIn = [[0, 60, 0]] call _spawn;
private _besideHim = [[10, 60, 0]] call _spawn;
private _other = [[1.1, 40, 0]] call _spawn;
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _all;
{ [_x, _x, getPosATL _x, [], time + 300, time + 300] call BCT_fakeCoverHold; } forEach _all;
private _ready = [{ _all findIf { currentCommand _x != "STOP" || { ([_x] call bcombat_fnc_step_pose) != (_x getVariable "BCT_pose") } } < 0 }, 14] call BCT_waitUntil;
[_ready, format ["every soldier rests under his STOP (%1)", _all apply { [currentCommand _x, animationState _x] }]] call BCT_assertTrue;

// --- T1 ---
private _records = [];
isNil {
	{
		_x params ["", "", "_mark", "_facing"];
		private _u = _steppers select _forEachIndex;
		_records pushBack ([_u, (getPosASL _u) vectorAdd (_mark + [0]), _facing] call bcombat_fnc_step_start);
	} forEach _walks;
};
[count bcombat_steps, count _walks, "T1 every step runs"] call BCT_assertEqual;
[{ _records findIf { (_x get "result") == "" } < 0 }, 8] call BCT_waitUntil;
{
	(_walks select _forEachIndex) params ["_label", "", "_mark", "_facing"];
	private _u = _x get "unit";
	private _took = (_x getOrDefault ["end", -1]) - (_x get "start");
	private _least = (vectorMagnitude (_mark + [0])) / ((_x get "plan") getOrDefault ["speed", 1]) - 0.35;
	private _state = format ["%1: %2 after %3 s, error %4, facing %5", _label, _x get "result", _took, _x get "error", _x get "faced"];
	diag_log text ("[BCT_STEP] " + _state);
	[_x get "result", "arrived", "T1 " + _state] call BCT_assertEqual;
	// Of 768 walks 13 went to the mark in two goes, and the last of those ended 0.31 m off.
	[(_x getOrDefault ["error", 9]) <= 0.35, "T1 at the mark. " + _state] call BCT_assertTrue;
	[abs ([_x get "faced", _facing] call bcombat_fnc_step_angle) <= 3, "T1 faces the way asked for. " + _state] call BCT_assertTrue;
	[_took >= _least, format ["T1 no faster than the walk (%1 s at the least). %2", _least, _state]] call BCT_assertTrue;
	[_u checkAIFeature "MOVE" && { !([_u] call bcombat_fnc_step_active) }, "T1 the step is over. " + _state] call BCT_assertTrue;
} forEach _records;
[bcombat_step_pfh, -1, "T1 no handler is left"] call BCT_assertEqual;

// --- T2 ---
private _from = getPosASL _locked;
private _why = {
	params [["_mark", [-0.8, 0, 0]], ["_boxes", true]];
	([_locked, _from vectorAdd _mark, -1, createHashMapFromArray [["boxes", _boxes]]] call bcombat_fnc_step_start) get "result"
};
isNil {
	// The way to his left is free: every refusal below is its own. The step itself is ended before its first frame.
	[call _why, "", "T2 fixture: the way to the left is free"] call BCT_assertEqual;
	[_locked, "test"] call bcombat_fnc_step_stop;
	{
		_x params ["_label", "_lock", "_free", "_expected"];
		_locked call _lock;
		private _got = call _why;
		[_got in (flatten [_expected]), format ["T2 %1: refused as '%2', expected '%3'", _label, _got, _expected]] call BCT_assertTrue;
		[!([_locked] call bcombat_fnc_step_active), "T2 no step runs: " + _label] call BCT_assertTrue;
		_locked call _free;
	} forEach [
		["PATH locked", { _this disableAI "PATH" }, { _this enableAI "PATH" }, "PATH lock"],
		["MOVE locked", { _this disableAI "MOVE" }, { _this enableAI "MOVE" }, "MOVE lock"],
		["ANIM locked", { _this disableAI "ANIM" }, { _this enableAI "ANIM" }, "ANIM lock"],
		["captive", { _this setCaptive true }, { _this setCaptive false }, "captive"],
		["speed 0", { _this forceSpeed 0 }, { _this forceSpeed -1 }, "speed lock"],
		["garrisoned", { _this setVariable ["bcombat_garrisoned", true] }, { _this setVariable ["bcombat_garrisoned", nil] }, "garrisoned"],
		["a mission's stance", { _this setUnitPos "UP" }, { _this setUnitPos "AUTO"; _this setUnitPosWeak "Middle" }, "mission stance"],
		["wounded legs", { _this setHitPointDamage ["HitLegs", 0.6] }, { _this setDamage 0 }, ["wounded", "cannot move"]],
		["tied to something", { _this attachTo [_other] }, { detach _this }, "attached"],
		["a pistol in hand", { _this selectWeapon (handgunWeapon _this) }, { _this selectWeapon (primaryWeapon _this) }, "weapon"]
	];
	bcombat_allow_driven_movement = false;
	private _got = call _why;
	bcombat_allow_driven_movement = _savedDriven;
	[_got, "switched off", "T2 with Driven Movement off no step starts"] call BCT_assertEqual;
	[[[-4, 0, 0]] call _why, "too far", "T2 a mark 4 m away"] call BCT_assertEqual;
	[[[0.02, 0, 0]] call _why, "there", "T2 a mark where he stands"] call BCT_assertEqual;
	[[[0.8, 0, 0]] call _why, "man", "T2 a man on the way"] call BCT_assertEqual;
	[_locked checkAIFeature "MOVE" && { (getPosASL _locked) distance2D _from < 0.01 }, "T2 nothing changed"] call BCT_assertTrue;
};
private _wall = createVehicle ["Land_CncWall1_F", ASLToATL (_from vectorAdd [-0.9, 0, 0]), [], 0, "CAN_COLLIDE"];
_wall setDir 90;
_wall setPosATL ((ASLToATL _from) vectorAdd [-0.9, 0, 0]);
sleep 0.2;
{
	private _got = [[-1.8, 0, 0], _x] call _why;
	[_got in ["box", "solid"], format ["T2 a wall on the way, footprints %1: refused as '%2'", _x, _got]] call BCT_assertTrue;
} forEach [true, false];
_all pushBack _wall;

// --- T3 to T5 ---
private _runs = [];
isNil {
	{
		_x params ["_case", "_u"];
		_runs pushBack [_case, _u, [_u, (getPosASL _u) vectorAdd [2, 0, 0], 0] call bcombat_fnc_step_start];
	} forEach _broken;
};
[_runs findIf { ((_x select 2) get "result") != "" } < 0, format ["T3 fixture: every step runs (%1)", _runs apply { [_x select 0, (_x select 2) get "result"] }]] call BCT_assertTrue;
// In the middle of the stride: the animation shows and he has moved.
private _walking = [{ _runs findIf { (_x select 2) get "jumps" < 2 } < 0 }, 4, 0.02] call BCT_waitUntil;
[_walking, "T3 fixture: every soldier walks"] call BCT_assertTrue;
private _at = [];
isNil {
	{
		_x params ["_case", "_u"];
		_at pushBack getPosASL _u;
		[_u checkAIFeature "MOVE", "T3 nothing of his is off in the stride: " + _case] call BCT_assertTrue;
		switch (_case) do {
			case "PATH": { _u disableAI "PATH"; };
			// No lock of a mission on his walking: he goes on.
			case "FORMATION": { _u disableAI "FSM"; };
			case "order": { _u doMove (_u getRelPos [30, 0]); };
			case "captive": { _u setCaptive true; };
			case "stop": { [_u, "caller"] call bcombat_fnc_step_stop; };
			case "dead": { _u setDamage 1; };
			case "deleted": { deleteVehicle _u; };
			case "pose": { _u disableAI "ALL"; };
			case "MOVE": { _u disableAI "MOVE"; };
			case "stance": { _u setUnitPos "UP"; };
			case "sent": { _u moveTo (_u getRelPos [30, 0]); };
			case "moved": { _u setPosASL ((getPosASL _u) vectorAdd [0, 12, 0]); };
			case "animation": { _u switchMove "Acts_CivilTalking_1"; };
			// Each at the mark, 1.6 m and more ahead: one in the way, one 0.8 m to its side.
			case "man": { _walkIn setPosASL (((_runs select _forEachIndex) select 2) get "mark"); };
			case "beside": { _besideHim setPosASL ((((_runs select _forEachIndex) select 2) get "mark") vectorAdd [0, 0.8, 0]); };
		};
	} forEach _runs;
};
sleep 0.12;
private _expected = createHashMapFromArray [
	["PATH", ["PATH lock"]], ["order", ["order MOVE"]], ["captive", ["captive"]], ["stop", ["caller"]], ["dead", ["dead"]], ["deleted", ["deleted"]], ["pose", ["PATH lock", "ANIM lock"]],
	["MOVE", ["MOVE lock"]], ["moved", ["moved"]], ["animation", ["animation"]],
	["stance", ["mission stance"]], ["sent", ["sent"]]
];
{
	_x params ["_case", "_u", "_step"];
	if (_case in ["FORMATION", "man", "beside"]) then { continue };
	private _got = _step get "result";
	[_got in (_expected get _case), format ["T3 %1 ends the stride: '%2'", _case, _got]] call BCT_assertTrue;
	if (_case in ["PATH", "order", "captive", "stop"]) then {
		[_u checkAIFeature "MOVE", "T3 MOVE is on: " + _case] call BCT_assertTrue;
	};
	if (_case in ["pose", "MOVE"]) then { [_u checkAIFeature "MOVE", false, "T4 MOVE is the mission's: " + _case] call BCT_assertEqual; };
} forEach _runs;
sleep 1.5;
{
	_x params ["_case", "_u", "_step"];
	if (_case == "animation") then {
		[(toLowerANSI (animationState _u)) find "acts_" == 0, format ["T3 the mission's animation goes on (%1)", animationState _u]] call BCT_assertTrue;
	};
	if (_case == "stance") then { [stance _u, "STAND", "T3 he has taken the mission's stance"] call BCT_assertEqual; };
	if (_case == "moved") then {
		private _on = (getPosASL _u) distance2D ((_at select _forEachIndex) vectorAdd [0, 12, 0]);
		[_on < 1 && { ([_u] call bcombat_fnc_step_pose) == "Middle" }, format ["T3 he stands %1 m from where the mission put him (%2)", _on, animationState _u]] call BCT_assertTrue;
	};
	if (_case in ["PATH", "stop", "MOVE"]) then {
		private _on = (getPosASL _u) distance2D (_at select _forEachIndex);
		diag_log text format ["[BCT_STEP] %1: went on for %2 m, %3", _case, _on, animationState _u];
		[_on < 1 && { ([_u] call bcombat_fnc_step_pose) == "Middle" }, format ["T3 %1: he stands %2 m further on (%3)", _case, _on, animationState _u]] call BCT_assertTrue;
	};
	// The walk is not left running on a man the mission has taken over. Captives are not walked on.
	if (_case in ["captive", "pose"]) then {
		[(toLowerANSI (animationState _u)) find "mwlk" < 0, format ["T3 %1: the walk is over (%2)", _case, animationState _u]] call BCT_assertTrue;
	};
	if (_case == "man") then {
		private _on = (getPosASL _u) distance2D (_at select _forEachIndex);
		private _gap = _u distance2D _walkIn;
		diag_log text format ["[BCT_STEP] man: %1 after %2 jumps, %3 m on, %4 m before him, %5", _step get "result", _step get "jumps", _on, _gap, animationState _u];
		[_step get "result", "man in the way", "T3 a man in the rest of his way ends the stride"] call BCT_assertEqual;
		[_on < 1 && { _gap > 0.6 } && { ([_u] call bcombat_fnc_step_pose) == "Middle" }, format ["T3 he stands %1 m on, %2 m before the man (%3)", _on, _gap, animationState _u]] call BCT_assertTrue;
	};
	if (_case == "beside") then {
		[{ (_step get "result") != "" }, 4] call BCT_waitUntil;
		[_step get "result", "arrived", "T3 a man beside the way ends nothing"] call BCT_assertEqual;
	};
	if (_case == "FORMATION") then {
		[{ (_step get "result") != "" }, 4] call BCT_waitUntil;
		[_step get "result", "arrived", "T3 a lock that has nothing to do with walking ends nothing"] call BCT_assertEqual;
	};
} forEach _runs;
private _posed = (_broken select 7) select 1;
_posed enableAI "ANIM";
sleep 3;
{
	private _case = _x;
	private _index = _runs findIf { _x select 0 == _case };
	private _u = (_runs select _index) select 1;
	private _on = (getPosASL _u) distance2D (_at select _index);
	if (_case == "sent") then {
		[_on > 3, format ["T3 the mission's moveTo is carried out (%1 m on, %2)", _on, currentCommand _u]] call BCT_assertTrue;
	} else {
		[_on < 1, format ["T3 %1: he does not walk the rest of the way by himself (%2 m on, %3)", _case, _on, animationState _u]] call BCT_assertTrue;
	};
} forEach ["stop", "sent"];
{ [_x checkAIFeature "MOVE", false, "T4 MOVE stays off until the mission gives it back"] call BCT_assertEqual; } forEach [_posed, (_broken select 8) select 1];
[bcombat_steps isEqualTo [] && { bcombat_step_pfh == -1 }, "T5 no step and no handler is left"] call BCT_assertTrue;

[_all select { !isNull _x }] call BCT_cleanup;
bcombat_corner_routine = _savedRoutine;
bcombat_allow_driven_movement = _savedDriven;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
