// The corner routine (lib/corner.sqf) against another enemy than the one Arma gave him.
// Each soldier kneels behind a house. The enemy he was given stands beyond the house, so that no corner beside him looks at that
// one. A second stands along its far face, and a squadmate in the open has him in view.
//   E1: He finds the corner for the second enemy, remembers whom it is for, takes turns there and hits him, whoever Arma has him
//       fight: nobody, the first by his own doTarget, by a commandTarget, or by a leader other than himself. It is the
//       comparison of a blind holder that sends him.
//   E2: Placing the enemies and each look for a corner: one soldier a frame, and no look at a second enemy in the same direction.
//   E3: While he sees the enemy he was given he may not look at another.
//   E4: With bcombat_corner_ask_squad off he looks against the enemy he fights and stays where he is.
//   E5: The second enemy is dead: the corner is no longer his.
//   E6: An enemy whom nobody in his squad has had in view is not asked about, unless reports are let in.
//   E7: One he saw himself 40 or 70 s ago is asked about while a squadmate has him in view (bcombat_dev_body), and not without that.
//   E8: The score he brings to a blind holder's comparison leaves out his recovery where that comparison does (bcombat_dev_body).

private _saved = [bcombat_corner_ask_squad, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_grenades];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
private _cases = [["nobody", 1], ["nobody", -1], ["doTarget", 1], ["doTarget", -1], ["command", 1], ["command", -1], ["leader", 1], ["leader", -1], ["dead", 1]];
private _all = [];
private _build = {
	params ["_cases"];
	private _lanes = [_cases apply { [_x select 0, "corner", _x select 1, "YELLOW", 36] }, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
	{
		private _lane = _x;
		private _u = _x get "u";
		private _place = { [_lane get "origin", _lane get "mirror", _this select 0, _this select 1] call BCT_cornerAt };
		private _given = [east, ASLToATL ([-20, 40] call _place)] call BCT_spawnUnit;
		_given allowDamage false;
		{ _given disableAI _x; } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM"];
		(group _given) setCombatMode "BLUE";
		_given setPosASL ([-20, 40] call _place);
		private _mate = (group _u) createUnit ["B_Soldier_F", ASLToATL ([5, -3] call _place), [], 0, "NONE"];
		_mate setPosASL ([5, -3] call _place);
		_mate setDir 0;
		_mate allowDamage false;
		{ _mate disableAI _x; } forEach ["MOVE", "PATH", "COVER"];
		_mate setUnitCombatMode "BLUE";
		if ((_lane get "label") == "leader") then { (group _u) selectLeader _mate; };
		_x set ["given", _given];
		_x set ["mate", _mate];
		_all append [_u, _x get "e", _given, _mate];
		_all append (_x get "things");
	} forEach _lanes;
	{ { [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach [_x get "u", _x get "mate"]; } forEach _lanes;
	private _ready = [{ _lanes findIf {
		currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } || { ([_x get "mate", _x get "e"] call bcombat_fnc_blind_sight_age) < 0 }
	} < 0 }, 20] call BCT_waitUntil;
	[_ready, "fixture: he kneels under his STOP and a squadmate sees the second enemy"] call BCT_assertTrue;
	_lanes
};
private _start = {
	params ["_lanes"];
	isNil { {
		private _u = _x get "u";
		_u reveal [_x get "given", 4];
		[_x] call BCT_cornerHold;
		switch (_x get "label") do {
			case "doTarget"; case "off": { _u doTarget (_x get "given"); };
			case "command"; case "leader": { _u commandTarget (_x get "given"); };
		};
	} forEach _lanes; };
};
private _state = { params ["_lane"]; ([_lane] call BCT_cornerState) + format [", for the second %1, given %2", ((_lane get "record") get "for") == (_lane get "e"), assignedTarget (_lane get "u") == (_lane get "given")] };

// What each frame did, and who sent him.
BCT_cornerFrames = createHashMap;
BCT_cornerBy = [0, 0];
BCT_cornerAsked = [];
BCT_cornerLooks = createHashMap;
private _real = [bcombat_fnc_corner_offer, bcombat_fnc_corner_asks, bcombat_fnc_corner_go, bcombat_fnc_corner_blind_commit];
BCT_cornerReal = _real;
bcombat_fnc_corner_offer = {
	BCT_cornerFrames set [diag_frameNo, (BCT_cornerFrames getOrDefault [diag_frameNo, 0]) + 1];
	private _key = str (_this select 0);
	BCT_cornerLooks set [_key, (BCT_cornerLooks getOrDefault [_key, 0]) + 1];
	_this call (BCT_cornerReal select 0)
};
bcombat_fnc_corner_asks = {
	private _asks = _this call (BCT_cornerReal select 1);
	private _unit = _this select 0;
	if (_asks isNotEqualTo []) then { BCT_cornerAsked pushBack (_asks apply { _unit getDir (_x select 1) }); };
	if (count _asks > 1) then { BCT_cornerFrames set [diag_frameNo, (BCT_cornerFrames getOrDefault [diag_frameNo, 0]) + 1]; };
	_asks
};
bcombat_fnc_corner_go = { BCT_cornerBy set [0, (BCT_cornerBy select 0) + 1]; _this call (BCT_cornerReal select 2) };
bcombat_fnc_corner_blind_commit = { BCT_cornerBy set [1, (BCT_cornerBy select 1) + 1]; _this call (BCT_cornerReal select 3) };

private _lanes = [_cases] call _build;
[_lanes] call _start;
private _dead = _lanes select (_lanes findIf { (_x get "label") == "dead" });
[[{ ((_dead get "record") get "turns") >= 1 }, 25] call BCT_waitUntil, "E5 fixture: a turn first. " + ([_dead] call _state)] call BCT_assertTrue;
isNil {
	(_dead get "e") allowDamage true;
	(_dead get "e") setDamage 1;
	_dead set ["turnsThen", (_dead get "record") get "turns"];
};
[{ _lanes findIf { !("result" in (_x get "record")) } < 0 }, 45] call BCT_waitUntil;
{ diag_log text ("[BCT_CORNER] others: " + ([_x] call _state)); } forEach _lanes;
{
	private _r = _x get "record";
	private _text = "E1 " + ([_x] call _state);
	[(_r get "for") == (_x get "e"), "he remembers whom the corner is for. " + _text] call BCT_assertTrue;
	[(_r get "turns") >= 2, "he takes turns. " + _text] call BCT_assertTrue;
} forEach (_lanes - [_dead]);
// Now and then a man comes out twice and does not fire.
[{ (_x get "hits") >= 1 } count (_lanes - [_dead]) >= count _cases - 3, "E1 all but two at most hit him. " + str (_lanes apply { [_x] call _state })] call BCT_assertTrue;
[{ (_x get "hidden") > 1 } count _lanes <= 1, "E1 no rounds while hidden, but for one leak"] call BCT_assertTrue;
[BCT_cornerBy select 0 > 0 && { BCT_cornerBy select 0 == (BCT_cornerBy select 1) }, format ["E1 the comparison sends him (%1 times sent, %2 by it)", BCT_cornerBy select 0, BCT_cornerBy select 1]] call BCT_assertTrue;
[selectMax (values BCT_cornerFrames) <= 1, format ["E2 one a frame at most (%1)", selectMax (values BCT_cornerFrames)]] call BCT_assertTrue;
private _close = BCT_cornerAsked select {
	private _bearings = _x;
	private _least = 999;
	{ private _a = _x; private _i = _forEachIndex; { if (_forEachIndex > _i) then { _least = _least min abs ([_a, _x] call bcombat_fnc_step_angle); }; } forEach _bearings; } forEach _bearings;
	_least < bcombat_corner_ask_apart
};
[selectMax (BCT_cornerAsked apply { count _x }) >= 2 && { _close isEqualTo [] }, format ["E2 more than one enemy, and they lie apart (%1)", BCT_cornerAsked]] call BCT_assertTrue;
[((_dead get "record") get "turns") <= (_dead get "turnsThen") + 1, "E5 no further turn for a dead man. " + ([_dead] call _state)] call BCT_assertTrue;

// --- E6 ---
private _count = {
	params ["_reported"];
	private _counted = 0;
	isNil {
		private _was = [bcombat_fnc_squad_view_age, bcombat_corner_ask_reported, bcombat_fnc_corner_enemies];
		bcombat_fnc_squad_view_age = { -1 };
		bcombat_fnc_corner_enemies = { [] };
		bcombat_corner_ask_reported = _reported;
		private _lane = _lanes select 0;
		_counted = count ([_lane get "u", []] call (_real select 1));
		bcombat_fnc_squad_view_age = _was select 0;
		bcombat_corner_ask_reported = _was select 1;
		bcombat_fnc_corner_enemies = _was select 2;
	};
	_counted
};
private _asked = [[false] call _count, [true] call _count];
[_asked select 0 == 0 && { _asked select 1 >= 1 }, format ["E6 enemies known by a report alone: %1 without leave, %2 with it", _asked select 0, _asked select 1]] call BCT_assertTrue;

// --- E7 ---
// His own sight of every enemy is _age seconds old. _view: the squadmate's view counts.
private _old = {
	params ["_dev", "_age", "_view"];
	private _counted = 0;
	isNil {
		private _names = ["bcombat_dev_body", "bcombat_fnc_knowledge_from_raw", "bcombat_fnc_squad_view_age", "bcombat_fnc_corner_enemies"];
		private _was = _names apply { missionNamespace getVariable _x };
		BCT_cornerOwn = [_was select 1, _age];
		bcombat_dev_body = _dev;
		bcombat_fnc_corner_enemies = { [] };
		bcombat_fnc_knowledge_from_raw = { private _k = _this call (BCT_cornerOwn select 0); _k set [1, BCT_cornerOwn select 1]; _k };
		if (!_view) then { bcombat_fnc_squad_view_age = { -1 }; };
		private _lane = _lanes select 0;
		_counted = { (_x select 0) == (_lane get "e") } count ([_lane get "u", [_lane get "e"]] call bcombat_fnc_corner_threats);
		{ missionNamespace setVariable [_x, _was select _forEachIndex]; } forEach _names;
	};
	_counted
};
[[[false, 40, true] call _old, [true, 40, true] call _old, [true, 70, true] call _old, [true, 40, false] call _old, [true, 10, false] call _old], [0, 1, 1, 0, 1],
	"E7 his own old sight: as released, 40 s, 70 s, with no squadmate's view, and a fresh one"] call BCT_assertEqual;

// --- E8 ---
private _brings = {
	params ["_dev", "_calm"];
	private _offered = [];
	isNil {
		private _names = ["bcombat_dev_body", "bcombat_fnc_corner_watching", "bcombat_fnc_corner_bid", "bcombat_fnc_blind_may_leave", "bcombat_fnc_initiative_disposition"];
		private _was = _names apply { missionNamespace getVariable _x };
		private _unit = _lanes select 0 get "u";
		private _level = _unit getVariable ["bcombat_suppression_level", 0];
		BCT_cornerCalm = _calm;
		bcombat_dev_body = _dev;
		bcombat_fnc_corner_watching = { true };
		bcombat_fnc_corner_bid = { ["", "lean", 12, 6] };
		bcombat_fnc_blind_may_leave = { BCT_cornerCalm };
		bcombat_fnc_initiative_disposition = { 0.5 };
		_unit setVariable ["bcombat_corner", createHashMap];
		_unit setVariable ["bcombat_suppression_level", 20];
		private _options = [];
		[createHashMapFromArray [["unit", _unit], ["options", _options]], createHashMapFromArray [["hold", []]]] call bcombat_fnc_corner_blind_offer;
		_offered = _options apply { round (10 * (_x select 1)) };
		_unit setVariable ["bcombat_corner", nil];
		_unit setVariable ["bcombat_suppression_level", _level];
		{ missionNamespace setVariable [_x, _was select _forEachIndex]; } forEach _names;
	};
	_offered
};
[[[false, true] call _brings, [true, false] call _brings, [true, true] call _brings], [[120], [120], [87]],
	"E8 the corner's score: as released, while recovery counts, and once he is calm enough to leave"] call BCT_assertEqual;
[_all select { !isNull _x }] call BCT_cleanup;

// --- E3, E4 ---
bcombat_corner_ask_squad = false;
_all = [];
_lanes = [[["off", 1], ["off", -1], ["sees", 1]]] call _build;
[_lanes] call _start;
sleep 7;
{
	private _r = _x get "record";
	[(_r get "seats") == 0 && { (_x get "u") distance2D ([_x get "origin", _x get "mirror", -1.1, -1.7] call BCT_cornerAt) < 0.5 }, "E4 without the others asked about he stays where he is. " + ([_x] call _state)] call BCT_assertTrue;
} forEach (_lanes select [0, 2]);
private _lane = _lanes select 2;
private _u = _lane get "u";
private _hidden = _lane get "given";
private _ask = {
	params ["_sees"];
	private _got = [];
	// He turns on his knees now and then, at 0.8 m/s, and nobody who moves may look out of cover.
	private _until = time + 5;
	waitUntil {
		isNil {
			// The place he remembers a man who fires at moves about by some decimetres, and now and then lies in the ground.
			private _in = !_sees || { [_u, [_hidden]] call bcombat_fnc_blind_in_view_of_his };
			if ((_in && { vectorMagnitude velocity _u < 0.3 }) || { time > _until }) then {
				bcombat_corner_ask_squad = true;
				_u doTarget _hidden;
				_got = [[createHashMap, _u, _lane get "e"] call bcombat_fnc_corner_barred, assignedTarget _u == _hidden];
			};
		};
		_got isNotEqualTo []
	};
	_got
};
_asked = [[false] call _ask];
// The enemy he was given now stands in the open behind him, and he does not know it yet.
private _behind = [];
isNil {
	_hidden setPosASL ([_lane get "origin", _lane get "mirror", -1.1, -10] call BCT_cornerAt);
	bcombat_corner_ask_squad = true;
	_u doTarget _hidden;
	_behind = [[createHashMap, _u, _lane get "e"] call bcombat_fnc_corner_barred, [_u, _hidden] call bcombat_fnc_is_visible];
};
[_behind, ["", true], "E3 an open line to where that enemy really is says nothing to him"] call BCT_assertEqual;
// Arma turns him back to his own enemy at times, before he has seen this one, and it tests for sight only now and then. A man who fires
// is seen at once.
_hidden setDir (_u getDir _hidden);
private _seen = [{
	private _age = [_u, _hidden] call bcombat_fnc_blind_sight_age;
	if (_age >= 0 && { _age < 1 }) exitWith { true };
	if (abs (_u getRelDir _hidden) > 30 && { abs ((_u getRelDir _hidden) - 360) > 30 }) then { _u setDir (_u getDir _hidden); };
	_u reveal [_hidden, 4];
	_hidden forceWeaponFire [currentWeapon _hidden, currentWeaponMode _hidden];
	false
}, 15, 0.1] call BCT_waitUntil;
[_seen, "fixture: he has seen the enemy he was given"] call BCT_assertTrue;
_asked pushBack ([true] call _ask);
[_asked, [["", true], ["not permitted", true]], "E3 he may look at another while he does not see the enemy he was given, and not when he does"] call BCT_assertEqual;
[_all select { !isNull _x }] call BCT_cleanup;

bcombat_fnc_corner_offer = _real select 0;
bcombat_fnc_corner_asks = _real select 1;
bcombat_fnc_corner_go = _real select 2;
bcombat_fnc_corner_blind_commit = _real select 3;
_saved params ["_askSquad", "_detail", "_initiative", "_grenades"];
bcombat_corner_ask_squad = _askSquad;
bcombat_degradation_distance = _detail;
bcombat_allow_initiative = _initiative;
bcombat_allow_grenades = _grenades;
bcombat_player_positions_until = -1;
