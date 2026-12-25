// Which places the corner routine recognises (lib/corner.sqf). No soldier acts here: one man is asked for each place.
//   F1: The outer corner of a house and the end of a wall, the open side on either hand: he hides inside the edge at arm's
//       length and more from the face, and the way out ends past it.
//   F2: The maintainer's cases. The same corner with a container where he would come out: refused. The container's own far
//       corner, for an enemy on its other side: offered. A jog in a wall narrower than a man: refused.
//   F3: Refused as well: open ground, a corner more than 2.2 m away, a spot where another man stands, or that a squadmate
//       has reserved. His own reservation does not count against him.
//   F4: What one look costs.
//   F6: An enemy who stands at the corner counts only if he is known.
//   F5: The line tried before a look: there wherever a corner is offered, and not from behind the middle of a long face. Costs a fraction.

private _all = [];
private _range = 40;
private _man = [west, [6200, 3000, 0]] call BCT_spawnUnit;
_all pushBack _man;
_man disableAI "ALL";
(call compile preprocessFileLineNumbers "tests\corner_helpers.sqf");

// [label, kind, mirror, where he asks from, the enemy's place, side expected or "", words one of which the refusal must hold]
private _cases = [
	["house corner, open right", "corner", 1, [-1.1, -1.7], [2, _range], "R", []],
	["house corner, open left", "corner", -1, [-1.1, -1.7], [2, _range], "L", []],
	["wall end, open right", "wall", 1, [-1.1, -1.7], [1, _range], "R", []],
	["wall end, open left", "wall", -1, [-1.1, -1.7], [1, _range], "L", []],
	["container in the way, open right", "crate", 1, [-0.45, -1.3], [2, _range], "", ["no edge", "no line past the edge", "no room to come out"]],
	["container in the way, open left", "crate", -1, [-0.45, -1.3], [2, _range], "", ["no edge", "no line past the edge", "no room to come out"]],
	["the container's far corner", "crate", 1, [-1.6, -1.5], [_range, -1.3], "any", []],
	["jog narrower than a man, right", "jog", 1, [0.6, -0.4], [-_range, -1], "", ["no room to hide", "no edge"]],
	["jog narrower than a man, left", "jog", -1, [0.6, -0.4], [-_range, -1], "", ["no room to hide", "no edge"]],
	["open ground", "open", 1, [0, 0], [0, _range], "", ["no edge"]],
	["too far along the face", "corner", 1, [-2.4, -2.6], [2, _range], "", ["too far"]]
];
private _lanes = [];
{
	private _origin = [6300 + 60 * _forEachIndex, 3000, 0];
	_lanes pushBack _origin;
	_all append ([_x select 1, _origin, _x select 2] call BCT_cornerBuild);
} forEach _cases;
sleep 0.5;
private _ask = {
	params ["_index"];
	(_cases select _index) params ["", "", "_mirror", "_from", "_threat"];
	private _origin = _lanes select _index;
	[_man, [_origin, _mirror] + _from call BCT_cornerAt, (([_origin, _mirror] + _threat) call BCT_cornerAt) vectorAdd [0, 0, 1.2]] call bcombat_fnc_corner_offer
};
{
	_x params ["_label", "", "_mirror", "_from", "", "_side", "_words"];
	([_forEachIndex] call _ask) params ["_offer", "_why"];
	private _origin = _lanes select _forEachIndex;
	private _state = if (_why == "") then {
		format ["%1: open %2, anchor %3, out %4, lean %5, %6 m", _label, _offer get "side", [_origin, _mirror, _offer get "anchor"] call BCT_cornerRel,
			[_origin, _mirror, _offer get "out"] call BCT_cornerRel, _offer get "lean", _offer get "reach"]
	} else { format ["%1: refused, %2", _label, _why] };
	diag_log text ("[BCT_CORNER] " + _state);
	if (_side == "") then {
		[_why != "" && { _words findIf { _x in _why } >= 0 }, "F2/F3 " + _state] call BCT_assertTrue;
	} else {
		[_why, "", "F1/F2 offered. " + _state] call BCT_assertEqual;
		if (_why != "") exitWith {};
		if (_side == "any") exitWith {};
		[_offer get "side", _side, "F1 the open side. " + _state] call BCT_assertEqual;
		([_origin, _mirror, _offer get "anchor"] call BCT_cornerRel) params ["_ax", "_ay"];
		([_origin, _mirror, _offer get "out"] call BCT_cornerRel) params ["_ox"];
		[_ax > -0.5 && { _ax < -0.2 } && { _ay < -1.1 } && { _ay > -1.6 }, "F1 hides just inside the edge. " + _state] call BCT_assertTrue;
		[_ox > 0.2 && { _ox < 1.2 }, "F1 comes out past it. " + _state] call BCT_assertTrue;
		[abs ([_offer get "facing", (_offer get "anchor") getDir (([_origin, _mirror, 2, _range] call BCT_cornerAt))] call bcombat_fnc_step_angle) < 3, "F1 faces the enemy. " + _state] call BCT_assertTrue;
	};
} forEach _cases;

// --- F3 ---
([0] call _ask) params ["_offer"];
private _anchor = _offer get "anchor";
private _mate = (group _man) createUnit ["B_Soldier_F", [6200, 3010, 0], [], 0, "NONE"];
_all pushBack _mate;
[_mate, ASLToAGL (_offer get "out"), 30, true] call bcombat_fnc_cover_blacklist_add;
[([0] call _ask) select 1, "taken", "F3 a squadmate's reservation"] call BCT_assertEqual;
[_mate] call bcombat_fnc_cover_blacklist_release;
[_man, ASLToAGL _anchor, 30, true] call bcombat_fnc_cover_blacklist_add;
[([0] call _ask) select 1, "", "F3 his own reservation"] call BCT_assertEqual;
[_man] call bcombat_fnc_cover_blacklist_release;
private _stranger = [west, ASLToAGL _anchor] call BCT_spawnUnit;
_stranger setPosASL _anchor;
_all pushBack _stranger;
sleep 0.3;
[([0] call _ask) select 1, "taken", "F3 a man of another squad stands there"] call BCT_assertEqual;
_stranger setPosASL [6200, 3020, 0];
// F6: an enemy crouches round the corner.
private _lurker = [east, [6200, 3040, 0]] call BCT_spawnUnit;
_lurker disableAI "ALL";
_lurker allowDamage false;
_all pushBack _lurker;
sleep 0.3;
isNil {
	_lurker setPosASL (_offer get "out");
	[[(_man targetKnowledge _lurker) select 0, ([0] call _ask) select 1], [false, ""], "F6 an enemy he knows nothing of is not told to him by it"] call BCT_assertEqual;
	_man reveal [_lurker, 4];
	[[(_man targetKnowledge _lurker) select 0, ([0] call _ask) select 1], [true, "taken"], "F6 one he knows of takes the place"] call BCT_assertEqual;
};
// Now by a soldier who sees him for a while and goes. Arma lets what he knows follow the man for some seconds after that. Then the man
// is somewhere else unseen, and only the place where he was seen counts.
(group _mate) setCombatMode "BLUE";
_mate disableAI "MOVE";
_mate allowDamage false;
private _told = {
	params ["_place"];
	_mate forgetTarget _lurker;
	_lurker setPosASL _place;
	_mate setPosASL (_place vectorAdd [2, -14, 0]);
	_mate setDir (_mate getDir _lurker);
	private _sight = [{ ((_mate targetKnowledge _lurker) select 2) >= 0 }, 12] call BCT_waitUntil;
	sleep 2;
	_mate setPosASL [1000, 1000, 5];
	_mate setDir 180;
	sleep 14;
	_sight
};
private _out = _offer get "out";
private _aside = _out vectorAdd [6, -4, 0];
[[_aside] call _told, "F6 fixture, he has seen him aside"] call BCT_assertTrue;
isNil {
	_lurker setPosASL _out;
	private _man = _mate;
	private _knows = _man targetKnowledge _lurker;
	diag_log text format ["[BCT_CORNER] at the corner unseen, at %2 s: %1", _knows, time];
	[[_knows select 0, (_knows select 6) distance2D _aside < 1.5, ([0] call _ask) select 1], [true, true, ""], "F6 a known enemy who has come there unseen does not show in the answer"] call BCT_assertEqual;
};
[[_out] call _told, "F6 fixture, he has seen him at the corner"] call BCT_assertTrue;
isNil {
	_lurker setPosASL [6200, 3040, 0];
	private _man = _mate;
	private _knows = _man targetKnowledge _lurker;
	diag_log text format ["[BCT_CORNER] gone unseen, at %2 s: %1", _knows, time];
	[[_knows select 0, (_knows select 6) distance2D _out < 1, ([0] call _ask) select 1], [true, true, "taken"], "F6 the place he was last known at stays taken when he has gone"] call BCT_assertEqual;
};

// --- F5 ---
{
	_x params ["_label", "", "_mirror", "_from", "_threat", "_side"];
	private _origin = _lanes select _forEachIndex;
	private _at = [_origin, _mirror] + _from call BCT_cornerAt;
	private _point = (([_origin, _mirror] + _threat) call BCT_cornerAt) vectorAdd [0, 0, 1.2];
	if (_side != "") then { [[_man, _at, _point] call bcombat_fnc_corner_hope, "F5 a line beside him: " + _label] call BCT_assertTrue; };
	if (_forEachIndex == 0) then {
		private _longer = ["Land_VR_Block_05_F", ASLToATL ([_origin, _mirror, -7.5, 5] call BCT_cornerAt)] call BCT_cornerPut;
		_all pushBack _longer;
		sleep 0.3;
		_at = [_origin, _mirror, -5, -1.7] call BCT_cornerAt;
		[!([_man, _at, _point] call bcombat_fnc_corner_hope), "F5 none from 5 m along the face"] call BCT_assertTrue;
		private _hope = diag_codePerformance [{ _this call bcombat_fnc_corner_hope }, [_man, _at, _point], 200];
		private _look = diag_codePerformance [{ _this call bcombat_fnc_corner_offer }, [_man, _at, _point], 200];
		diag_log text format ["[BCT_CORNER] ms: line %1, look %2", _hope select 0, _look select 0];
		[(_hope select 0) < 0.3 * (_look select 0), format ["F5 the line costs a fraction of the look (%1, %2 ms)", _hope select 0, _look select 0]] call BCT_assertTrue;
	};
} forEach _cases;

// --- F4 ---
{
	private _index = _x;
	private _ms = 0;
	isNil {
		private _t = diag_tickTime;
		for "_i" from 1 to 40 do { [_index] call _ask; };
		_ms = (diag_tickTime - _t) * 25;
	};
	diag_log text format ["[BCT_CORNER] one look, %1: %2 ms", (_cases select _index) select 0, _ms toFixed 2];
	[_ms < 15, format ["F4 one look at '%1' took %2 ms", (_cases select _index) select 0, _ms]] call BCT_assertTrue;
} forEach [1, 5, 8, 9];

[_all] call BCT_cleanup;
