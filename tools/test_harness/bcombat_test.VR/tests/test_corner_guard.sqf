// The corner routine (lib/corner.sqf): a man whose fire is held because he is hidden gets it back when an
// enemy he knows of has a line to him, wherever the routine has him just then. Each soldier holds cover near the corner of a house as in
// test_corner, the enemy he hides from along its far face. A second one comes to the open ground behind him.
//   G1: On his way back from a turn, on his way to the corner, on his way out and while he sits there: his fire is his own within
//       a quarter of a second, and he fires at the second enemy. When that one is gone it is held again.
//   G2: The second is a vehicle, a car or a tank: the same. Behind a wall it changes nothing. Nobody goes to a corner for a vehicle.
//   G3: The second is a man 6 or 9 m away, too near for a corner to be of use against him. Those of G1 are 11 m away.
//   G4: In no frame of all this is his fire held for longer than that while an enemy he can place has a line to him.
//   G5: An enemy beyond the reach of his weapon is nobody to go to a corner for, but still somebody who sees him.

private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_grenades];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;

// [label, side, the states in which the second enemy comes, what he is, where in the lane's frame]
private _cases = [
	["back", 1, ["back", "fix"], "", [8, -9]], ["backLeft", -1, ["back", "fix"], "", [5, -9]],
	["seat", 1, ["seat"], "", [8, -9]], ["seatLeft", -1, ["seat"], "", [5, -9]],
	["out", 1, ["out"], "", [8, -9]], ["hidden", -1, ["hold"], "", [8, -9]],
	["near", 1, ["hold"], "", [3, -6]],
	["car", 1, ["hold"], "O_G_Offroad_01_armed_F", [4, -7]], ["carBack", -1, ["back", "fix"], "O_G_Offroad_01_armed_F", [4, -7]],
	["tank", -1, ["hold"], "O_MBT_02_cannon_F", [4, -7]], ["behind", 1, ["hold"], "O_G_Offroad_01_armed_F", [-3, 14]],
	["only", 1, ["ask"], "O_G_Offroad_01_armed_F", [2, 30]]
];
private _lanes = [_cases apply { [_x select 0, "corner", _x select 1] }, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{
	_x set ["case", _cases select _forEachIndex];
	_x set ["held", 0];
	_all append ([_x get "u", _x get "e"] + (_x get "things"));
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_x get "u"];
} forEach _lanes;
private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, "every soldier kneels under his STOP"] call BCT_assertTrue;
// The second enemies wait far off, where nobody knows of them.
{
	private _lane = _x;
	(_x get "case") params ["", "", "", "_class", "_place"];
	private _far = [4200 + 20 * _forEachIndex, 3000, 0];
	private _second = objNull;
	if (_class == "") then {
		_second = [east, _far] call BCT_spawnUnit;
	} else {
		_second = createVehicle [_class, _far, [], 0, "NONE"];
		createVehicleCrew _second;
		{ _x allowDamage false; _x disableAI "ALL"; _all pushBack _x; } forEach (crew _second);
	};
	_second allowDamage false;
	(group _second) setCombatMode "BLUE";
	if (_class == "") then { _second disableAI "ALL"; };
	_second setVariable ["BCT_lane", _lane];
	_second addEventHandler ["HitPart", {
		(_this select 0) params ["_target", "_shooter"];
		private _lane = _target getVariable "BCT_lane";
		if (_shooter == (_lane get "u") && { !("struck" in _lane) }) then { _lane set ["struck", time]; };
	}];
	_x set ["second", _second];
	_all pushBack _second;
} forEach _lanes;
private _only = _lanes select (_lanes findIf { (_x get "label") == "only" });
sleep 1;
BCT_cornerCome = {
	params ["_lane"];
	private _second = _lane get "second";
	private _at = [_lane get "origin", _lane get "mirror"] + ((_lane get "case") select 4) call BCT_cornerAt;
	// The lane is 20 m wide, and a wall stands 11 m behind him: a vehicle stands across.
	_second setDir (if (_second isKindOf "CAManBase") then { _at getDir (_lane get "u") } else { 90 });
	_second setPosASL (_at vectorAdd [0, 0, 0.05]);
	(_lane get "u") reveal [_second, 4];
	_lane set ["cameAt", time];
	_lane set ["cameIn", [_lane get "u"] call bcombat_fnc_corner_state];
	_lane set ["wasDown", [_lane get "u"] call bcombat_fnc_corner_down];
};
isNil {
	(_only get "e") setPosASL [4200, 2900, 5];
	{ [_x] call BCT_cornerHold; } forEach _lanes;
	(_only get "u") forgetTarget (_only get "e");
	[_only] call BCT_cornerCome;
};

private _eye = [{
	params ["_lanes"];
	{
		private _lane = _x;
		private _u = _x get "u";
		private _r = _x get "record";
		if (isNil "_r" || { "result" in _r }) then { continue };
		private _state = _r get "state";
		private _down = [_u] call bcombat_fnc_corner_down;
		if (!("cameAt" in _x) && { _state in ((_x get "case") select 2) } && { _down } && { time - (_x getOrDefault ["downAt", time]) > 0.05 }
			&& { _state != "hold" || { (_r get "turns") >= 1 && { time - (_r get "backAt") > 0.4 } } }) then { [_x] call BCT_cornerCome; };
		// He knows the tank's place as from a squadmate who sees it. By its noise alone he places it some 9 m wrong.
		if ("cameAt" in _x && { !("goneAt" in _x) } && { (_x get "label") == "tank" }) then { _u reveal [_x get "second", 4]; };
		if (!_down) then { _x deleteAt "downAt"; } else { if !("downAt" in _x) then { _x set ["downAt", time]; }; };
		if ("cameAt" in _x && { !("freeAt" in _x) } && { !_down }) then { _x set ["freeAt", time]; _x set ["freeIn", _state]; };
		if ("goneAt" in _x && { !("againAt" in _x) } && { _down }) then { _x set ["againAt", time]; };
		private _against = (_r get "against") param [0, objNull];
		if (!isNull _against && { !(_against isKindOf "CAManBase") }) then { _x set ["atVehicle", true]; };
		// The longest his fire was held at a stretch while somebody he can place had a line to him.
		if (_down && { [_r, _u] call bcombat_fnc_corner_in_view }) then {
			if !("seenAt" in _x) then { _x set ["seenAt", time]; };
			_x set ["held", (_x get "held") max (time - (_x get "seenAt"))];
		} else { _x deleteAt "seenAt"; };
	} forEach _lanes;
}, 0, _lanes] call CBA_fnc_addPerFrameHandler;

private _others = _lanes - [_only];
[{ _others findIf { !("cameAt" in _x) } < 0 }, 25, 0.05] call BCT_waitUntil;
[_others select { !("cameAt" in _x) } apply { _x get "label" }, [], "fixture: every second enemy has come"] call BCT_assertEqual;
private _line = {
	params ["_lane"];
	private _after = { params ["_key"]; if (_key in _lane && { "cameAt" in _lane }) then { ((_lane get _key) - (_lane get "cameAt")) toFixed 2 } else { "never" } };
	format ["came in '%1', his fire his own after %2 s in '%3', struck him after %4 s, held in view for %5 s at most. %6", _lane getOrDefault ["cameIn", ""],
		["freeAt"] call _after, _lane getOrDefault ["freeIn", ""], ["struck"] call _after, (_lane get "held") toFixed 2, [_lane] call BCT_cornerState]
};
private _named = { private _names = _this; _lanes select { (_x get "label") in _names } };
private _targets = ["back", "backLeft", "seat", "seatLeft", "out", "hidden", "near", "car", "carBack"] call _named;
[{ _targets findIf { !("struck" in _x) } < 0 }, 12, 0.05] call BCT_waitUntil;
// The tank goes. He has not fired at it with his rifle and still sits there.
private _tank = (["tank"] call _named) select 0;
[{ ((_tank get "record") get "state") == "hold" }, 6, 0.02] call BCT_waitUntil;
private _open = !([_tank get "u"] call bcombat_fnc_corner_down);
isNil { { deleteVehicle _x; } forEach (crew (_tank get "second") + [_tank get "second"]); _tank set ["goneAt", time]; };
[{ "againAt" in _tank }, 3, 0.02] call BCT_waitUntil;
[_eye] call CBA_fnc_removePerFrameHandler;
{ diag_log text ("[BCT_CORNER] guard: " + ([_x] call _line)); } forEach _lanes;

{
	private _free = (_x getOrDefault ["freeAt", 1e6]) - (_x get "cameAt");
	[_free <= 0.25, "G1-G3 " + (_x get "label") + ": his fire is his own at once. " + ([_x] call _line)] call BCT_assertTrue;
} forEach (_targets + [_tank]);
{ [(_x get "held") <= 0.25, "G4 " + (_x get "label") + ": never held in view. " + ([_x] call _line)] call BCT_assertTrue; } forEach _lanes;
// Whom he fires at is for Arma to say, and he has to turn round for it first.
[{ "struck" in _x } count _targets >= 3, "G1 he may fire at the second enemy, and some do. " + str (_targets apply { [_x] call _line })] call BCT_assertTrue;
[_open && { "againAt" in _tank } && { (_tank get "againAt") - (_tank get "goneAt") <= 0.25 }, format ["G1 held again when that one is gone (%1 before, after %2 s). %3", _open, (_tank getOrDefault ["againAt", 1e6]) - (_tank get "goneAt"), [_tank] call _line]] call BCT_assertTrue;
private _behind = (["behind"] call _named) select 0;
[(_behind getOrDefault ["freeIn", "fire"]) == "fire", "G2 a car behind the house changes nothing. " + ([_behind] call _line)] call BCT_assertTrue;
[_lanes select { "atVehicle" in _x } apply { _x get "label" }, [], "G2 no turn is about a vehicle"] call BCT_assertEqual;
[((_only get "record") get "seats") == 0 && { [_only get "u", [_only get "second"], 1, true] call bcombat_fnc_corner_threats isNotEqualTo [] }, "G2 nobody goes to a corner for a vehicle, though he can place it. " + ([_only] call _line)] call BCT_assertTrue;
private _range = bcombat_fnc_weapon_max_range;
private _far = (["back"] call _named) select 0;
private _asked = {
	private _u = _far get "u";
	private _second = _far get "second";
	[[_u, [_second]] call bcombat_fnc_corner_threats, [_u, [_second], 1, true] call bcombat_fnc_corner_threats, [_u, getPosASL _u] call bcombat_fnc_corner_viewers]
		apply { (_x findIf { (_x select 0) == _second }) >= 0 }
};
isNil {
	(_far get "u") reveal [_far get "second", 4];
	private _within = call _asked;
	bcombat_fnc_weapon_max_range = { 5 };
	private _beyond = call _asked;
	bcombat_fnc_weapon_max_range = _range;
	[[_within, _beyond], [[true, true, true], [false, true, true]], "G5 to go for, to place, who sees him: within reach and beyond it"] call BCT_assertEqual;
};
[_all select { !isNull _x }] call BCT_cleanup;
_saved params ["_detail", "_initiative", "_grenades"];
bcombat_degradation_distance = _detail;
bcombat_allow_initiative = _initiative;
bcombat_allow_grenades = _grenades;
bcombat_player_positions_until = -1;
