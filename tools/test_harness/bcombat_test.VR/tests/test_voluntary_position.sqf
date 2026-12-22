// Voluntary positioning for held and free riflemen.
// V1 value: a trip's score is a function of the trip alone. Sheltered metres earn nothing, recovery is never
//    worth more on the move than staying put, and the reach cut keeps every trip that could win.
// V2 obligation circle: the cover horizon without a waypoint, 20 m with one, no search at a zero horizon.
// V3 refusals: a visible enemy, Halt Cover off, no trips allowed, a zero horizon, hold fire, a PATH lock and a
//    mission speed lock each leave a free soldier where he is.
// V4 a free soldier behind a blind wall walks about 26 m along it to a low wall, regains the view, holds and gets
//    actual sight from there within 10 s.
// V5 a new waypoint ends that hold and leaves no authority behind.
// V6 a new emergency from a hold keeps the obligation's origin and duty, with fresh trips and bans.
// V7 a position landing keeps its threat current through the look the trip was for, then lets it go as usual.
//    The look a trip committed to holds its pose for that window; an ordinary look keeps 2 s.
// V8 a trip whose native route strays from the priced line ends at once and keeps the spot out for the group.
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_position_limit, +bcombat_cover_radius];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = true;

// ---------- V1 ----------
private _near = [5, 20, 0, "Middle", true, false] call bcombat_fnc_position_value;
private _far = [5, 30, 0, "Middle", true, false] call bcombat_fnc_position_value;
[_near > _far, format ["V1 sheltered metres earn nothing %1 %2", _near, _far]] call BCT_assertTrue;
private _plain = [5, 20, 0, "Middle", true, false, 3, 0, 0, 0] call bcombat_fnc_position_value;
private _rested = [5, 20, 0, "Middle", true, false, 3, 0, 0, 4] call bcombat_fnc_position_value;
[_rested - _plain, 4, 0.001, "V1 a sheltered walk keeps the recovery of staying put"] call BCT_assertNear;
private _half = [5, 20, 10, "Middle", true, false, 3, 0, 0, 4] call bcombat_fnc_position_value;
private _halfPlain = [5, 20, 10, "Middle", true, false, 3, 0, 0, 0] call bcombat_fnc_position_value;
[_half - _halfPlain, 2, 0.001, "V1 only the sheltered share recovers"] call BCT_assertNear;
private _bound = [5, 20] call bcombat_fnc_position_bound;
[_bound >= _plain, "V1 the bound covers an actual trip"] call BCT_assertTrue;
private _reach = [5, 2] call bcombat_fnc_position_reach;
[_reach > bcombat_halt_min_travel && { ([5, _reach] call bcombat_fnc_position_bound) > 2 }, format ["V1 reach keeps a winner %1", _reach]] call BCT_assertTrue;
if (_reach < (bcombat_cover_radius select 0) - 1) then {
	[([5, _reach + 1] call bcombat_fnc_position_bound) <= 2, "V1 reach cuts only losers"] call BCT_assertTrue;
};
[[5, 100] call bcombat_fnc_position_reach, -1, "V1 nothing can beat a working view this large"] call BCT_assertEqual;
[[-1, 0] call bcombat_fnc_position_reach, -1, "V1 no search without a dated sighting"] call BCT_assertEqual;

// ---------- Live fixture ----------
private _base = [3800, 4900, 0];
private _start = _base vectorAdd [0, -1.45, 0];
private _u = [west, _start] call BCT_spawnUnit;
private _e = [east, _base vectorAdd [12, 80, 0]] call BCT_spawnUnit;
private _grp = group _u;
{
	_x allowDamage false;
	_x allowFleeing 0;
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	[[_x, 8] call BCT_waitUnitInit, "fixture actor initialised"] call BCT_assertTrue;
} forEach [_u, _e];
_e disableAI "PATH";
_e setUnitPos "UP";
_u disableAI "PATH";
_u setPosATL _start;
_u setDir 0;

// ---------- V2 ----------
private _horizon = bcombat_cover_radius select 0;
[([_u, getPosATL _u] call bcombat_fnc_position_area) select 1, _horizon, "V2 waypointless circle is the cover horizon"] call BCT_assertEqual;
private _wp = _grp addWaypoint [_base vectorAdd [0, -300, 0], 0];
_wp setWaypointType "MOVE";
_grp setCurrentWaypoint _wp;
[([_u, getPosATL _u] call bcombat_fnc_position_area) select 1, _horizon min bcombat_position_route_drift, "V2 an active waypoint bounds the drift"] call BCT_assertEqual;
deleteWaypoint _wp;
_u doFollow _u;

private _ready = [{
	[_u, _e] call bcombat_fnc_position_note_fix;
	([_grp] call bcombat_fnc_group_halt_state) select 0 && { ((_u getVariable ["bcombat_position_fix", []]) param [0, objNull]) == _e }
		&& { currentCommand _u == "" }
}, 15] call BCT_waitUntil;
[_ready, format ["personal sight before the wall %1 %2", _u targetKnowledge _e, currentCommand _u]] call BCT_assertTrue;
_u enableAI "PATH";

// Names the free-review gates that refuse, for failure messages.
private _why = {
	private _u = _this;
	private _target = getAttackTarget _u;
	if (isNull _target) then { _target = _u findNearestEnemy _u; };
	private _checks = [
		["settings", bcombat_allow_initiative && { bcombat_allow_cover } && { bcombat_allow_halt_cover } && { bcombat_position_limit > 0 }],
		["ai", [_u] call bcombat_fnc_is_ai_unit], ["combat", behaviour _u == "COMBAT"],
		["task", !([_u] call bcombat_fnc_has_task)], ["may act", [_u, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act],
		["holds", !([_u, "move"] call bcombat_fnc_owner_holds)], ["command", currentCommand _u],
		["order free", [_u] call bcombat_fnc_search_order_free], ["search", isNil { _u getVariable "bcombat_search_move" }],
		["still", vectorMagnitude velocity _u < 0.5], ["halted", [group _u] call bcombat_fnc_group_halt_state],
		["can move", [_u] call bcombat_fnc_can_move_to_cover], ["detail", [_u] call bcombat_fnc_is_in_detail_range],
		["fire", [_u] call bcombat_fnc_may_open_fire], ["features", ["FIREWEAPON", "TARGET", "AUTOTARGET", "SUPPRESSION", "AUTOCOMBAT"] select { !(_u checkAIFeature _x) }],
		["unitPos", unitPos _u], ["speed", getForcedSpeed _u], ["weapon", canFire _u && { currentWeapon _u == primaryWeapon _u }],
		["lof", _u getVariable ["bcombat_lof_blocked", false]], ["fireTime", time - (_u getVariable ["bcombat_fire_time", -1e6])],
		["suppTime", time - (_u getVariable ["bcombat_suppression_time", -1e6])], ["level", _u getVariable ["bcombat_suppression_level", 0]],
		["target", _target], ["evidence", [_u, _target] call bcombat_fnc_position_evidence]
	];
	_checks
};

// ---------- V3 (visible) ----------
isNil {
	_grp setCombatMode "YELLOW"; _u setUnitCombatMode "YELLOW";
	_u setVariable ["bcombat_position_next", 0];
	_u setVariable ["bcombat_fire_time", -1e6];
	[[_u, _e] call bcombat_fnc_position_free_try, "", "V3 a soldier who can see the enemy stays"] call BCT_assertEqual;
	[(_u getVariable ["bcombat_position_next", 0]) > time, format ["V3 the visible case reached the view check %1", _u call _why]] call BCT_assertTrue;
	[_u getVariable ["bcombat_position_review", []], [], "V3 a working view is not reviewed"] call BCT_assertEqual;
	_grp setCombatMode "BLUE"; _u setUnitCombatMode "BLUE";
};

// Seven tall segments shelter the route; a low barrier beyond them opens the view.
private _objects = [];
for "_i" from 0 to 6 do {
	private _w = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	_w setPosATL (_base vectorAdd [3.9 * _i, 0, 0]);
	_objects pushBack _w;
};
private _low = createVehicle ["Land_HBarrier_3_F", _base, [], 0, "CAN_COLLIDE"];
_low setDir 0;
_low setPosATL (_base vectorAdd [27.3, 0, -0.23]);
_objects pushBack _low;
private _blind = [{ ([_u, "VIEW", _e] checkVisibility [eyePos _u, eyePos _e]) <= bcombat_visibility_threshold }, 5] call BCT_waitUntil;
[_blind, "wall hides the enemy"] call BCT_assertTrue;

// ---------- V3 (refusals) and V4 ----------
private _sent = "";
isNil {
	_grp setCombatMode "YELLOW"; _u setUnitCombatMode "YELLOW";
	private _ask = {
		_u setVariable ["bcombat_position_next", 0];
		[_u, _e] call bcombat_fnc_position_free_try
	};
	bcombat_allow_halt_cover = false;
	[call _ask, "", "V3 Halt Cover off"] call BCT_assertEqual;
	bcombat_allow_halt_cover = _saved select 2;
	bcombat_position_limit = 0;
	[call _ask, "", "V3 no trips allowed"] call BCT_assertEqual;
	bcombat_position_limit = _saved select 3;
	bcombat_cover_radius = [0, bcombat_cover_radius select 1];
	[call _ask, "", "V3 zero cover horizon"] call BCT_assertEqual;
	bcombat_cover_radius = +(_saved select 4);
	_grp setCombatMode "BLUE"; _u setUnitCombatMode "BLUE";
	[call _ask, "", "V3 hold fire"] call BCT_assertEqual;
	_grp setCombatMode "YELLOW"; _u setUnitCombatMode "YELLOW";
	_u disableAI "PATH";
	[call _ask, "", "V3 PATH lock"] call BCT_assertEqual;
	_u enableAI "PATH";
	_u forceSpeed 0;
	[call _ask, "", "V3 mission speed lock"] call BCT_assertEqual;
	_u forceSpeed -1;
	[[_u] call bcombat_fnc_has_task, "V3 refusals issue nothing"] call BCT_assertFalse;
	_sent = call _ask;
};
[_sent, "position", format ["V4 free soldier chooses the far opening %1 %2", _u getVariable ["bcombat_position_review", []], _u call _why]] call BCT_assertEqual;
if (_sent == "position") then {
	private _episode = [_u, "episode", createHashMap] call bcombat_fnc_cover_field;
	[_episode getOrDefault ["free", false], "V4 a free trip opens its own record"] call BCT_assertTrue;
	private _trace = [];
	private _tracer = [_u, _trace] spawn {
		params ["_u", "_trace"];
		private _t0 = time;
		while { time - _t0 < 25 } do {
			_trace pushBack [round ((time - _t0) * 10) / 10, round ((getPosATL _u) select 0), round (vectorMagnitude velocity _u * 10) / 10, speedMode group _u, behaviour _u, stance _u, currentCommand _u];
			sleep 1;
		};
	};
	private _landed = [{
		(_episode getOrDefault ["legs", 0]) == 1 && { count ([_u] call bcombat_fnc_cover_hold) >= 9 }
			&& { !([_u] call bcombat_fnc_cover_moving) } && { vectorMagnitude velocity _u < 0.5 }
	}, 20, 0.1] call BCT_waitUntil;
	[_landed, format ["V4 lands at the opening %1 %2 %3", [_u] call BCT_ownerEntries, _u getVariable ["bcombat_position_review", []], _trace]] call BCT_assertTrue;
	terminate _tracer;
	if (!_landed) then { { diag_log format ["[VPTRACE] %1 dest=%2", _x, round ((_u getVariable ["bcombat_position_review", []]) param [0, 0])]; } forEach _trace; };
	if (_landed) then {
		[_u distance2D _start > 20, format ["V4 walked the sheltered route %1", _u distance2D _start]] call BCT_assertTrue;
		private _feet = getPosASL _u;
		private _sees = selectMax ([1.05, 1.53] apply {
			[_u, "VIEW", _e] checkVisibility [_feet vectorAdd [0, 0, _x], eyePos _e]
		});
		[_sees > bcombat_visibility_threshold, format ["V4 regains the view %1", _sees]] call BCT_assertTrue;
		[[_u, "released"] call BCT_ownerEntries, [], "V4 no hand-back on arrival"] call BCT_assertEqual;
		[currentCommand _u, "STOP", "V4 holds at the opening"] call BCT_assertEqual;
		_grp setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		private _seen = [];
		// He fights from the landing: from the pose the trip committed to, or from where he stands if that already
		// sees (then no look is needed and the engine engages).
		private _fought = [{
			private _sees = ([_u, "VIEW", _e] checkVisibility [eyePos _u, eyePos _e]) > bcombat_visibility_threshold;
			private _now = [round (time * 10) / 10, [_u] call bcombat_fnc_task_get_name, stance _u, currentCommand _u, _sees];
			if (_seen isEqualTo [] || { ((_seen select -1) select [1, 4]) isNotEqualTo (_now select [1, 4]) }) then { _seen pushBack _now; };
			_sees
		}, 10] call BCT_waitUntil;
		[_fought, format ["V4 fights from the landing %1 %2 %3 init=%4 trace=%5", _episode getOrDefault ["committed", []], stance _u,
			([_u] call BCT_ownerEntries) select [0 max (count ([_u] call BCT_ownerEntries) - 4)], _u getVariable ["bcombat_initiative", []], _seen]] call BCT_assertTrue;
	};
	// ---------- V5 ----------
	private _route = _grp addWaypoint [_base vectorAdd [0, -60, 0], 0];
	_route setWaypointType "MOVE";
	_grp setCurrentWaypoint _route;
	private _ended = [{ !([_u, "move"] call bcombat_fnc_owner_holds) }, 8] call BCT_waitUntil;
	[_ended, format ["V5 a new route ends the hold %1 task=%2 cmd=%3 wp=%4/%5 intact=%6", ([_u] call BCT_ownerEntries) select [0 max (count ([_u] call BCT_ownerEntries) - 4)],
		[_u] call bcombat_fnc_task_get_name, currentCommand _u, currentWaypoint _grp, count waypoints _grp,
		[_u, [_u, "episode", createHashMap] call bcombat_fnc_cover_field] call bcombat_fnc_position_intact]] call BCT_assertTrue;
	[[_u, "episode", []] call bcombat_fnc_cover_field, [], "V5 no authority after release"] call BCT_assertEqual;
	[[{ currentCommand _u != "STOP" }, 6] call BCT_waitUntil, "V5 not stranded in STOP"] call BCT_assertTrue;
};

// ---------- V6 ----------
private _l = [west, [3800, 5200, 0]] call BCT_spawnUnit;
private _m = (group _l) createUnit ["B_Soldier_F", [3804, 5200, 0], [], 0, "NONE"];
{ [[_x, 8] call BCT_waitUnitInit, "V6 actor initialised"] call BCT_assertTrue; } forEach [_l, _m];
isNil {
	private _here = getPosATL _m;
	private _there = _here vectorAdd [4, 0, 0];
	[_m, _here, "incoming fire"] call bcombat_fnc_cover_begin;
	[_m, _l, _here, []] call bcombat_fnc_cover_claim_move;
	private _first = [_m, "episode", createHashMap] call bcombat_fnc_cover_field;
	["area" in _first, "V6 incoming cover opens an obligation"] call BCT_assertTrue;
	[_m, _here, "STOP"] call bcombat_fnc_owner_move_order;
	[_m, time + 5, time + 15, 5, _e] call bcombat_fnc_cover_hold_begin;
	[_m] call bcombat_fnc_cover_end_move;
	if ("area" in _first) then {
		(_first get "history") pushBack [_here, _there, time];
		_first set ["legs", 2];
		[_m, _there, "incoming fire"] call bcombat_fnc_cover_begin;
		[_m, _l, _there, []] call bcombat_fnc_cover_claim_move;
		private _next = [_m, "episode", createHashMap] call bcombat_fnc_cover_field;
		[_next get "area", _first get "area", "V6 same origin after a new emergency"] call BCT_assertEqual;
		[_next get "duty", _first get "duty", "V6 same duty after a new emergency"] call BCT_assertEqual;
		[[_next get "legs", _next get "history"], [0, []], "V6 fresh trips and bans"] call BCT_assertEqual;
		[_m] call bcombat_fnc_cover_end_move;
	};
	[_m, "move"] call bcombat_fnc_owner_release;
	[[_m, "episode", []] call bcombat_fnc_cover_field, [], "V6 release retires the obligation"] call BCT_assertEqual;
};

// ---------- V7 ----------
_m reveal [_e, 4];
private _dated = [{ (([_m, _e] call bcombat_fnc_get_target_knowledge) select 1) >= 0 }, 5] call BCT_waitUntil;
[_dated, format ["V7 the threat is known and dated %1", _m targetKnowledge _e]] call BCT_assertTrue;
isNil {
	private _lostAge = bcombat_cover_threat_lost_age;
	// Any dated knowledge is stale from here on, so only the look can keep the threat.
	bcombat_cover_threat_lost_age = -1;
	private _here = getPosATL _m;
	[_m, _here, "incoming fire"] call bcombat_fnc_cover_begin;
	[_m, _l, _here, []] call bcombat_fnc_cover_claim_move;
	[_m, _here, "STOP"] call bcombat_fnc_owner_move_order;
	[_m, time - 1, time + 15, 0, _e] call bcombat_fnc_cover_hold_begin;
	[_m] call bcombat_fnc_cover_end_move;
	private _cover = ([_m] call bcombat_fnc_owner_record) get "cover";
	private _hold = [_m] call bcombat_fnc_cover_hold;
	private _episode = _cover getOrDefault ["episode", createHashMap];
	private _exit = { [_m, _hold, _l] call bcombat_fnc_cover_exit_reason };
	["episode" in _cover, "V7 the hold has an obligation"] call BCT_assertTrue;
	[call _exit, "threat lost", "V7 an emergency hold lets a stale threat go"] call BCT_assertEqual;
	_cover set ["trigger", "position"];
	_episode set ["landedAt", time];
	[call _exit, "", "V7 a fresh landing keeps its threat for the look"] call BCT_assertEqual;
	_episode set ["landedAt", time - bcombat_position_look - 1];
	_episode set ["committed", [time, "Up"]];
	[call _exit, "", "V7 a committed look keeps it too"] call BCT_assertEqual;
	_episode set ["committed", [time, ""]];
	[call _exit, "threat lost", "V7 once the look is over or refused the threat goes as usual"] call BCT_assertEqual;
	bcombat_cover_threat_lost_age = _lostAge;
	[_m, "move"] call bcombat_fnc_owner_release;
};
// The look itself holds the pose for that window; an ordinary look keeps its short one.
isNil {
	private _window = {
		params ["_plan"];
		[[_m, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_e, 1, _plan]] call bcombat_fnc_task_set, "V7 the look starts"] call BCT_assertTrue;
		private _left = ((_m getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["engageUntil", time]) - time;
		[_m, scriptNull, true, "test"] call bcombat_fnc_task_clear;
		_left
	};
	[[["Up", "Middle", eyePos _e, "position", true]] call _window, bcombat_position_look, 0.01, "V7 a committed look holds its pose for the look window"] call BCT_assertNear;
	[[["Up", "Middle", eyePos _e, "position"]] call _window, 2, 0.01, "V7 an ordinary look keeps its short window"] call BCT_assertNear;
};

// ---------- V8 ----------
// He watches the enemy from in front of the wall, then stands behind it, as the fixture's first soldier did. The
// first soldier is moved clear of the opening he may still be leaving.
_u setPosATL (_base vectorAdd [-40, -80, 0]);
private _d = [west, _base vectorAdd [0, 3, 0]] call BCT_spawnUnit;
[[_d, 8] call BCT_waitUnitInit, "V8 actor initialised"] call BCT_assertTrue;
_d allowDamage false;
_d allowFleeing 0;
(group _d) setBehaviour "COMBAT";
(group _d) setCombatMode "BLUE";
_d setUnitCombatMode "BLUE";
_d disableAI "PATH";
_d setDir 0;
private _watched = [{
	[_d, _e] call bcombat_fnc_position_note_fix;
	(([group _d] call bcombat_fnc_group_halt_state) select 0) && { ((_d getVariable ["bcombat_position_fix", []]) param [0, objNull]) == _e }
		&& { currentCommand _d == "" }
}, 15] call BCT_waitUntil;
[_watched, format ["V8 personal sight before the wall %1 %2", _d targetKnowledge _e, currentCommand _d]] call BCT_assertTrue;
_d setPosATL _start;
_d setDir 0;
_d enableAI "PATH";
sleep 1;
private _sent8 = "";
private _spot8 = [];
isNil {
	(group _d) setCombatMode "YELLOW";
	_d setUnitCombatMode "YELLOW";
	_d setVariable ["bcombat_position_next", 0];
	_d setVariable ["bcombat_fire_time", -1e6];
	_sent8 = [_d, _e] call bcombat_fnc_position_free_try;
	_spot8 = ((((_d getVariable ["bcombat_task", []]) param [3, []]) param [0, []]) param [0, []]);
};
[_sent8, "position", format ["V8 a trip goes out %1 %2", _d getVariable ["bcombat_position_review", []], _d call _why]] call BCT_assertEqual;
if (_sent8 == "position") then {
	private _walking = [{ vectorMagnitude velocity _d > 0.8 }, 10] call BCT_waitUntil;
	[_walking, "V8 the body walks"] call BCT_assertTrue;
	sleep 1.6;
	private _shoved = time;
	_d setPosATL ((getPosATL _d) vectorAdd [0, -(bcombat_position_corridor + 3), 0]);
	private _ended = [{ ([_d, "abandoned"] call BCT_ownerEntries) isNotEqualTo [] }, 8] call BCT_waitUntil;
	[_ended && { ((([_d, "abandoned"] call BCT_ownerEntries) select -1) select 5) == "route diverted" },
		format ["V8 a stray route ends the trip after %1 s %2 at %3", time - _shoved, [_d] call BCT_ownerEntries, getPosATL _d]] call BCT_assertTrue;
	private _banned = ((group _d) getVariable ["bcombat_cover_blacklist", []]) findIf {
		isNull (_x param [2, objNull]) && { _spot8 isNotEqualTo [] } && { ((_x select 0) distance2D (AGLToASL _spot8)) < 1 }
	};
	[_banned >= 0, format ["V8 the group keeps the spot out %1 %2", _spot8, (group _d) getVariable ["bcombat_cover_blacklist", []]]] call BCT_assertTrue;
};

[[_u, _e, _l, _m, _d] + _objects] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_position_limit = _saved select 3;
bcombat_cover_radius = _saved select 4;
bcombat_player_positions_until = -1;
