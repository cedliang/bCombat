// The corner routine (lib/corner.sqf), behind the dev feature Body: when he goes to a corner and comes out of it, and when he
// does not. test_corner has the turns themselves.
//   M1: With the dev feature off nothing of this happens: no record, no lock, no command. The same with it on and Driven
//       Movement off. Driven Movement switched off in the middle of a turn ends the routine at once, and his fire is his own.
//   M2: 60 m off, where Arma looks for a man again only now and then, and after a sighting of his own a moment before: he comes
//       out when it is about to look, and the first turn brings a round.
//   M3: He goes to the corner only to come out of it. Suppressed, or where the corner would open him to a second enemy he knows
//       of, he stays where he is and nothing of his is touched. From 2 m along the face he goes. The end of a run to cover is
//       moved to the corner only with the switch for it, which is off.

// On the ground of test_corner: there is no other room left, and neither minds the other.
private _saved = [bcombat_dev_body, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_grenades, bcombat_allow_driven_movement];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
private _lanes = [];
private _all = [];

// --- M1 ---
private _make = {
	params ["_labels"];
	_lanes = [_labels, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
	_all = [];
	{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
	{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
	[{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
};
[[["off", "corner", 1, "YELLOW", 10], ["offLeft", "corner", -1, "YELLOW", 10]]] call _make;
{
	_x params ["_dev", "_driven", "_what"];
	bcombat_dev_body = _dev;
	bcombat_allow_driven_movement = _driven;
	isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
	private _touched = false;
	private _end = time + 6;
	while { time < _end } do {
		{
			private _u = _x get "u";
			if (!isNil { _u getVariable "bcombat_corner" } || { !isNil { _u getVariable "bcombat_step" } } || { ["MOVE", "FIREWEAPON"] findIf { !(_u checkAIFeature _x) } >= 0 }) then { _touched = true; };
		} forEach _lanes;
		sleep 0.02;
	};
	[!_touched, "M1 nothing happens with " + _what] call BCT_assertTrue;
} forEach [[false, true, "the dev feature off"], [true, false, "Driven Movement off"]];
[_all] call BCT_cleanup;

bcombat_allow_driven_movement = true;
[[["seat", "corner", 1, "YELLOW", 40], ["turnLeft", "corner", -1, "YELLOW", 40]]] call _make;
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
_lanes params ["_seat", "_turn"];
private _stepping = [{ [_seat get "u"] call bcombat_fnc_step_active }, 12, 0.01] call BCT_waitUntil;
bcombat_allow_driven_movement = false;
sleep 0.1;
private _ended = { params ["_lane"]; private _u = _lane get "u"; [(_lane get "record") getOrDefault ["result", ""], isNil { _u getVariable "bcombat_corner" }, [_u] call bcombat_fnc_step_active, [_u] call bcombat_fnc_corner_down, _u checkAIFeature "MOVE"] };
[_stepping, "M1 fixture: he is on his way to the corner"] call BCT_assertTrue;
{ [[_x] call _ended, ["switched off", true, false, false, true], "M1 Driven Movement switched off on the way: " + ([_x] call BCT_cornerState)] call BCT_assertEqual; } forEach _lanes;
sleep 1.5;
[vectorMagnitude velocity (_seat get "u") < 0.3, "M1 and he stands"] call BCT_assertTrue;
bcombat_allow_driven_movement = true;
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
private _out = [{ ([_turn get "u"] call bcombat_fnc_corner_state) in ["out", "fire"] }, 20, 0.01] call BCT_waitUntil;
bcombat_allow_driven_movement = false;
sleep 0.1;
[_out, "M1 fixture: he comes out"] call BCT_assertTrue;
[[_turn] call _ended, ["switched off", true, false, false, true], "M1 Driven Movement switched off during a turn: " + ([_turn] call BCT_cornerState)] call BCT_assertEqual;
bcombat_allow_driven_movement = true;
[_all] call BCT_cleanup;

// --- M2 ---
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
[count _shot >= 3, format ["M2 the first turn brings a round (%1)", _lanes apply { [_x] call BCT_cornerState }]] call BCT_assertTrue;
[{ (_x get "hidden") > 1 } count _lanes <= 1, "M2 no rounds while hidden, but for one leak"] call BCT_assertTrue;
[_all] call BCT_cleanup;

// --- M3 ---
// Whom Arma would have him fight is not the matter here: it is the lane's own enemy.
private _enemies = bcombat_fnc_corner_enemies;
bcombat_fnc_corner_enemies = { [((_this select 0) getVariable "BCT_lane") get "e"] };
_lanes = [["pinned", "corner", 1], ["pinnedLeft", "corner", -1], ["opens", "corner", 1, "YELLOW", 70], ["opensLeft", "corner", -1, "YELLOW", 70], ["along", "corner", 1], ["alongLeft", "corner", -1]];
_lanes = [_lanes, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
_all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
private _seconds = [];
{
	private _lane = _x;
	private _u = _x get "u";
	private _place = { [_lane get "origin", _lane get "mirror", _this select 0, _this select 1] call BCT_cornerAt };
	if ("opens" in (_x get "label")) then {
		// Hidden from where he kneels, in view from the corner. The screen of the lane stands at 10 m.
		private _second = [east, ASLToATL ([9, 18] call _place)] call BCT_spawnUnit;
		_second allowDamage false;
		_second disableAI "ALL";
		_second setPosASL ([9, 18] call _place);
		_u reveal [_second, 4];
		_seconds pushBack [_u, _second];
		_all pushBack _second;
	};
	if ("along" in (_x get "label")) then { _u setPosASL ([-2.3, -1.7] call _place); };
} forEach _lanes;
[{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
private _placed = createHashMapFromArray (_lanes apply { [_x get "label", getPosASL (_x get "u")] });
private _runs = [];
isNil {
	{ [_x] call BCT_cornerHold; } forEach _lanes;
	{
		private _lane = _x;
		private _cover = [_x get "origin", _x get "mirror", -2.8, -1.4] call BCT_cornerAt;
		private _args = [[ASLToAGL _cover, 0, 0, createHashMap], _x get "e", "direct"];
		private _ends = [false, true] apply {
			bcombat_corner_aim = _x;
			bcombat_corner_frame = -1;
			private _aimed = [_lane get "u", _args] call bcombat_fnc_corner_aim;
			([_lane get "origin", _lane get "mirror", (_aimed select 0) select 0] call BCT_cornerRel) select 0
		};
		bcombat_corner_aim = false;
		_runs pushBack _ends;
	} forEach (_lanes select { "along" in (_x get "label") });
};
[_runs findIf { _x params ["_off", "_on"]; abs (_off + 2.8) > 0.05 || { _on < -0.8 } || { _on > 0 } } < 0,
	format ["M3 the end of a run is moved to the corner only with the switch (%1 m along the face)", _runs]] call BCT_assertTrue;
private _touchedOf = createHashMap;
_end = time + 9;
while { time < _end } do {
	isNil {
		{
			private _u = _x get "u";
			private _name = _x get "label";
			if ("pinned" in _name) then { _u setSuppression 1; };
			if !("along" in _name) then {
				if ([_u] call bcombat_fnc_corner_seated || { !(_u checkAIFeature "FIREWEAPON") } || { _u distance2D (_placed get _name) > 0.5 }) then { _touchedOf set [_name, true]; };
			};
		} forEach _lanes;
	};
	sleep 0.02;
};
{ diag_log text ("[BCT_CORNER] watch: " + ([_x] call BCT_cornerState)); } forEach _lanes;
[keys _touchedOf, [], "M3 he stays where he is and keeps leave to fire: " + str (_lanes apply { [_x] call BCT_cornerState })] call BCT_assertEqual;
{
	[((_x get "record") get "state") in ["watch", "ask"], "M3 he knows the corner and waits for his moment. " + ([_x] call BCT_cornerState)] call BCT_assertTrue;
} forEach (_lanes select { !("along" in (_x get "label")) });
{
	[((_x get "record") get "why") == "in view of another", "M3 the second enemy is the reason. " + ([_x] call BCT_cornerState)] call BCT_assertTrue;
} forEach (_lanes select { "opens" in (_x get "label") });
private _along = _lanes select { "along" in (_x get "label") };
[[{ _along findIf { ((_x get "record") get "turns") < 1 } < 0 }, 12] call BCT_waitUntil,
	"M3 from 2 m along the face he goes and takes a turn: " + str (_along apply { [_x] call BCT_cornerState })] call BCT_assertTrue;
// The second enemy is gone: nothing keeps him from it any more.
{ deleteVehicle (_x select 1); } forEach _seconds;
[[{ (_lanes select { "opens" in (_x get "label") }) findIf { ((_x get "record") get "seats") == 0 } < 0 }, 15] call BCT_waitUntil,
	"M3 without the second enemy he goes. " + str (_lanes apply { [_x] call BCT_cornerState })] call BCT_assertTrue;
// Another comes into sight of the corner: he may fire from where he is.
isNil { {
	private _lane = (_x select 0) getVariable "BCT_lane";
	private _at = [_lane get "origin", _lane get "mirror", 9, 16] call BCT_cornerAt;
	private _second = [east, ASLToATL _at] call BCT_spawnUnit;
	_second allowDamage false;
	_second disableAI "ALL";
	_second setPosASL _at;
	(_x select 0) reveal [_second, 4];
	_all pushBack _second;
} forEach _seconds; };
private _free = createHashMap;
[{ { if ([_x select 0] call bcombat_fnc_corner_state == "hold" && { !([_x select 0] call bcombat_fnc_corner_down) }) then { _free set [str (_x select 0), true]; }; } forEach _seconds; count _free == count _seconds }, 12, 0.02] call BCT_waitUntil;
[count _free, count _seconds, "M3 seated, and in view of another, he may fire. " + str (_lanes apply { [_x] call BCT_cornerState })] call BCT_assertEqual;
bcombat_fnc_corner_enemies = _enemies;
[_all select { !isNull _x }] call BCT_cleanup;

_saved params ["_dev", "_detail", "_initiative", "_grenades", "_driven"];
bcombat_dev_body = _dev;
bcombat_degradation_distance = _detail;
bcombat_allow_initiative = _initiative;
bcombat_allow_grenades = _grenades;
bcombat_allow_driven_movement = _driven;
bcombat_player_positions_until = -1;
