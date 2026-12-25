// A soldier in motion is given a cover in the frame his leader falls. Arma then takes no order from him
// until it has named the next leader, so the hop has to bring him there and a speed cap has to hold him.
//   L1: With direct hops off nothing can carry him: he is neither taken over, nor braked, nor held, on the run or at rest.
//       He is given a doMove, which Arma loses, and his cover is given up once the time for it is over.
//   L2: On, with the part off (bcombat_leaderless_cover), the same on the run. At rest he hops there and gets the ordinary
//       STOP.
//   L3: On, cover beside or behind him: taken over in his run and held at the spot by the cap, without a jump.
//   L4: On, cover ahead of him, where nobody is taken over: braked, sent from rest and held. The same where the cover is too
//       far for a hop and a route may lead there.
//   L7: On, refused the hop for something no stop can mend (wounded legs, a mission's speed cap or stance, a cover too far
//       with no routes): not braked, and his cover is given up at once.
//   L5: On, runs from rest along a barrier whose near end is at the spot. Those who take one more stride to get behind it
//       are held there like the others.
//   L6: Who may be taken over under a dead leader: not where the part or direct hops are off, or the dead leader is a player.

call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";
private _names = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_allow_smoke_grenades", "bcombat_allow_driven_movement",
	"bcombat_allowed_sides", "bcombat_leaderless_cover"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_driven_movement = true;
bcombat_allowed_sides = [west];

private _base = [9000, 4300, 0];
private _cleanup = [];
private _count = 0;
// Each has a leader of his own 90 m off, behind a wall, whom nobody sees fall.
private _new = {
	params ["_label", "_gait", "_bearing", "_dist", ["_more", []]];
	private _from = _base vectorAdd [14 * _count, 0, 0];
	_count = _count + 1;
	private _u = [_from, _gait] call BCT_msRunner;
	_u allowDamage false;
	private _chief = [west, _from vectorAdd [0, -90, 0]] call BCT_spawnUnit;
	private _mate = (group _chief) createUnit ["B_Soldier_F", _from vectorAdd [0, -150, 0], [], 0, "CAN_COLLIDE"];
	{ _x disableAI "PATH"; _x allowFleeing 0; } forEach [_chief, _mate];
	(group _chief) selectLeader _chief;
	_cleanup append [_u, _chief, _mate, createVehicle ["Land_CncWall4_F", _from vectorAdd [0, -87, 0], [], 0, "CAN_COLLIDE"]];
	createHashMapFromArray ([["label", _label], ["unit", _u], ["bearing", _bearing], ["dist", _dist], ["chief", _chief], ["before", {
		params ["_u", "_rec"];
		private _g = group (_rec get "chief");
		[_u] joinSilent _g;
		_g selectLeader (_rec get "chief");
		(_rec get "chief") setDamage 1;
	}]] + _more)
};
private _phases = { params ["_u", "_phase"]; [_u, _phase] call BCT_ownerEntries };

private _off = [["L1 run, 135", "run", 135, 6] call _new, ["L1 from rest", "stand", 0, 8] call _new];
private _part = [["L2 run, 135", "run", 135, 6] call _new, ["L2 from rest", "stand", 0, 8] call _new];
private _on = [
	["L3 run, 135", "run", 135, 6] call _new,
	["L3 sprint, 180", "sprint", 180, 8] call _new,
	["L3 crouched run, -135", "crouch", -135, 6] call _new,
	["L4 run, 45", "run", 45, 8] call _new,
	["L4 too far", "run", 0, 16] call _new
];
// Each keeps his run: what he is refused for comes in the frame of the request.
private _wont = [
	["L7 wounded legs", "run", 45, 8, ["wounded", { params ["_u"]; _u allowDamage true; _u setHitPointDamage ["HitLegs", 0.7]; _u allowDamage false; }]],
	["L7 speed cap", "run", 45, 8, ["speed cap", { params ["_u"]; _u forceSpeed 2; }]],
	["L7 mission stance", "run", 45, 8, ["mission stance", { params ["_u"]; _u setUnitPos "DOWN"; }]]
] apply {
	_x params ["_label", "_gait", "_bearing", "_dist", "_refusal"];
	private _rec = [_label, _gait, _bearing, _dist] call _new;
	_rec set ["fall", _rec get "before"];
	_rec set ["why", _refusal select 0];
	_rec set ["refuse", _refusal select 1];
	_rec set ["before", { params ["_u", "_rec"]; [_u, _rec] call (_rec get "fall"); [_u] call (_rec get "refuse"); }];
	_rec
};
private _far = [["L7 too far, no routes", "run", 0, 16, [["why", "too far"]]] call _new];
private _runs = [];
for "_i" from 0 to 5 do {
	private _dist = 7.9 + 0.13 * _i;
	private _rec = [format ["L5 %1 m", _dist toFixed 2], "stand", 0, _dist] call _new;
	private _to = (getPosATL (_rec get "unit")) vectorAdd [0, _dist, 0];
	private _wall = createVehicle ["Land_CncBarrier_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
	_cleanup pushBack _wall;
	_wall setDir 90;
	(boundingBoxReal _wall) params ["_mn", "_mx"];
	_wall setPosATL (_to vectorAdd [1, ((_mx select 0) - (_mn select 0)) / 2 - 0.3, 0]);
	_rec set ["meta", createHashMapFromArray [["threatASL", (AGLToASL _to) vectorAdd [60, 0, 1.5]]]];
	_runs pushBack _rec;
};
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach (_cleanup select { _x isKindOf "CAManBase" });
sleep 1;

// ============================================================================
// L1, L2: off
// ============================================================================
{
	_x params ["_recs", "_hops", "_leaderless"];
	bcombat_allow_driven_movement = _hops;
	bcombat_leaderless_cover = _leaderless;
	// A hop of 8 m from a standstill, its stop and the note of the hold can take over three seconds.
	private _given = [_recs, 6] call BCT_msRunBatch;
	{
		private _u = _x get "unit";
		private _label = _x get "label";
		private _log = ([_u] call BCT_ownerEntries) apply { [_x select 2, _x select 4, _x select 5] };
		diag_log text format ["[BCOMBAT_TEST] INFO test_leaderless_motion %1: log=%2", _label, _log];
		[[_u, "locked"] call _phases, [], format ["%1: no cap (%2)", _label, _log]] call BCT_assertEqual;
		[getForcedSpeed _u != bcombat_cover_pause_speed, format ["%1: nothing holds him by his speed", _label]] call BCT_assertTrue;
		[_log findIf { "nobody leads" in (_x select 2) || { "braked" in (_x select 2) } } < 0, format ["%1: nothing of the part (%2)", _label, _log]] call BCT_assertTrue;
		private _first = (_log select { (_x select 0) == "moving" }) param [0, ["", "", ""]];
		if (_hops && { "rest" in _label }) then {
			[_log findIf { (_x select 1) == "doStop" } >= 0, format ["%1: the hold is noted with a STOP (%2)", _label, _log]] call BCT_assertTrue;
		} else {
			[(_first select 1) == "doMove" && { ("no room to blend" in (_first select 2)) isEqualTo _hops }, format ["%1: he is given a doMove and not taken over (%2)", _label, _log]] call BCT_assertTrue;
		};
		if (!_hops) then {
			// The ordinary limit is 10 s.
			[[{ !([_u] call bcombat_fnc_cover_moving) }, 12, 0.1] call BCT_waitUntil, format ["%1: the cover is given up", _label]] call BCT_assertTrue;
			_log = ([_u] call BCT_ownerEntries) apply { [_x select 2, _x select 4, _x select 5] };
			[(_log findIf { (_x select 0) == "abandoned" }) >= 0 && { (_log findIf { (_x select 0) in ["locked", "arrived", "holding"] }) < 0 }, format ["%1: given up and not held (%2)", _label, _log]] call BCT_assertTrue;
			[[getForcedSpeed _u, [_u] call bcombat_fnc_cover_locked, isNil { _u getVariable "bcombat_hop" }, _u checkAIFeature "MOVE"], [-1, false, true, true], format ["%1: nothing is left on him", _label]] call BCT_assertEqual;
		};
		[_u] call bcombat_fnc_task_clear;
	} forEach _given;
} forEach [[_off, false, 1], [_part, true, 0]];
bcombat_allow_driven_movement = true;
bcombat_leaderless_cover = 1;

// ============================================================================
// L3 to L5: on
// ============================================================================
LLM_extra = [];
private _runOn = bcombat_fnc_hop_run_on;
LLM_runOn = _runOn;
bcombat_fnc_hop_run_on = {
	private _more = _this call LLM_runOn;
	if (_more) then { LLM_extra pushBackUnique (_this select 0); };
	_more
};
// The long way takes five to six seconds.
private _given = [_on + _runs, 8] call BCT_msRunBatch;
bcombat_fnc_hop_run_on = _runOn;
{
	private _u = _x get "unit";
	private _label = _x get "label";
	private _log = ([_u] call BCT_ownerEntries) apply { [_x select 2, _x select 4, _x select 5] };
	private _left = _u distance2D (_x get "goal");
	private _leaderless = [_u] call bcombat_fnc_is_leaderless;
	diag_log text format ["[BCOMBAT_TEST] INFO test_leaderless_motion %1: %2 m off, jump=%3, extra stride=%4, still nobody leads=%5, log=%6", _label, _left toFixed 2,
		(_x getOrDefault ["jump", 0]) toFixed 2, _u in LLM_extra, _leaderless, _log];
	private _first = (_log select { (_x select 0) == "moving" }) param [0, ["", "", ""]];
	private _want = createHashMapFromArray [["L3", "from motion"], ["L4", "braked"], ["L5", " m"]] get (_label select [0, 2]);
	[(_first select 1) == "direct hop" && { _want in (_first select 2) }, format ["%1: the way he gets there (%2)", _label, _log]] call BCT_assertTrue;
	private _lock = (([_u, "locked"] call _phases) param [([_u, "locked"] call _phases) findIf { (_x select 5) == "hold" }, []]);
	[_lock param [4, ""], "forceSpeed", format ["%1: the cap holds him there (%2)", _label, _log]] call BCT_assertEqual;
	[_left <= 1.6, format ["%1: he stays at the spot (%2 m off)", _label, _left toFixed 2]] call BCT_assertTrue;
	[(_x getOrDefault ["jump", 0]) <= 0.5, format ["%1: no jump (%2 m)", _label, (_x getOrDefault ["jump", 0]) toFixed 2]] call BCT_assertTrue;
	if (_leaderless) then { [getForcedSpeed _u > 0 && { [_u] call bcombat_fnc_cover_locked }, format ["%1: still held while nobody leads", _label]] call BCT_assertTrue; };
} forEach _given;
if (_runs findIf { !(_x getOrDefault ["accepted", false]) } < 0) then { [LLM_extra isNotEqualTo [], "L5 fixture: some of these runs take the extra stride"] call BCT_assertTrue; };

// ============================================================================
// L7: no brake where a stand helps nothing
// ============================================================================
private _savedSteady = bcombat_allow_steady_travel;
{
	_x params ["_recs", "_steady"];
	bcombat_allow_steady_travel = _steady;
	private _told = [_recs, 1] call BCT_msRunBatch;
	{
		private _u = _x get "unit";
		private _label = _x get "label";
		private _entries = [_u] call BCT_ownerEntries;
		private _log = _entries apply { [_x select 2, _x select 4, _x select 5] };
		diag_log text format ["[BCOMBAT_TEST] INFO test_leaderless_motion %1: log=%2", _label, _log];
		[[_u, "locked"] call _phases, [], format ["%1: he is not braked (%2)", _label, _log]] call BCT_assertEqual;
		private _end = _entries select { (_x select 2) == "abandoned" };
		[_end isNotEqualTo [] && { ("no hop (" + (_x get "why")) in ((_end select 0) select 5) } && { ((_end select 0) select 0) - (_x get "asked") < 0.5 },
			format ["%1: his cover is given up at once, for that reason (asked at %2, %3)", _label, _x get "asked", _entries]] call BCT_assertTrue;
		[[_u] call bcombat_fnc_cover_locked, format ["%1: nothing holds him", _label]] call BCT_assertFalse;
		[_u] call bcombat_fnc_task_clear;
	} forEach _told;
} forEach [[_wont, true], [_far, false]];
bcombat_allow_steady_travel = _savedSteady;

// Direct hops are switched off under them: each is free within a second.
bcombat_allow_driven_movement = false;
sleep 1;
{
	private _u = _x get "unit";
	[[getForcedSpeed _u, [_u] call bcombat_fnc_cover_locked], [-1, false], format ["%1: free once direct hops are off", _x get "label"]] call BCT_assertEqual;
} forEach _given;
bcombat_allow_driven_movement = true;

// ============================================================================
// L6: who may be taken over
// ============================================================================
private _asked = ["L6", "run", 135, 6] call _new;
private _u = _asked get "unit";
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach [_u, _asked get "chief"];
[_u] call BCT_msRun;
private _runs6 = [{ [_u, true] call BCT_msSteady && { (toLowerANSI animationState _u) find "percmtac" < 0 } }, 20, 0.02] call BCT_waitUntil;
[_runs6, "L6 a steady run"] call BCT_assertTrue;
private _playerLed = bcombat_fnc_is_player_led;
private _answers = [];
isNil {
	private _behind = (getPosASL _u) vectorAdd [0, -6, 0];
	private _ask = { _answers pushBack ([_u, _behind] call bcombat_fnc_hop_takeover_wanted) };
	call _ask;
	[_u, _asked] call (_asked get "before");
	call _ask;
	bcombat_leaderless_cover = 0;
	call _ask;
	bcombat_leaderless_cover = 1;
	bcombat_fnc_is_player_led = { true };
	call _ask;
	bcombat_fnc_is_player_led = _playerLed;
	bcombat_allow_driven_movement = false;
	call _ask;
};
if (_runs6) then { [_answers, [true, true, false, false, false], "L6 led, nobody leads, the part off, a dead player leads, direct hops off"] call BCT_assertEqual; };

{ missionNamespace setVariable _x; } forEach _saved;
[_cleanup] call BCT_cleanup;
BCT_msBatch = nil;
LLM_extra = nil;
LLM_runOn = nil;
