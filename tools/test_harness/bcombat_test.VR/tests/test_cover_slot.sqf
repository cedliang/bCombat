// Roadmap A2: under fire, a formation member's cover spot pays a small cost for lying far from its formation slot
// (bcombat_fnc_cover_slot_cost, bcombat_fnc_cover_slot_anchor), a term of the one cover score, so of two similar spots
// it takes the one toward its squad. A tie-breaker, not a leash.
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_fnc_react_smoke;
private _savedWeight = bcombat_cover_slot_weight;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
// No smoke throw may replace the cover reaction under test.
bcombat_fnc_react_smoke = { false };

private _cleanup = [];
private _walls = [];

// --- S0: the cost itself. Weight 0.25 per metre past 8 m from the slot.
private _slot = [0, 0, 0];
[[[5, 0, 0], _slot] call bcombat_fnc_cover_slot_cost, 0, "S0: a spot within the free radius should cost nothing"] call BCT_assertEqual;
[[[20, 0, 0], _slot] call bcombat_fnc_cover_slot_cost, 3, 0.001, "S0: a spot 20 m out should cost 0.25 x 12"] call BCT_assertNear;
[[[20, 0, 0], []] call bcombat_fnc_cover_slot_cost, 0, "S0: no slot should cost nothing"] call BCT_assertEqual;
// The cost is a term of the one cover score, so every candidate of every evaluator pays it.
private _raw = [[0, 0, 0], [20, 0, 0], [0, 50, 0], true, "hard", "full", false, 0, false] call bcombat_fnc_cover_score;
private _withSlot = [[0, 0, 0], [20, 0, 0], [0, 50, 0], true, "hard", "full", false, 0, false, [_slot]] call bcombat_fnc_cover_score;
[_raw - _withSlot, 3, 0.001, "S0: cover_score should charge the slot cost"] call BCT_assertNear;

// An unarmed soldier in COMBAT that moves but cannot fire back. _grp: join that group.
private _subject = {
	params ["_pos", ["_grp", grpNull]];
	private _u = [west, _pos] call BCT_spawnUnit;
	if (!isNull _grp) then { [_u] joinSilent _grp; };
	_u setPosATL _pos;
	_u allowDamage false;
	_u allowFleeing 0;
	removeAllWeapons _u;
	_u disableAI "AUTOCOMBAT";
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_cleanup pushBack _u;
	_u
};

// --- S1: who has a slot. A member following its formation does; its leader and a member on an order of its own do not.
private _lead = [[7400, 7000, 0]] call _subject;
_lead setDir 0;
_lead disableAI "PATH";
private _mate = [[7404, 6996, 0], group _lead] call _subject;
private _enemy = [east, [7400, 7100, 0]] call BCT_spawnUnit;
_enemy allowDamage false;
_enemy disableAI "ALL";
_enemy setDir 180;
_cleanup pushBack _enemy;
{ [[_x, 8] call BCT_waitUnitInit, "slot fixture should initialize"] call BCT_assertTrue; } forEach [_lead, _mate, _enemy];
_mate doFollow _lead;
private _following = [{ currentCommand _mate == "" || { [_mate] call bcombat_fnc_in_formation } }, 6, 0.1] call BCT_waitUntil;
[_following, "fixture: the member should follow its formation"] call BCT_assertTrue;

private _anchor = [_mate] call bcombat_fnc_cover_slot_anchor;
[count _anchor >= 2, format ["S1: a member following its formation should have a slot (got %1)", _anchor]] call BCT_assertTrue;
if (count _anchor >= 2) then {
	[_anchor distance2D (formationPosition _mate), 0, 0.5, "S1: the slot should be the member's formation position"] call BCT_assertNear;
};
[[_lead] call bcombat_fnc_cover_slot_anchor, [], "S1: a leader has no slot"] call BCT_assertEqual;

// --- S2: two walls of the same kind east and west of a member standing 16 m east of its slot, its enemy 30 m north.
// The east wall's lee is about a metre nearer, so without the slot cost it wins; with it, the west wall (toward the
// squad) wins. Positions are set in one frame so nothing moves between the setup and the searches.
private _slotNow = formationPosition _mate;
[count _slotNow >= 2, "fixture: the member should have a formation position"] call BCT_assertTrue;
private _m = [(_slotNow select 0) + 16, _slotNow select 1, 0];
private _west = createVehicle ["Land_Stone_8m_F", [(_m select 0) - 11.5, (_m select 1) - 2, 0], [], 0, "CAN_COLLIDE"];
private _east = createVehicle ["Land_Stone_8m_F", [(_m select 0) + 10.5, (_m select 1) - 2, 0], [], 0, "CAN_COLLIDE"];
{ _x setDir 0; _walls pushBack _x; } forEach [_west, _east];
_enemy setPosATL [_m select 0, (_m select 1) + 30, 0];
_mate reveal [_enemy, 4];
sleep 1;

private _with = [];
private _without = [];
private _slotUsed = [];
isNil {
	_mate setPosATL _m;
	private _threat = [_mate, _enemy] call bcombat_fnc_get_threat_anchor;
	_slotUsed = [_mate] call bcombat_fnc_cover_slot_anchor;
	private _r = [_mate, _enemy, [40, 25], [], [_threat, 40, [_slotUsed]], "evade"] call bcombat_fnc_find_cover_pos;
	if (!isNil "_r") then { _with = _r select 0; };
	bcombat_cover_slot_weight = 0;
	_r = [_mate, _enemy, [40, 25], [], [_threat, 40, [_slotUsed]], "evade"] call bcombat_fnc_find_cover_pos;
	if (!isNil "_r") then { _without = _r select 0; };
	bcombat_cover_slot_weight = _savedWeight;
};
[count _slotUsed >= 2, "fixture: the member should still have a slot when moved off it"] call BCT_assertTrue;
[_without isNotEqualTo [] && { _without distance2D _east < _without distance2D _west }, format ["S2: control: without the slot cost the nearer east wall should win (got %1)", _without]] call BCT_assertTrue;
[_with isNotEqualTo [] && { _with distance2D _west < _with distance2D _east }, format ["S2: with the slot cost the west wall, toward the squad, should win (got %1)", _with]] call BCT_assertTrue;

// S2b: the same choice through evasive cover, so the slot reaches the search from a real close pass.
private _target = [];
isNil {
	_mate setPosATL _m;
	_mate setVariable ["bcombat_suppression_time", -2];
	_mate setVariable ["bcombat_evasive_cover", nil];
	_mate setVariable ["bcombat_move_to_cover_checktime", -10];
	[_mate, _enemy, getPosATL _enemy, 1] call bcombat_fnc_bullet_incoming;
	_target = [_mate] call bcombat_fnc_cover_target;
};
[_target isNotEqualTo [] && { _target distance2D _west < _target distance2D _east }, format ["S2b: evasive cover should take the west wall (target=%1)", _target]] call BCT_assertTrue;

// --- S3: a member with an order of its own is bounded by that order, not its slot.
[_mate] call bcombat_fnc_task_clear;
_mate doMove [7420, 7020, 0];
[[{ currentCommand _mate == "MOVE" && { !([_mate] call bcombat_fnc_in_formation) } }, 3, 0.05] call BCT_waitUntil, "fixture: the member should take the ordered move"] call BCT_assertTrue;
[[_mate] call bcombat_fnc_cover_slot_anchor, [], "S3: a member on an order of its own has no slot"] call BCT_assertEqual;

[_cleanup] call BCT_cleanup;
{ deleteVehicle _x; } forEach _walls;
bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_fnc_react_smoke = _savedSmoke;
bcombat_cover_slot_weight = _savedWeight;
bcombat_player_positions_until = -1;
