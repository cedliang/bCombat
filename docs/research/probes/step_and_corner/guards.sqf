// What a driven step must read for itself, what follows it, and which soldiers it must refuse. One soldier a lane.
//   raw <lock>     the stride is played at a soldier under that lock, for a second, with nothing asked: does he move?
//   tool <lock>    the same soldier and SCT_step_start to a mark 0.8 m to his left: what does the tool answer?
//   mid <event>    a step of 1.5 m to his left, and half a second after the order: a lock, an order, a stop
//   after <state>  a step of 1 m to his left out of that state, then ten seconds of his own: does anything pull him back?
//   arms <weapon>  the stride played at a soldier with that weapon, and the tool's answer
//   into <thing>   the stride played for three seconds towards a thing whose face is 0.8 m to his left: does it stop him?
//                  And the tool's answer to a mark 1.5 m to his left, behind that face
// Records:
//   G <n> kind case stance rep | command before | result or - | moved m, of it after the hand-back m, first movement after it s | animations seen | weapon at the end, the tool's error m, s to rest after the event
call compile preprocessFileLineNumbers "sc_tool.sqf";
if (isNil "SC_reps") then { SC_reps = 3; };
if (isNil "SC_kinds") then { SC_kinds = ["raw", "tool", "mid", "after", "arms", "into"]; };
private _cases = createHashMapFromArray [
	["raw", ["none", "ANIM", "MOVE", "PATH", "speed0", "captive", "limp", "careless", "all"]],
	["tool", ["none", "ANIM", "MOVE", "PATH", "speed0", "captive", "limp", "careless", "stance", "moving"]],
	["mid", ["none", "stop", "PATH", "ANIM", "captive", "move", "follow", "dead"]],
	["after", ["stop", "follower", "followerFree", "followerStop", "moved", "hold", "leader"]],
	["arms", ["rifle", "mg", "at", "marksman", "pistol", "launcher", "none", "binoculars"]],
	["into", ["nothing", "block", "container", "wall", "cncwall", "tin", "crate", "bags", "man"]]
];
private _cells = [];
{
	private _kind = _x;
	{
		private _case = _x;
		{ private _stance = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_kind, _case, _stance, _r]; }; } forEach ["kneel", "stand"];
	} forEach (_cases get _kind);
} forEach SC_kinds;
_cells = _cells select { ((_x select 3) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL guards cells=%1 reps=%2", count _cells, SC_reps] call SC_log;

SC_strideOf = createHashMapFromArray [["kneel", "AmovPknlMwlkSrasWrflDl"], ["stand", "AmovPercMwlkSrasWrflDl"]];

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_kind", "_case", "_stance", "_rep"];
	private _class = "B_Soldier_F";
	if (_kind == "arms") then { _class = ["B_Soldier_F", "B_soldier_AR_F", "B_soldier_LAT_F", "B_soldier_M_F"] select ((["rifle", "mg", "at", "marksman"] find _case) max 0); if (_case == "launcher") then { _class = "B_soldier_LAT_F"; }; };
	private _u = [_at, 0, _stance, "BLUE", _class] call SC_soldier;
	SC_units pushBack _u;
	private _rec = createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["anims", []], ["command", "?"], ["result", "-"], ["settle", 1]];
	if (_kind == "after") then {
		switch (_case) do {
			// A second man of a squad whose leader stands ten metres ahead: he keeps his place in the formation.
			// "followerFree": the leader is not held by a stop either, and the word to keep his place is given twice.
			case "follower"; case "followerFree"; case "followerStop": {
				private _lead = [_at vectorAdd [0, 10, 0], 0, _stance] call SC_soldier;
				SC_units pushBack _lead;
				if (_case == "followerFree") then { _lead doFollow _lead; _rec set ["followAgain", true]; };
				[_u] joinSilent (group _lead);
				(group _lead) selectLeader _lead;
				_rec set ["follow", true];
				_rec set ["settle", 4];
				_rec set ["cmds", []];
			};
			// He has walked to where he was sent and stands there.
			case "moved": { _u doMove (_at vectorAdd [0, 6, 0]); _rec set ["settle", 3]; };
			// His squad holds at a waypoint.
			case "hold": { private _wp = (group _u) addWaypoint [_at, 0]; _wp setWaypointType "HOLD"; _u doFollow _u; _rec set ["settle", 3]; };
			// A leader whose squad has a waypoint it has reached.
			case "leader": { private _wp = (group _u) addWaypoint [_at, 0]; _wp setWaypointType "MOVE"; _u doFollow _u; _rec set ["settle", 3]; };
		};
	};
	if (_kind == "arms") then {
		switch (_case) do {
			case "pistol": { _u selectWeapon (handgunWeapon _u); _rec set ["stop", "?"]; };
			case "launcher": { _u removeWeapon (primaryWeapon _u); _u selectWeapon (secondaryWeapon _u); _rec set ["stop", "?"]; };
			case "none": { removeAllWeapons _u; _rec set ["stop", "?"]; };
			case "binoculars": { _u addWeapon "Binocular"; _u selectWeapon "Binocular"; _rec set ["stop", "?"]; };
		};
	};
	if (_kind == "into") then {
		// The thing's near face 0.8 m to his left: he faces north, so it lies to the west.
		private _class = ["", "Land_VR_Block_05_F", "Land_Cargo20_grey_F", "Land_Wall_IndCnc_4_F", "Land_CncWall4_F", "Land_Wall_Tin_4", "CargoNet_01_box_F", "Land_BagFence_Long_F", ""]
			select (["nothing", "block", "container", "wall", "cncwall", "tin", "crate", "bags", "man"] find _case);
		if (_class != "") then {
			private _t = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
			// Long things are turned so that their long face looks at him.
			_t setDir 90;
			_t setPosATL _at;
			(boundingBoxReal [_t, "Geometry"]) params ["_mn", "_mx"];
			// Turned by 90 degrees the thing's own y runs east to west: half its depth there is its reach towards him.
			private _half = ((_mx select 1) - (_mn select 1)) / 2;
			_t setPosATL (_at vectorAdd [-0.8 - _half, 0, 0]);
			SC_things pushBack _t;
		};
		if (_case == "man") then {
			private _other = [_at vectorAdd [-0.8, 0, 0], 0, _stance] call SC_soldier;
			SC_units pushBack _other;
		};
	};
	if (_case == "careless") then { (group _u) setBehaviourStrong "CARELESS"; _rec set ["stop", "?"]; };
	if (_case == "moving") then { _u doMove (_at vectorAdd [0, 40, 0]); _rec set ["stop", "?"]; };
	_rec
};

SC_guardLock = {
	params ["_u", "_case"];
	switch (_case) do {
		case "ANIM": { _u disableAI "ANIM"; };
		case "MOVE": { _u disableAI "MOVE"; };
		case "PATH": { _u disableAI "PATH"; };
		case "all": { _u disableAI "ALL"; };
		case "speed0": { _u forceSpeed 0; };
		case "captive": { _u setCaptive true; };
		case "limp": { _u setHitPointDamage ["hitLegs", 1]; };
		case "stance": { _u setUnitPos (["UP", "MIDDLE"] select ((unitPos _u) == "Up")); };
	};
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_kind", "_case", "_stance"];
	if (alive _u) then { (_rec get "anims") pushBackUnique (toLowerANSI (animationState _u)); };
	if (!isNil { _rec get "cmds" }) then { (_rec get "cmds") pushBackUnique (format ["%1:%2", _rec get "phase", ["none", currentCommand _u] select (currentCommand _u != "")]); };
	switch (_rec get "phase") do {
		case 0: {
			// The follower is told to keep his place once he is of the squad: told in the frame he joins, he stays stopped.
			if (_rec getOrDefault ["follow", false] && { time - (_rec get "born") > 1.5 }) then { _rec set ["follow", false]; _u doFollow (leader _u); _rec set ["since", time]; };
			if (_rec getOrDefault ["followAgain", false] && { time - (_rec get "born") > 3 }) then { _rec set ["followAgain", false]; [_u] doFollow (leader _u); _rec set ["since", time]; };
			// Settled: in his stance's stop where one is expected, and still, for the lane's time.
			private _still = vectorMagnitude velocity _u < 0.01 && { (_rec get "stop") == "?" || { toLowerANSI (animationState _u) == (_rec get "stop") } };
			if (_case == "moving") then { _still = time - (_rec get "born") > 3; _rec set ["since", time - 99]; };
			if (!_still) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 25) then { _rec set ["done", true]; _rec set ["result", "never settled in " + animationState _u]; };
			};
			if (time - (_rec get "since") < (_rec get "settle")) exitWith {};
			if (_case == "followerStop") then { doStop _u; };
			if (_kind in ["raw", "tool"]) then { [_u, _case] call SC_guardLock; };
			_rec set ["phase", 0.5];
			_rec set ["since", time];
		};
		case 0.5: {
			if (time - (_rec get "since") < 0.5) exitWith {};
			_rec set ["command", currentCommand _u];
			_rec set ["from", getPosASL _u];
			_rec set ["slot", (getPosASL _u) distance2D (formationPosition _u)];
			_rec set ["t0", time];
			_rec set ["anims", [toLowerANSI (animationState _u)]];
			private _left = (getDir _u) - 90;
			private _reach = [0.8, 1.5] select (_kind == "mid");
			if (_kind == "after") then { _reach = 1; };
			private _mark = (getPosASL _u) vectorAdd [_reach * sin _left, _reach * cos _left, 0];
			if (_kind == "arms") then { _rec set ["result", "tool: " + ([_u] call SCT_locked)]; };
			if (_kind == "into") then { _rec set ["result", "tool: " + (([_u, _mark vectorAdd [-0.7 * cos (getDir _u), 0.7 * sin (getDir _u), 0], getDir _u] call SCT_step_plan) get "why")]; };
			if (_kind in ["raw", "arms", "into"]) then {
				_rec set ["moveWas", _u checkAIFeature "MOVE"];
				_u disableAI "MOVE";
				_u playMoveNow (SC_strideOf get _stance);
				_rec set ["phase", 1];
			};
			if (_kind in ["tool", "mid", "after"]) then {
				_rec set ["step", [_u, _mark, getDir _u, createHashMapFromArray [["command", ["STOP", ""] select (_kind == "after" && { _case != "followerStop" } && { _case != "stop" })]]] call SCT_step_start];
				_rec set ["phase", 2];
			};
			_rec set ["mark", _mark];
		};
		// The stride for a second, then its stop.
		case 1: {
			if (time - (_rec get "t0") < ([1, 3] select (_kind == "into"))) exitWith {};
			_u playMoveNow (SCT_stops get _stance);
			_rec set ["phase", 3];
			_rec set ["freed", time + 1];
			_rec set ["freedAt", []];
		};
		case 2: {
			private _step = _rec get "step";
			if (_kind == "mid" && { isNil { _rec get "event" } } && { (_step get "orderAt") >= 0 } && { time - (_step get "orderAt") >= 0.5 }) then {
				_rec set ["event", time];
				switch (_case) do {
					case "stop": { [_u, "asked"] call SCT_step_stop; };
					case "PATH": { _u disableAI "PATH"; };
					case "ANIM": { _u disableAI "ANIM"; };
					case "captive": { _u setCaptive true; };
					case "move": { _u doMove ((getPosASL _u) vectorAdd [0, 30, 0]); };
					case "follow": { _u doFollow _u; };
					case "dead": { _u setDamage 1; };
				};
			};
			if ((_step get "result") == "") exitWith {};
			_rec set ["result", _step get "result"];
			_rec set ["error", _step getOrDefault ["error", -1]];
			if (!isNil { _rec get "event" }) then { _rec set ["toRest", time - (_rec get "event")]; };
			_rec set ["phase", 3];
			_rec set ["freed", time];
			_rec set ["freedAt", getPosASL _u];
		};
		// His own again: ten seconds for the lanes that ask what follows, three for the others.
		case 3: {
			if (time < (_rec get "freed")) exitWith {};
			if ((_rec get "freedAt") isEqualTo []) then { _rec set ["freedAt", getPosASL _u]; if (_rec getOrDefault ["moveWas", false]) then { _u enableAI "MOVE"; }; };
			if (isNil { _rec get "pulledAt" } && { ((getPosASL _u) distance2D (_rec get "freedAt")) > 0.05 }) then { _rec set ["pulledAt", time - (_rec get "freed")]; };
			if (time - (_rec get "freed") > ([3, 10] select (_kind == "after"))) then { _rec set ["done", true]; };
		};
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_kind", "_case", "_stance", "_rep"];
	private _from = _rec getOrDefault ["from", getPosASL _u];
	private _freedAt = _rec getOrDefault ["freedAt", []];
	if (_freedAt isEqualTo []) then { _freedAt = getPosASL _u; };
	["G %1 %2 %3 %4 %5 | %6 | %7 | %8 %9 %10 | %11 | %12 %13 %14", _rec get "n", _kind, _case, _stance, _rep, _rec get "command", _rec get "result",
		((getPosASL _u) distance2D _from) toFixed 3, ((getPosASL _u) distance2D _freedAt) toFixed 3, (_rec getOrDefault ["pulledAt", -1]) toFixed 2,
		(_rec get "anims") joinString ",", [currentWeapon _u, "none"] select (currentWeapon _u == ""), (_rec getOrDefault ["error", -1]) toFixed 3, (_rec getOrDefault ["toRest", -1]) toFixed 2] call SC_log;
	// A man of a squad: the orders he was seen under, and how far he stood from his place in the formation before the step and at the end.
	if (!isNil { _rec get "cmds" }) then {
		["F %1 %2 %3 | %4 | %5 %6", _rec get "n", _case, _stance, (_rec get "cmds") joinString ",", (_rec getOrDefault ["slot", -1]) toFixed 2, ((getPosASL _u) distance2D (formationPosition _u)) toFixed 2] call SC_log;
	};
};

[_cells, 96, 14, 12, _make, _tick, _report, 60, SC_origin] call SC_waves;
true
