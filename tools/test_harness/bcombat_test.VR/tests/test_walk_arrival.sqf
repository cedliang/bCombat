// The end of a walk to cover (dev feature Body; bcombat_fnc_cover_walk_goal in lib/hop.sqf, _walkOn in
// task_move_to_cover). Arma ends a doMove up to 1 m before its goal, and there the walk used to count as arrived. So where
// that place is open, Arma is told to walk him past the spot, and bCombat stops him once the cover hides him.
//   K1: Who is sent past the spot, and where to: a soldier who would stop open to the threat 0.9 m before a spot that is
//       hidden from it. The goal lies past the spot, at least 1.85 m from him. Not one who would be hidden there too, one
//       whose spot is open or whose cover ends just past it, one with something in the way, one without a threat, and
//       nobody with the part or the dev feature off. Nor one who walks to a position or away from contact.
//   K2: Walks of six lengths along a low barrier that begins at the spot. With the part off nobody walks on within the last
//       metre. With it on some do, none of those ends beside the barrier or far past the spot, and every walk ends in a hold.
//   K3: A new order in the last metre wins: doMove, doStop and doFollow. The walk ends within 0.6 s, and bCombat gives no STOP
//       after it and claims nothing.
//   K4: A soldier whom nothing ever hides holds where Arma ends his move, near the spot, and one who gets no nearer holds
//       where he is.
//   K5: A walk sent past the spot is bCombat's own as long as the plan leads within 2 m of the goal it was ordered to. A plan
//       that is nearer to the spot than to that goal is somebody else's. Without a goal past the spot the spot counts.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_direct_hop;
private _savedSteady = bcombat_allow_steady_travel;
private _savedSides = +bcombat_allowed_sides;
private _savedDev = bcombat_dev_body;
private _savedPast = bcombat_cover_walk_past;
[_savedPast, "the part is on inside the dev feature"] call BCT_assertTrue;
private _hidden = bcombat_fnc_cover_shoulders_hidden;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = false;
bcombat_allow_steady_travel = false;
bcombat_allowed_sides = [west];
bcombat_dev_body = true;
bcombat_cover_walk_past = true;

private _base = [6440, 3400, 0];
private _cleanup = [];
// A barrier along his way, 1 m to the east of _spot, that begins _inside metres before it.
private _wallAt = {
	params ["_spot", "_inside"];
	private _wall = createVehicle ["Land_CncBarrier_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
	_cleanup pushBack _wall;
	_wall setDir 90;
	(boundingBoxReal _wall) params ["_mn", "_mx"];
	_wall setPosATL (_spot vectorAdd [1, ((_mx select 0) - (_mn select 0)) / 2 - _inside, 0]);
	_wall
};
// Two men, so that somebody is there to follow and to hold for. The second one walks.
private _pair = {
	params ["_from"];
	private _g = createGroup [west, true];
	private _men = [_from vectorAdd [-14, -4, 0], _from] apply {
		private _u = _g createUnit ["B_Soldier_F", _x, [], 0, "NONE"];
		_u setPosATL _x;
		_u setDir 0;
		_u allowFleeing 0;
		_u allowDamage false;
		_u
	};
	_cleanup append _men;
	_g setBehaviour "AWARE";
	_g setCombatMode "YELLOW";
	_men
};
private _lanes = [];
for "_i" from 0 to 11 do {
	private _from = _base vectorAdd [40 * floor (_i / 6), 30 * (_i mod 6), 0];
	private _to = _from vectorAdd [0, [5 + 0.17 * _i, 6] select (_i > 5), 0];
	[_to, 0.3] call _wallAt;
	([_from] call _pair) params ["_lead", "_man"];
	_lanes pushBack createHashMapFromArray [["lead", _lead], ["man", _man], ["from", _from], ["to", _to], ["threat", (AGLToASL _to) vectorAdd [60, 0, 1.5]]];
};
{ [[_x get "man", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; (_x get "man") disableAI "PATH"; } forEach _lanes;
private _open = {
	params ["_lane"];
	private _u = _lane get "man";
	!([_u, getPosASL _u, _lane get "threat", objNull] call _hidden)
};
private _walk = {
	params ["_lane"];
	private _u = _lane get "man";
	_u setVariable ["bcombat_owner_log", []];
	// Until now he would have walked to his place in the formation.
	_u enableAI "PATH";
	_u setPosATL (_lane get "from");
	_u setDir 0;
	private _meta = createHashMapFromArray [["threatASL", _lane get "threat"], ["class", "hard"], ["height", "low"]];
	[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_lane get "to", objNull, 2, _meta], objNull, "incoming fire"]] call bcombat_fnc_task_set
};
// The spot and the ground past it are hidden, the soldier never is, wherever he stands.
private _neverHidden = {
	params ["_u", "_at", "", "", ["_facing", []]];
	_at distance2D getPosASL _u > 0.01 && { _facing isEqualTo [] || { _at select 1 > (_facing select 1) - 0.1 } }
};
private _back = {
	params ["_lane"];
	private _u = _lane get "man";
	[_u] call bcombat_fnc_task_clear;
	[_u, "move"] call bcombat_fnc_owner_release;
	_u doFollow (_lane get "lead");
	_u disableAI "PATH";
};
private _steps = { params ["_u"]; (([_u] call BCT_ownerEntries) findIf { "last metre" in (_x select 5) }) >= 0 };
// Walks until he is in his last metre and goes on. A stride may bring him to a place where the walk is over at once, so he
// gets another start or two. Returns whether he is on his way.
private _sentOn = {
	params ["_lane"];
	private _u = _lane get "man";
	private _on = false;
	private _from = _lane get "from";
	for "_i" from 1 to 12 do {
		[_lane] call _walk;
		[{ [_u] call _steps || { ([_u] call _ends) isNotEqualTo [] } }, 12, 0.001] call BCT_waitUntil;
		_on = [_u] call _steps;
		if (_on) exitWith {};
		[_lane] call _back;
		_lane set ["from", _from vectorAdd [0, random 0.76, 0]];
		sleep 0.5;
	};
	_on
};
private _ends = { params ["_u"]; ([_u] call BCT_ownerEntries) select { (_x select 2) in ["holding", "arrived", "abandoned"] } };

// ============================================================================
// K1: who is sent on
// ============================================================================
private _one = [_base vectorAdd [-60, 0, 0]] call _pair select 1;
[[_one, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
_one disableAI "ALL";
private _spot = _base vectorAdd [-60, 6, 0];
private _wall = [_spot, 0.3] call _wallAt;
private _block = createVehicle ["Land_CncBarrier_F", _spot vectorAdd [0, -40, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _block;
private _threat = (AGLToASL _spot) vectorAdd [60, 0, 1.5];
private _ask = {
	params ["_short", ["_point", _threat]];
	private _goal = [];
	_one setPosATL (_spot vectorAdd [0, -_short, 0]);
	sleep 0.1;
	isNil { _goal = [_one, _spot, _point, objNull] call bcombat_fnc_cover_walk_goal; };
	_goal
};
{
	private _goal = [_x] call _ask;
	[_goal isNotEqualTo [], format ["K1 from %1 m, open before the spot: past it", _x]] call BCT_assertTrue;
	if (_goal isNotEqualTo []) then {
		private _past = (_goal select 1) - (_spot select 1);
		[_past >= 1.19 && { _past + _x >= 1.84 } && { _past < 1.4 }, format ["K1 the goal lies past the spot (%1 m, from %2 m before it)", _past toFixed 2, _x]] call BCT_assertTrue;
	};
} forEach [6, 2.5, 0.95, 0.55];
[[0.8, []] call _ask, [], "K1 no threat"] call BCT_assertEqual;
bcombat_cover_walk_past = false;
[[0.8] call _ask, [], "K1 the part switched off"] call BCT_assertEqual;
bcombat_cover_walk_past = true;
bcombat_dev_body = false;
[[0.8] call _ask, [], "K1 the dev feature off"] call BCT_assertEqual;
bcombat_dev_body = true;
{
	_x params ["_label", "_thing", "_by"];
	private _was = getPosATL _thing;
	_thing setPosATL (_was vectorAdd _by);
	sleep 0.1;
	[[0.8] call _ask, [], format ["K1 %1", _label]] call BCT_assertEqual;
	_thing setPosATL _was;
	sleep 0.1;
} forEach [["he would be hidden before the spot too", _wall, [0, -1, 0]], ["the spot is open too", _wall, [0, 4, 0]], ["the cover ends just past the spot", _wall, [0, -1.9, 0]], ["something stands past the spot", _block, [0, 41, 0]]];
[([0.8] call _ask) isNotEqualTo [], "K1 the same again with everything back"] call BCT_assertTrue;
// The order itself, for every kind of walk.
_one setPosATL (_spot vectorAdd [0, -5, 0]);
sleep 0.1;
{
	_x params ["_trigger", "_extra", "_expected"];
	private _past = [];
	private _to = [];
	isNil {
		private _meta = createHashMapFromArray ([["threatASL", _threat], ["class", "hard"], ["height", "low"]] + _extra);
		private _cover = ([_one] call bcombat_fnc_owner_record) get "cover";
		_one setVariable ["bcombat_task", [scriptNull, "", 0, [[_spot, objNull, 2, _meta], objNull, _trigger]]];
		_cover set ["trigger", _trigger];
		[_one, _spot] call bcombat_fnc_cover_travel;
		_past = [_one, "past", []] call bcombat_fnc_cover_field;
		_to = (expectedDestination _one) select 0;
		_one setVariable ["bcombat_task", nil];
		{ _cover deleteAt _x; } forEach ["trigger", "past", "issuedMove", "moveStance", "via", "ownMove"];
		[_one, "move"] call bcombat_fnc_owner_release;
	};
	diag_log text format ["[BCOMBAT_TEST] INFO test_walk_arrival K1 %1 %2: past=%3 planned=%4", _trigger, _extra, _past, _to];
	[_past isNotEqualTo [], _expected, format ["K1 walk for '%1' %2: past the spot", _trigger, _extra apply { _x select 0 }]] call BCT_assertEqual;
} forEach [["incoming fire", [], true], ["contact", [], false], ["position", [], false], ["halt", [["sighting", true]], false]];

// K5: whose order it is. Plans in metres past the spot. The goal lies 1.2 m past it.
{
	_x params ["_part", "_plan", "_expected"];
	private _own = !_expected;
	private _read = [];
	private _cover = ([_one] call bcombat_fnc_owner_record) get "cover";
	isNil {
		bcombat_cover_walk_past = _part;
		private _meta = createHashMapFromArray [["threatASL", _threat], ["class", "hard"], ["height", "low"]];
		_one setVariable ["bcombat_task", [scriptNull, "", 0, [[_spot, objNull, 2, _meta], objNull, "incoming fire"]]];
		_cover set ["trigger", "incoming fire"];
		[_one, _spot] call bcombat_fnc_cover_travel;
		if (_plan isEqualType 0) then { _one doMove (_spot vectorAdd [0, _plan, 0]); };
	};
	// The plan shows a frame or two after the order.
	sleep 0.3;
	isNil {
		_read = [currentCommand _one, (((expectedDestination _one) select 0) select 1) - (_spot select 1), [_one, "past", []] call bcombat_fnc_cover_field isNotEqualTo []];
		_own = [_one, _spot, true] call bcombat_fnc_owner_move_intact;
		_one setVariable ["bcombat_task", nil];
		{ _cover deleteAt _x; } forEach ["trigger", "past", "issuedMove", "moveStance", "via", "ownMove"];
		[_one, "move"] call bcombat_fnc_owner_release;
	};
	diag_log text format ["[BCOMBAT_TEST] INFO test_walk_arrival K5 part=%1 plan=%2: %3 own=%4", _part, _plan, _read, _own];
	[_read select 2, _part, "K5 fixture: a goal past the spot only with the part on"] call BCT_assertEqual;
	[_read select 1, if (_plan isEqualType 0) then { _plan } else { [0, 1.2] select _part }, 0.05, "K5 fixture: the plan is the one asked about"] call BCT_assertNear;
	[_own, _expected, format ["K5 part %1, plan %2 m past the spot (%3)", ["off", "on"] select _part, _plan, _read]] call BCT_assertEqual;
	sleep 0.1;
} forEach [[true, "as ordered", true], [true, 2.9, true], [true, 3.6, false], [true, -1.2, false], [false, "as ordered", true], [false, -1.2, true], [false, 2.9, false]];
bcombat_cover_walk_past = true;

// ============================================================================
// K2: walks along a barrier
// ============================================================================
{
	private _on = _x;
	bcombat_cover_walk_past = _on;
	private _six = _lanes select [0, 6];
	{ [[_x] call _walk, "K2 the walk starts"] call BCT_assertTrue; } forEach _six;
	[{ (_six findIf { ([_x get "man"] call _ends) isEqualTo [] }) < 0 }, 14, 0.05] call BCT_waitUntil;
	sleep 1;
	private _sent = 0;
	{
		private _u = _x get "man";
		private _label = format ["K2 part %1, lane %2", ["off", "on"] select _on, _forEachIndex];
		private _past = ((getPosATL _u) select 1) - ((_x get "to") select 1);
		private _isOpen = [_x] call _open;
		if ([_u] call _steps) then {
			_sent = _sent + 1;
			[_isOpen, format ["%1: sent on, he does not end beside his barrier", _label]] call BCT_assertFalse;
		};
		diag_log text format ["[BCOMBAT_TEST] INFO test_walk_arrival %1: past the spot %2 m, open=%3 sent on=%4 log=%5", _label, _past toFixed 2, _isOpen, [_u] call _steps, ([_u] call _ends) apply { _x select [2, 4] }];
		[(([_u] call _ends) param [0, []]) param [2, "none"], "holding", format ["%1: he holds", _label]] call BCT_assertEqual;
		[abs _past <= 2, format ["%1: near the spot (%2 m)", _label, _past toFixed 2]] call BCT_assertTrue;
	} forEach _six;
	if (_on) then {
		[_sent > 0, "K2 fixture: some are sent on"] call BCT_assertTrue;
	} else {
		[_sent, 0, "K2 without the part nobody is sent on"] call BCT_assertEqual;
	};
	{ [_x] call _back; } forEach _six;
	sleep 1.5;
} forEach [false, true];

// ============================================================================
// K3: orders in the last metre
// ============================================================================
bcombat_cover_walk_past = true;
{
	private _lane = _lanes select (6 + _forEachIndex);
	private _u = _lane get "man";
	private _elsewhere = (_lane get "from") vectorAdd [-20, 0, 0];
	private _label = format ["K3 %1", _x];
	// Never hidden, so that he is on his way when the order comes.
	bcombat_fnc_cover_shoulders_hidden = _neverHidden;
	// Nearer than a metre to the goal nobody can tell a doFollow from the end of the move: the order comes before that.
	private _in = false;
	for "_i" from 1 to 6 do {
		_in = [_lane] call _sentOn && { _u distance2D ([_u, "past", _u] call bcombat_fnc_cover_field) > 1.3 };
		if (_in) exitWith {};
		[_lane] call _back;
		sleep 0.5;
	};
	[_in, format ["%1: he should be sent on (log=%2)", _label, [_u] call BCT_ownerEntries]] call BCT_assertTrue;
	private _early = ([_u] call _ends) isEqualTo [];
	private _at = time;
	private _order = _x;
	isNil {
		switch (_order) do {
			case "doMove": { _u doMove _elsewhere; };
			case "doStop": { doStop _u; };
			case "doFollow": { _u doFollow (_lane get "lead"); };
		};
	};
	[_early, format ["%1 fixture: the order comes before the end of the walk", _label]] call BCT_assertTrue;
	private _over = [{ ([_u] call _ends) isNotEqualTo [] && { !([_u] call bcombat_fnc_has_task) } }, 4, 0.03] call BCT_waitUntil;
	private _took = time - _at;
	private _end = ([_u] call _ends) param [0, []];
	[_over && { (_end param [2, ""]) == "abandoned" }, format ["%1: the walk ends without a hold (%2)", _label, [_u] call BCT_ownerEntries]] call BCT_assertTrue;
	[_took <= 0.6, format ["%1: and at once (%2 s)", _label, _took toFixed 2]] call BCT_assertTrue;
	[[_u, "move"] call bcombat_fnc_owner_holds, format ["%1: bCombat claims nothing", _label]] call BCT_assertFalse;
	[_end param [4, ""], "none", format ["%1: bCombat gives no STOP", _label]] call BCT_assertEqual;
	private _cmd = currentCommand _u;
	private _ok = switch (_order) do {
		case "doMove": { _cmd == "MOVE" && { ((expectedDestination _u) select 0) distance2D _elsewhere < 2 } };
		case "doStop": { _cmd == "STOP" };
		default { _cmd != "STOP" };
	};
	[_ok, format ["%1: the order stands (%2, %3)", _label, _cmd, expectedDestination _u]] call BCT_assertTrue;
	bcombat_fnc_cover_shoulders_hidden = _hidden;
} forEach ["doMove", "doStop", "doFollow"];

// ============================================================================
// K4: the bounds
// ============================================================================
bcombat_fnc_cover_shoulders_hidden = _neverHidden;
{
	_x params ["_label", "_stall"];
	private _lane = _lanes select (9 + _forEachIndex);
	private _u = _lane get "man";
	if (_stall) then { bcombat_cover_step_stall = 0.1; };
	private _in = [_lane] call _sentOn;
	private _at = time;
	[{ ([_u] call _ends) isNotEqualTo [] }, 5, 0.03] call BCT_waitUntil;
	private _took = time - _at;
	sleep 1;
	private _past = ((getPosATL _u) select 1) - ((_lane get "to") select 1);
	diag_log text format ["[BCOMBAT_TEST] INFO test_walk_arrival %1: %2 s, past the spot %3 m, log=%4", _label, _took toFixed 2, _past toFixed 2, ([_u] call BCT_ownerEntries) apply { _x select [2, 4] }];
	[_in && { ((([_u] call _ends) param [0, []]) param [2, ""]) == "holding" }, format ["%1: he holds (%2)", _label, [_u] call BCT_ownerEntries]] call BCT_assertTrue;
	[_took <= ([2.4, 0.8] select _stall) && { abs _past <= 2 }, format ["%1: in time and near the spot (%2 s, %3 m)", _label, _took toFixed 2, _past toFixed 2]] call BCT_assertTrue;
	[currentCommand _u, "STOP", format ["%1: on bCombat's STOP", _label]] call BCT_assertEqual;
	bcombat_cover_step_stall = 1;
} forEach [["K4 never hidden", false], ["K4 no nearer", true]];

bcombat_fnc_cover_shoulders_hidden = _hidden;
{ [_x get "man"] call bcombat_fnc_task_clear; } forEach _lanes;
[_cleanup] call BCT_cleanup;
bcombat_dev_body = _savedDev;
bcombat_cover_walk_past = _savedPast;
bcombat_allowed_sides = _savedSides;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allow_steady_travel = _savedSteady;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
