// What a mission, a player or a setting may take back from the corner routine at any time (lib/corner.sqf). Each soldier
// holds cover near the corner of a house as in test_corner, and something happens to him in a state of the routine.
//   P1: Seated and hidden: a COVER lock, another behaviour, a mission's stance, a leader who is a player, a waypoint whose area ends
//       elsewhere, hold fire, a TARGET lock, Allow Cover off. The routine is over within two frames, his fire is his own and his kneel is
//       given back. The mission's stance stays, and nothing of bCombat's comes up from beneath it when the mission lets it go.
//   P2: Out and told to hold his fire he goes home, and then it is over.
//   P3: Never seated: under a mission's speed limit, under a hold without a leader, with a mission's stance that is spelled as bCombat's own.
//   P4: The end of the hold ends the routine in every state: while it finds nobody to look for a corner against, and on a walk to the corner
//       that something keeps from its end.
//   P5: A moveTo that comes while he kneels down to go is carried out.
//   P6: Under a SUPPRESSION lock Arma's ATTACK is not taken off him.
//   P7: Hidden he may fire at once at what a mission has him target that is no enemy, when an enemy he knows of looks over a low wall at
//       him, and when he sits past the edge. He lays down no suppressive fire into the wall.
//   P8: A walk to the corner that fails gives his kneel back.
//   P9: With Initiative in Lulls or Driven Movement off a hold begins without the routine, and nothing of it runs. One of them switched off
//       later ends it in any state.

private _names = ["bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_driven_movement", "bcombat_allow_grenades", "bcombat_allow_halt_cover", "bcombat_allow_cover", "bcombat_fnc_is_player_led", "bcombat_fnc_step_turn", "bcombat_fnc_suppress"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;

private _stance = { _this setUnitPos "UP"; };
private _green = { _this setUnitCombatMode "GREEN"; };
private _area = {
	private _wp = (group _this) addWaypoint [_this getRelPos [60, 180], 0];
	_wp setWaypointType "HOLD";
	_wp setWaypointCompletionRadius 5;
	(group _this) setCurrentWaypoint _wp;
};
private _thing = {
	private _lane = _this getVariable "BCT_lane";
	private _thing = createVehicle ["TargetP_Inf_F", ASLToATL ([_lane get "origin", _lane get "mirror", 3, -9] call BCT_cornerAt), [], 0, "CAN_COLLIDE"];
	(_lane get "things") pushBack _thing;
	_this reveal [_thing, 4];
	_this doTarget _thing;
};
// He looks over a wall that reaches a kneeling man's chest, a metre in front of the soldier's face.
private _flank = {
	private _lane = _this getVariable "BCT_lane";
	private _at = [_lane get "origin", _lane get "mirror", 7, -9] call BCT_cornerAt;
	private _man = [east, ASLToATL _at] call BCT_spawnUnit;
	_man allowDamage false;
	_man disableAI "ALL";
	(group _man) setCombatMode "BLUE";
	_man setUnitPos "UP";
	private _from = getPosASL _this;
	private _wall = createVehicle ["Land_VR_CoverObject_01_kneelLow_F", ASLToATL _from, [], 0, "CAN_COLLIDE"];
	_wall setDir (_this getDir _at);
	private _place = _from vectorAdd ((vectorNormalized (_at vectorDiff _from)) vectorMultiply 1.2);
	(boundingBoxReal _wall) params ["_low", "_high"];
	_place set [2, (getTerrainHeightASL _place) + 0.95 - (_high select 2)];
	_wall setPosWorld _place;
	_wall enableSimulationGlobal false;
	_man setPosASL _at;
	(_lane get "things") append [_man, _wall];
	_this reveal [_man, 4];
	_lane set ["flank", _man];
};
// [label, side, mode, seconds of the hold, before it, states in which it happens, what, how the routine ends]
private _cases = [
	["cover", 1, "YELLOW", 40, {}, ["hold"], { _this disableAI "COVER"; }, "COVER lock"],
	["aware", -1, "YELLOW", 40, {}, ["hold"], { _this disableAI "AUTOCOMBAT"; (group _this) setBehaviour "AWARE"; }, "not in combat"],
	["stance", 1, "YELLOW", 40, {}, ["hold"], _stance, "mission stance"],
	["led", -1, "YELLOW", 40, {}, ["hold"], { _this setVariable ["BCT_led", true]; }, "player led"],
	["area", 1, "YELLOW", 40, {}, ["hold"], _area, "out of bounds"],
	["green", -1, "YELLOW", 40, {}, ["hold"], _green, "hold fire"],
	["target", 1, "YELLOW", 40, {}, ["hold"], { _this disableAI "TARGET"; }, "target lock"],
	["greenOut", 1, "YELLOW", 40, {}, ["fire"], _green, "hold fire"],
	["speed", 1, "YELLOW", 14, { _this forceSpeed 0.5; }, [], {}, ""],
	["leaderless", -1, "YELLOW", 14, {}, ["ask"], { ((_this getVariable "bcombat_owner") get "cover") set ["lock", "test"]; }, ""],
	["tag", 1, "YELLOW", 14, { _this setUnitPos "DOWN"; _this setVariable ["bcombat_stance", "Down"]; }, [], {}, ""],
	["nobody", -1, "YELLOW", 8, { ((_this getVariable "BCT_lane") get "e") setCaptive true; }, [], {}, "hold at its cap"],
	["contested", 1, "YELLOW", 9, { _this setVariable ["BCT_turned", true]; }, [], {}, "hold at its cap"],
	["sent", -1, "YELLOW", 40, {}, ["wait"], { _this moveTo (_this getRelPos [25, 180]); }, "sent"],
	["red", 1, "RED", 40, { _this disableAI "SUPPRESSION"; }, [], {}, "-"],
	["told", 1, "YELLOW", 40, {}, ["hold"], _thing, "-"],
	["flank", 1, "YELLOW", 40, {}, ["hold"], _flank, "-"],
	["past", -1, "YELLOW", 40, {}, ["hold"], { private _lane = _this getVariable "BCT_lane"; _this setPosASL ([_lane get "origin", -1, 0.25, -1.3] call BCT_cornerAt); }, "-"],
	["burst", 1, "YELLOW", 40, {}, ["hold"], {}, "-"],
	["pushed", -1, "YELLOW", 40, {}, ["seat"], { private _lane = _this getVariable "BCT_lane"; _this setPosASL ([_lane get "origin", -1, -2.4, -1.9] call BCT_cornerAt); }, "-"],
	["switch", -1, "YELLOW", 60, {}, ["last"], {}, "switched off"]
];
private _lanes = [_cases apply { [_x select 0, "corner", _x select 1, _x select 2, _x select 3] }, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _of = { private _name = _this; _lanes select (_lanes findIf { (_x get "label") == _name }) };
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, "every soldier kneels under his STOP"] call BCT_assertTrue;

BCT_permissionReal = [bcombat_fnc_is_player_led, bcombat_fnc_step_turn];
bcombat_fnc_is_player_led = { params [["_unit", objNull]]; _unit getVariable ["BCT_led", false] || { _this call (BCT_permissionReal select 0) } };
// Something turns him away in every frame of his turn.
bcombat_fnc_step_turn = {
	params ["_unit", "", "_want"];
	if (_unit getVariable ["BCT_turned", false]) then { _unit setVectorDir [sin (_want + 90), cos (_want + 90), 0]; };
	_this call (BCT_permissionReal select 1)
};
isNil {
	{
		private _u = _x get "u";
		// The kneel he is found with is the test's. From here on it is the routine's.
		_u setUnitPosWeak "AUTO";
		_u setVariable ["bcombat_stance", nil];
		_u call ((_cases select _forEachIndex) select 4);
		[_x] call BCT_cornerHold;
	} forEach _lanes;
};

private _eye = [{
	params ["_args"];
	_args params ["_lanes", "_cases"];
	{
		(_cases select _forEachIndex) params ["_label", "", "", "", "", "_states", "_act"];
		private _u = _x get "u";
		private _r = _x get "record";
		private _state = [_u] call bcombat_fnc_corner_state;
		if (!("acted" in _x) && { _state in _states } && { _state != "hold" || { [_u] call bcombat_fnc_corner_down && { time - (_r get "backAt") > 0.5 } } }) then {
			// Nothing else happens to a man at rest.
			if (_state == "hold") then { _r set ["turnAt", time + 60]; };
			_x set ["acted", time];
			_x set ["from", getPosASL _u];
			_u call _act;
			continue;
		};
		if ("result" in _r && { !("over" in _x) }) then {
			_x set ["over", time];
			_x set ["then", [unitPos _u, _u getVariable ["bcombat_stance", "none"], [_u] call bcombat_fnc_corner_down, [_u] call bcombat_fnc_step_active, _u distance2D ((_r get "offer") getOrDefault ["anchor", [0, 0, 0]]), [_u] call bcombat_fnc_suppression_is_active]];
		};
		// What lies beneath the mission's stance, before anybody else has a say in it.
		if (_label == "stance" && { "over" in _x } && { !("under" in _x) }) then {
			private _under = [toUpperANSI (unitPos _u)];
			_u setUnitPos "AUTO";
			_under pushBack toUpperANSI (unitPos _u);
			_u setUnitPos "UP";
			_x set ["under", _under];
		};
		if ("acted" in _x) then {
			_x set ["far", (_x getOrDefault ["far", 0]) max (_u distance2D (_x get "from"))];
			if (!("free" in _x) && { !([_u] call bcombat_fnc_corner_down) }) then { _x set ["free", time - (_x get "acted")]; };
			if (!("given" in _x) && { (_u getVariable ["bcombat_stance", ""]) != "Middle" }) then { _x set ["given", time - (_x get "acted")]; };
		};
	} forEach _lanes;
}, 0, [_lanes, _cases]] call CBA_fnc_addPerFrameHandler;

private _show = {
	params ["_lane"];
	format ["%1 (acted %2 s after the hold began, over %3 s after that, then %4)", [_lane] call BCT_cornerState, ((_lane getOrDefault ["acted", -1]) - (_lane get "heldAt")) toFixed 1,
		((_lane getOrDefault ["over", 1e6]) - (_lane getOrDefault ["acted", 0])) toFixed 2, _lane getOrDefault ["then", []]]
};

// --- P7: the question put to him while he sits there ---
private _burst = "burst" call _of;
[{ "acted" in _burst }, 15, 0.02] call BCT_waitUntil;
BCT_permissionBursts = 0;
private _asked = [];
isNil {
	private _u = _burst get "u";
	private _tell = [bcombat_allow_suppressive_fire, bcombat_allow_fire_back, bcombat_suppressive_fire_distance, _u skill "general"];
	bcombat_fnc_suppress = { BCT_permissionBursts = BCT_permissionBursts + 1; false };
	bcombat_allow_suppressive_fire = true;
	bcombat_allow_fire_back = true;
	bcombat_suppressive_fire_distance = [5, 400];
	_u setSkill ["general", 1];
	private _ask = {
		_u setVariable ["bcombat_return_fire_checktime", -100];
		_u setVariable ["bcombat_suppression_level", 40];
		[_u, _burst get "e", false, 40, 0, 0] call bcombat_fnc_react_return_fire;
		BCT_permissionBursts
	};
	_asked = [[_u] call bcombat_fnc_corner_down, call _ask];
	(_burst get "record") set ["down", false];
	_asked pushBack (call _ask);
	_u setVariable ["bcombat_suppression_level", 0];
	bcombat_allow_suppressive_fire = _tell select 0;
	bcombat_allow_fire_back = _tell select 1;
	bcombat_suppressive_fire_distance = _tell select 2;
	bcombat_fnc_suppress = (_saved select 8) select 1;
};
[{ _lanes findIf {
	private _states = (_cases select (_lanes find _x)) select 5;
	_states isNotEqualTo [] && { _states isNotEqualTo ["last"] } && { !("acted" in _x) || { time - (_x get "acted") < 6 } }
} < 0 && { time > ((_lanes select 0) get "heldAt") + 15 } }, 32, 0.1] call BCT_waitUntil;
private _switch = "switch" call _of;
[{ [_switch get "u"] call bcombat_fnc_corner_seated }, 8, 0.02] call BCT_waitUntil;
isNil {
	_switch set ["acted", time];
	_switch set ["from", getPosASL (_switch get "u")];
	bcombat_allow_cover = false;
};
sleep 0.3;
[_eye] call CBA_fnc_removePerFrameHandler;
bcombat_allow_cover = (_saved select 5) select 1;
{ diag_log text ("[BCT_CORNER] permission: " + ([_x] call _show)); } forEach _lanes;

// --- P1, P2 ---
{
	(_cases select _forEachIndex) params ["_label", "", "", "", "", "_states", "", "_result"];
	private _text = [_x] call _show;
	if (_states isNotEqualTo []) then { ["acted" in _x, "fixture, it came in its moment: " + _text] call BCT_assertTrue; };
	if (_result != "" && { _result != "-" }) then { [(_x get "record") getOrDefault ["result", "goes on"], _result, "P1, P2, P4, P5 how it ended: " + _text] call BCT_assertEqual; };
	if (_result != "" && { _states in [["hold"], ["last"]] } && { _result != "-" }) then {
		[(_x getOrDefault ["over", 1e6]) - (_x getOrDefault ["acted", 0]) <= 0.25, "P1 over at once: " + _text] call BCT_assertTrue;
		(_x getOrDefault ["then", ["", "", true, true, 9]]) params ["", "_tag", "_down", "_step", "", ["_pressed", false]];
		// Under suppression his stance is that module's next.
		if (_pressed) then { _tag = "none"; };
		[[_tag, _down, _step], ["none", false, false], "P1 kneel, fire and step are given back: " + _text] call BCT_assertEqual;
	};
} forEach _lanes;
[("stance" call _of) getOrDefault ["under", []], ["UP", "AUTO"], "P1 the mission's stance stays, and nothing lies beneath it"] call BCT_assertEqual;
private _out = "greenOut" call _of;
[((_out getOrDefault ["then", ["", "", true, true, 9]]) select 4) < 0.5, "P2 he went home first: " + ([_out] call _show)] call BCT_assertTrue;

// --- P3 ---
{
	private _lane = _x call _of;
	[(_lane get "record") get "seats", 0, "P3 he is not seated: " + ([_lane] call _show)] call BCT_assertEqual;
} forEach ["speed", "leaderless", "tag"];
[abs ((getForcedSpeed (("speed" call _of) get "u")) - 0.5) < 0.01, "P3 the speed limit stands"] call BCT_assertTrue;
private _low = ("tag" call _of) get "u";
_under = [unitPos _low, _low getVariable ["bcombat_stance", "none"]];
_low setUnitPos "AUTO";
_under pushBack unitPos _low;
[toUpperANSI (_under select 0) == "DOWN" && { (_under select 1) != "Middle" } && { toUpperANSI (_under select 2) != "MIDDLE" }, format ["P3 the mission's stance stays, and no kneel comes up from beneath it (%1)", _under]] call BCT_assertTrue;

// --- P4 ---
{
	private _lane = _x call _of;
	private _at = (_lane getOrDefault ["over", 1e6]) - (_lane get "heldAt") - (_lane get "seconds");
	[abs _at < 0.5, format ["P4 it ended %1 s after the hold's end: %2", _at, [_lane] call _show]] call BCT_assertTrue;
} forEach ["nobody", "contested"];

// --- P5 ---
[(("sent" call _of) getOrDefault ["far", 0]) > 4, "P5 the moveTo is carried out: " + (["sent" call _of] call _show)] call BCT_assertTrue;

// --- P6 ---
private _red = "red" call _of;
[(_red get "record") getOrDefault ["pulses", 0], 0, "P6 no pulse under a SUPPRESSION lock: " + ([_red] call _show)] call BCT_assertEqual;

// --- P7 ---
{
	private _lane = _x call _of;
	[(_lane getOrDefault ["free", 1e6]) <= 0.35, format ["P7 %1: his fire is his own after %2 s: %3", _x, _lane getOrDefault ["free", -1], [_lane] call _show]] call BCT_assertTrue;
} forEach ["told", "flank", "past"];
[_asked, [true, 0, 1], "P7 no suppressive fire while his own is held, and some when it is not"] call BCT_assertEqual;

// --- P8 ---
private _pushed = "pushed" call _of;
[(_pushed getOrDefault ["given", 1e6]) <= 0.5, format ["P8 his kneel is given back after %1 s: %2", _pushed getOrDefault ["given", -1], [_pushed] call _show]] call BCT_assertTrue;

// --- P9 ---
{
	missionNamespace setVariable [_x, false];
	private _got = [];
	isNil {
		{ [_x get "u", "test"] call bcombat_fnc_corner_release; } forEach _lanes;
		[_burst] call BCT_cornerHold;
		_got = [isNil { (_burst get "u") getVariable "bcombat_corner" }, bcombat_corner_pfh, count bcombat_corners];
	};
	[_got, [true, -1, 0], "P9 no routine and no frame handler without " + _x] call BCT_assertEqual;
	missionNamespace setVariable [_x, true];
	private _on = createHashMap;
	isNil {
		[_burst] call BCT_cornerHold;
		_on = (_burst get "u") getVariable ["bcombat_corner", createHashMap];
	};
	[count _on > 0 && { bcombat_corner_pfh >= 0 }, "P9 fixture, there is one with it"] call BCT_assertTrue;
	missionNamespace setVariable [_x, false];
	sleep 0.3;
	[_on getOrDefault ["result", "goes on"], "switched off", "P9 it ends with " + _x] call BCT_assertEqual;
	missionNamespace setVariable [_x, true];
} forEach ["bcombat_allow_initiative", "bcombat_allow_driven_movement"];

private _all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
[_all select { !isNull _x }] call BCT_cleanup;
{ _x params ["_name", "_value"]; missionNamespace setVariable [_name, _value]; } forEach _saved;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_permissionReal", "BCT_permissionBursts"];
bcombat_player_positions_until = -1;
