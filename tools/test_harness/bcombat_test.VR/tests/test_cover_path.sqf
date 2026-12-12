// The path term of the cover score: how sheltered the run to a spot is. A soldier stands in the open with an
// enemy 120 m north. A screen wall 2 m north shelters most of a run east to wall B; wall A, south-west, is nearer
// but the run to it is open. The leash area (south of the soldier) keeps the solver off the screen's own lee, so it
// chooses between A and B.
//   R1  a run along the screen's lee earns bcombat_cover_path_shelter per metre
//   R2  an open run earns nothing, whichever way it runs: travel and the direction term already price it
//   R3  a run shorter than bcombat_cover_path_min is not priced
//   R4  the solver: without the path term A wins on travel; with it the sheltered run to B wins, and the result
//       carries the term ("path" in its terms, its score the terms' sum); R4b the same under the fight intent
//   R5  cost: one fully exposed run at the sample cap, logged

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedShelter = bcombat_cover_path_shelter;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

private _base = [3000, 6000, 0];
private _wall = {
	params ["_offset"];
	private _w = createVehicle ["Land_Stone_8m_F", _base vectorAdd _offset, [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	_w setPosATL (_base vectorAdd _offset);
	_w
};
private _screen = [[5.5, 2, 0]] call _wall;
private _wallB = [[16, 0, 0]] call _wall;
private _wallA = [[-9, -8, 0]] call _wall;

private _sub = [west, _base] call BCT_spawnUnit;
private _enemy = [east, _base vectorAdd [0, 120, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
_sub allowDamage false;
_sub disableAI "PATH";
_sub allowFleeing 0;
private _grp = group _sub;
_grp setBehaviour "COMBAT";
_grp setCombatMode "YELLOW";
private _cleanup = [_screen, _wallA, _wallB, _sub, _enemy, _grp, group _enemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_sub, _enemy];
_sub setPosATL _base;
_enemy setPosATL (_base vectorAdd [0, 120, 0]);
_sub reveal [_enemy, 4];

private _at = { AGLToASL (_base vectorAdd _this) };
private _threatASL = [0, 120, 1.5] call _at;
private _term = {
	params ["_from", "_to", ["_threat", _threatASL]];
	[_from call _at, _to call _at, _threat, _sub, _enemy] call bcombat_fnc_cover_path_term
};

// R1. Along the screen's lee, 0.5 m south of it, every sample is sheltered.
([[2.5, 0.5, 0], [9, 0.5, 0]] call _term) params ["_r1Term", "_r1Exposed"];
[_r1Exposed, 0, 0.01, "R1: a run along the screen's lee should have no exposed metres"] call BCT_assertNear;
[_r1Term, 6.5 * bcombat_cover_path_shelter, 0.01, "R1: a sheltered run should earn the give-back per metre"] call BCT_assertNear;

// R2. Open runs: 12 m square to the threat, and 20 m straight at it.
([[-30, 0, 0], [-18, 0, 0]] call _term) params ["_r2Term", "_r2Exposed"];
[_r2Exposed, 12, 0.01, "R2: an open run should be exposed all the way"] call BCT_assertNear;
[_r2Term, 0, 0.01, "R2: an open run should leave the score as travel priced it"] call BCT_assertNear;
([[-80, -30, 0], [-80, -10, 0], [-80, 15, 1.5] call _at] call _term) params ["_approachTerm", "_approachExposed"];
[_approachExposed, 20, 0.01, "R2: an open approach should be exposed all the way"] call BCT_assertNear;
[_approachTerm, 0, 0.01, "R2: an open approach should earn nothing here"] call BCT_assertNear;

// R3. A 2 m step is not priced.
[[[-30, 0, 0], [-28, 0, 0]] call _term, [0, 0], "R3: a run under the minimum should not be priced"] call BCT_assertEqual;

// R4. The solver, from the base, in a leash area that holds A's and B's lee but not the screen's.
private _placed = [{ ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }, 10, 0.1] call BCT_waitUntil;
[_placed, "fixture: the soldier should place the enemy"] call BCT_assertTrue;
private _area = [_base vectorAdd [5, -10, 0], 15, 9.8, 0, true];
private _solve = {
	_sub setPosATL _base;
	[_sub, _enemy, [25, 0], _area] call bcombat_fnc_find_cover_pos
};
private _wallOf = {
	params ["_ret"];
	if (isNil "_ret") exitWith { "nil" };
	private _p = _ret select 0;
	if ((_p distance2D _wallA) < 5) exitWith { "A" };
	if ((_p distance2D _wallB) < 5) exitWith { "B" };
	"other"
};

bcombat_cover_path_shelter = 0;
private _unpriced = call _solve;
bcombat_cover_path_shelter = _savedShelter;
[[_unpriced] call _wallOf, "A", "R4 fixture: without the path term the nearer wall A should win"] call BCT_assertEqual;

private _priced = call _solve;
[[_priced] call _wallOf, "B", "R4: with the path term the sheltered run to B should win"] call BCT_assertEqual;
if (!isNil "_priced") then {
	private _meta = _priced select 3;
	private _terms = _meta getOrDefault ["terms", createHashMap];
	private _path = _meta getOrDefault ["path", []];
	[_path isNotEqualTo [], "R4: the winner should carry its run's price"] call BCT_assertTrue;
	if (_path isNotEqualTo []) then {
		_path params ["_pTerm", "_pExposed"];
		[_terms getOrDefault ["path", -1], _pTerm, 0.01, "R4: the path term should be the run's price"] call BCT_assertNear;
		[_pExposed < 0.5 * (_base distance2D (_priced select 0)), format ["R4: most of the run to B should be sheltered (exposed %1 m)", _pExposed]] call BCT_assertTrue;
		private _sum = 0;
		{ _sum = _sum + _y; } forEach _terms;
		[_meta getOrDefault ["score", 0], _sum, 0.01, "R4: the score should be the sum of its terms, path included"] call BCT_assertNear;
	};
	diag_log format ["[BCOMBAT_TEST] INFO test_cover_path: R4 terms %1", _terms];
};

// R4b. Fight prices its finalists too: neither 2 m wall offers a stance to fire over, so it keeps the priced pick.
_sub setPosATL _base;
private _fight = [_sub, _enemy, [25, 0], _area, [], "fight"] call bcombat_fnc_find_cover_pos;
[[_fight] call _wallOf, "B", "R4b: fight should keep the sheltered run to B"] call BCT_assertEqual;

// Fixed two-wall search. Count both probes separately so a lower duration cannot hide extra rays.
private _start = diag_tickTime;
isNil {
	BCT_pathChecks = 0;
	BCT_stanceChecks = 0;
	BCT_pathFn = bcombat_fnc_cover_path_term;
	BCT_stanceFn = bcombat_fnc_cover_spot_engage_stance;
	bcombat_fnc_cover_path_term = { BCT_pathChecks = BCT_pathChecks + 1; _this call BCT_pathFn };
	bcombat_fnc_cover_spot_engage_stance = { BCT_stanceChecks = BCT_stanceChecks + 1; _this call BCT_stanceFn };
	for "_i" from 1 to 10 do {
		[_sub, _enemy, [25, 0], _area, [], "fight"] call bcombat_fnc_find_cover_pos;
	};
	bcombat_fnc_cover_path_term = BCT_pathFn;
	bcombat_fnc_cover_spot_engage_stance = BCT_stanceFn;
	diag_log format ["[BCOMBAT_TEST] INFO test_cover_path: two walls %1 ms/solve, %2 routes, %3 stances", (diag_tickTime - _start) * 100, BCT_pathChecks / 10, BCT_stanceChecks / 10];
	BCT_pathFn = nil;
	BCT_stanceFn = nil;
	BCT_pathChecks = nil;
	BCT_stanceChecks = nil;
};

// R5. Worst case: an open run long enough for the sample cap.
private _from = [-60, 20, 0] call _at;
private _to = [-25, 20, 0] call _at;
private _n = 200;
private _t0 = diag_tickTime;
isNil {
	for "_i" from 1 to _n do { [_from, _to, _threatASL, _sub, _enemy] call bcombat_fnc_cover_path_term; };
};
private _perCallMs = (diag_tickTime - _t0) * 1000 / _n;
diag_log format ["[BCOMBAT_TEST] INFO test_cover_path: R5 %1 ms per fully exposed %2-sample run", _perCallMs toFixed 3, bcombat_cover_path_samples];
[_perCallMs < 5, format ["R5: pricing one run should stay cheap (%1 ms)", _perCallMs]] call BCT_assertTrue;

bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_cover_path_shelter = _savedShelter;
[_cleanup] call BCT_cleanup;
