// Roadmap A2: the evade trigger rework. How far a soldier under fire may go for cover against how far away the
// threat is (bcombat_evade_travel_ratio, bcombat_evade_step), the formation leash for evasion (bcombat_fnc_leash_area),
// and the casualty trigger (bcombat_fnc_eh_casualty).
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_fnc_react_smoke;
private _savedRatio = bcombat_evade_travel_ratio;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
// No smoke throw may replace the cover reaction under test.
bcombat_fnc_react_smoke = { false };

private _cleanup = [];
private _walls = [];

private _wall = {
	params ["_pos"];
	private _w = createVehicle ["Land_Stone_8m_F", _pos, [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	_walls pushBack _w;
	_w
};
// A passive enemy, in view of nobody until revealed. _hidden: hidden and silenced, so nobody can place it.
private _enemyAt = {
	params ["_pos", ["_hidden", false]];
	private _e = [east, _pos] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "ALL";
	_e setDir 180;
	if (_hidden) then {
		_e hideObjectGlobal true;
		_e addPrimaryWeaponItem "muzzle_snds_H";
	};
	_cleanup pushBack _e;
	_e
};
// An unarmed soldier in COMBAT that moves but cannot fire back. _grp: join that group.
private _subject = {
	params ["_pos", ["_grp", grpNull], ["_mortal", false]];
	private _u = [west, _pos] call BCT_spawnUnit;
	if (!isNull _grp) then { [_u] joinSilent _grp; };
	_u setPosATL _pos;
	if (!_mortal) then { _u allowDamage false; };
	_u allowFleeing 0;
	removeAllWeapons _u;
	_u disableAI "AUTOCOMBAT";
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_cleanup pushBack _u;
	_u
};
private _sendClosePass = {
	params ["_unit", "_shooter"];
	_unit setVariable ["bcombat_suppression_time", -2];
	_unit setVariable ["bcombat_evasive_cover", nil];
	_unit setVariable ["bcombat_move_to_cover_checktime", -10];
	[_unit, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming;
};

// --- E0: the route rule itself (bcombat_fnc_cover_route_ok), threat 15 m north of the soldier, close reach 6 m.
private _from = [0, 0, 0];
private _route = [[0, 15, 0], 6];
[[_from, [0, 8, 0], _route] call bcombat_fnc_cover_route_ok, "E0: an 8 m run toward the threat should be refused"] call BCT_assertFalse;
[[_from, [0, 5, 0], _route] call bcombat_fnc_cover_route_ok, "E0: a 5 m step toward the threat (inside the close reach) should be allowed"] call BCT_assertTrue;
[[_from, [-10, 0, 0], _route] call bcombat_fnc_cover_route_ok, "E0: a 10 m run to the side should be allowed"] call BCT_assertTrue;
[[_from, [0, -12, 0], _route] call bcombat_fnc_cover_route_ok, "E0: a 12 m run away should be allowed"] call BCT_assertTrue;
[[_from, [-6, 8, 0], _route] call bcombat_fnc_cover_route_ok, "E0: a 10 m run that ends nearer the threat should be refused"] call BCT_assertFalse;
[[_from, [4, 30, 0], _route] call bcombat_fnc_cover_route_ok, "E0: a run past the threat should be refused, even though it ends as far away"] call BCT_assertFalse;
[[_from, [0, 8, 0], []] call bcombat_fnc_cover_route_ok, "E0: no rule allows any move"] call BCT_assertTrue;

// --- E1/E2: live reach. Each soldier stands in the open; the enemy is north.
// E1: the only wall stands between the soldier and an enemy 15 m away, its lee 8 m toward the enemy: refused.
private _e1 = [[7000, 7000, 0]] call _subject;
[[7000, 7009, 0]] call _wall;
private _e1Enemy = [[7000, 7015, 0]] call _enemyAt;
// E2: a wall's lee 9 m behind the soldier (away from an enemy 15 m away): taken, where the A2 cap of the first build
// refused it.
private _e2 = [[7100, 7000, 0]] call _subject;
[[7100, 6992, 0]] call _wall;
private _e2Enemy = [[7100, 7015, 0]] call _enemyAt;
// E2b: a wall's end about 7 m to the side, the enemy 12 m north: taken.
private _e2b = [[7200, 7000, 0]] call _subject;
[[7188, 6999, 0]] call _wall;
private _e2bEnemy = [[7200, 7012, 0]] call _enemyAt;

{ [[_x, 8] call BCT_waitUnitInit, "A2 reach fixture should initialize"] call BCT_assertTrue; } forEach [_e1, _e2, _e2b, _e1Enemy, _e2Enemy, _e2bEnemy];
_e1 reveal [_e1Enemy, 4];
_e2 reveal [_e2Enemy, 4];
_e2b reveal [_e2bEnemy, 4];
sleep 1;
{
	_x params ["_u", "_e"];
	[([_u, _e] call bcombat_fnc_get_threat_anchor) select 0, format ["fixture: %1 should place its enemy", _u]] call BCT_assertTrue;
} forEach [[_e1, _e1Enemy], [_e2, _e2Enemy], [_e2b, _e2bEnemy]];

private _e1Task = "";
private _e1Record = [];
private _e1bTask = "";
private _e2Task = "";
private _e2bTask = "";
private _e2bTarget = [];
isNil {
	[_e1, _e1Enemy] call _sendClosePass;
	_e1Task = [_e1] call bcombat_fnc_task_get_name;
	_e1Record = +(_e1 getVariable ["bcombat_evasive_cover", []]);
	// The same call with a close reach of 15 m does take the wall, so the route rule is what refused it.
	bcombat_evade_travel_ratio = 1;
	[_e1, _e1Enemy] call _sendClosePass;
	_e1bTask = [_e1] call bcombat_fnc_task_get_name;
	bcombat_evade_travel_ratio = _savedRatio;

	[_e2, _e2Enemy] call _sendClosePass;
	_e2Task = [_e2] call bcombat_fnc_task_get_name;
	[_e2b, _e2bEnemy] call _sendClosePass;
	_e2bTask = [_e2b] call bcombat_fnc_task_get_name;
	_e2bTarget = [_e2b] call bcombat_fnc_cover_target;
};
[_e1Task, "", "E1: an 8 m run toward an enemy 15 m away should be refused"] call BCT_assertEqual;
[_e1Record param [0, ""], "duck", "E1: with no cover in reach the soldier should get low instead"] call BCT_assertEqual;
[_e1Record param [4, ""], "Middle", "E1: unsuppressed, getting low should be a crouch"] call BCT_assertEqual;
[_e1bTask, "bcombat_fnc_task_move_to_cover", "E1b: with a 15 m close reach the same soldier should take that wall"] call BCT_assertEqual;
[_e2Task, "bcombat_fnc_task_move_to_cover", "E2: a wall 9 m behind the soldier should be taken"] call BCT_assertEqual;
[_e2bTask, "bcombat_fnc_task_move_to_cover", "E2b: a wall about 7 m to the side should be taken"] call BCT_assertEqual;
[_e2bTarget isNotEqualTo [] && { _e2bTarget distance2D _e2bEnemy >= 0.8 * (_e2b distance2D _e2bEnemy) }, format ["E2b: the spot should not close on the enemy (target=%1)", _e2bTarget]] call BCT_assertTrue;
[[_e1, _e2, _e2b, _e1Enemy, _e2Enemy, _e2bEnemy]] call BCT_cleanup;

// --- E6: nowhere to go. A soldier in open ground with an enemy 20 m away crouches, and drops prone when badly
// suppressed. A mission stance order is left alone.
private _e6 = [[7000, 7400, 0]] call _subject;
private _e6Enemy = [[7000, 7420, 0]] call _enemyAt;
{ [[_x, 8] call BCT_waitUnitInit, "A2 duck fixture should initialize"] call BCT_assertTrue; } forEach [_e6, _e6Enemy];
_e6 reveal [_e6Enemy, 4];
sleep 1;
_e6 setUnitPos "UP";
[{ stance _e6 == "STAND" }, 3, 0.05] call BCT_waitUntil;
_e6 setUnitPos "AUTO";
[_e6, _e6Enemy] call _sendClosePass;
[(_e6 getVariable ["bcombat_evasive_cover", []]) param [4, ""], "Middle", "E6: in open ground the soldier should choose a crouch"] call BCT_assertEqual;
[[_e6] call bcombat_fnc_task_get_name, "", "E6: with nowhere to go there should be no cover move"] call BCT_assertEqual;
private _crouched = [{ stance _e6 in ["CROUCH", "PRONE"] }, 3, 0.05] call BCT_waitUntil;
[_crouched, format ["E6: the soldier should get low (stance=%1)", stance _e6]] call BCT_assertTrue;
_e6 setVariable ["bcombat_suppression_level", 60];
[_e6, _e6Enemy] call _sendClosePass;
[(_e6 getVariable ["bcombat_evasive_cover", []]) param [4, ""], "Down", "E6: badly suppressed, the soldier should choose prone"] call BCT_assertEqual;
[_e6] call bcombat_fnc_suppression_end;
_e6 setUnitPos "UP";
[_e6, _e6Enemy] call _sendClosePass;
private _ordered = _e6 getVariable ["bcombat_evasive_cover", []];
[_ordered param [0, ""], "", format ["E6: under a mission stance order the soldier should not duck (record=%1)", _ordered]] call BCT_assertEqual;
_e6 setUnitPos "AUTO";
[[_e6, _e6Enemy]] call BCT_cleanup;

// --- E3: the leash for evasion.
private _lead = [[7400, 7000, 0]] call _subject;
private _mate = [[7405, 7000, 0], group _lead] call _subject;
{ [[_x, 8] call BCT_waitUnitInit, "A2 leash fixture should initialize"] call BCT_assertTrue; } forEach [_lead, _mate];
_mate doFollow _lead;
private _following = [{ currentCommand _mate == "" || { [_mate] call bcombat_fnc_in_formation } }, 6, 0.1] call BCT_waitUntil;
[_following, "fixture: the member should follow its formation"] call BCT_assertTrue;
private _area = [_mate, "evade"] call bcombat_fnc_leash_area;
[count _area, 5, "E3: a formation member's evasion should have a leash"] call BCT_assertEqual;
if (count _area == 5) then {
	[_area select 1, bcombat_evade_slot_radius, "E3: the leash should be the slot radius"] call BCT_assertEqual;
	[((_area select 0) distance2D (formationPosition _mate)) < 1, "E3: the leash should be centred on the slot"] call BCT_assertTrue;
};
[[_lead, "evade"] call bcombat_fnc_leash_area, [], "E3: a leader has no slot to be leashed to"] call BCT_assertEqual;
[count ([_mate, "fight"] call bcombat_fnc_leash_area), 0, "E3: the slot leash is for evasion only"] call BCT_assertEqual;
_mate doMove [7420, 7020, 0];
[[{ currentCommand _mate == "MOVE" && { !([_mate] call bcombat_fnc_in_formation) } }, 3, 0.05] call BCT_waitUntil, "fixture: the member should take the ordered move"] call BCT_assertTrue;
[[_mate, "evade"] call bcombat_fnc_leash_area, [], "E3: a member with an order of its own is bounded by that order, not its slot"] call BCT_assertEqual;
private _wp = (group _lead) addWaypoint [[7400, 7050, 0], 0];
_wp setWaypointType "HOLD";
_wp setWaypointCompletionRadius 30;
(group _lead) setCurrentWaypoint _wp;
_mate doFollow _lead;
sleep 0.5;
private _holdArea = [_mate, "evade"] call bcombat_fnc_leash_area;
[(_holdArea param [1, -1]) == 30 && { ((_holdArea select 0) distance2D [7400, 7050, 0]) < 1 }, format ["E3: a HOLD waypoint's area should win over the slot (got %1)", _holdArea]] call BCT_assertTrue;
[[_lead, _mate]] call BCT_cleanup;

// --- E4: the casualty trigger. One squad: a victim, a mate 6 m from it, a mate 25 m from it, each mate in the open
// with a wall's lee 5 m behind it, and the killer 60 m north.
private _victim = [[7600, 7000, 0], grpNull, true] call _subject;
private _grp4 = group _victim;
private _near = [[7606, 7000, 0], _grp4] call _subject;
private _far = [[7625, 7000, 0], _grp4] call _subject;
[[7606, 6996, 0]] call _wall;
[[7625, 6996, 0]] call _wall;
private _killer = [[7610, 7060, 0]] call _enemyAt;
{ [[_x, 8] call BCT_waitUnitInit, "A2 casualty fixture should initialize"] call BCT_assertTrue; } forEach [_victim, _near, _far, _killer];
{ _x disableAI "MOVE"; _x reveal [_killer, 4]; } forEach [_near, _far];
sleep 1;
{ _x enableAI "MOVE"; } forEach [_near, _far];
_victim setDamage [1, true, _killer, _killer];
private _nearMoved = [{ ([_near] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }, 2, 0.02] call BCT_waitUntil;
[_nearMoved, "E4: a mate 6 m from a killed squadmate should evade"] call BCT_assertTrue;
[([_near, "requested"] call BCT_ownerLastEntry) param [3, ""], "casualty", "E4: the decision log should name the casualty as the trigger"] call BCT_assertEqual;
[[_far] call bcombat_fnc_task_get_name, "", "E4: a mate 25 m away should not react to the casualty"] call BCT_assertEqual;
[[_victim, _near, _far, _killer]] call BCT_cleanup;

// E5: no reaction to a killer the mate cannot place, or to a friendly's fire.
private _victim5 = [[7800, 7000, 0], grpNull, true] call _subject;
private _grp5 = group _victim5;
private _mate5 = [[7806, 7000, 0], _grp5] call _subject;
[[7806, 6996, 0]] call _wall;
private _hiddenKiller = [[7810, 7060, 0], true] call _enemyAt;
private _victim6 = [[7810, 7001, 0], _grp5, true] call _subject;
private _friendly = [west, [7830, 7030, 0]] call BCT_spawnUnit;
_friendly allowDamage false;
_friendly disableAI "ALL";
_cleanup pushBack _friendly;
{ [[_x, 8] call BCT_waitUnitInit, "A2 no-casualty fixture should initialize"] call BCT_assertTrue; } forEach [_victim5, _mate5, _hiddenKiller, _victim6, _friendly];
sleep 1;
[([_mate5, _hiddenKiller] call bcombat_fnc_get_threat_anchor) select 0, "fixture: the hidden killer should be unplaced"] call BCT_assertFalse;
_victim5 setDamage [1, true, _hiddenKiller, _hiddenKiller];
sleep 0.5;
[[_mate5] call bcombat_fnc_task_get_name, "", "E5: a killer the mate cannot place should not move it"] call BCT_assertEqual;
_victim6 setDamage [1, true, _friendly, _friendly];
sleep 0.5;
[[_mate5] call bcombat_fnc_task_get_name, "", "E5: a friendly's fire should not move it"] call BCT_assertEqual;

[_cleanup] call BCT_cleanup;
{ deleteVehicle _x; } forEach _walls;
bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_fnc_react_smoke = _savedSmoke;
bcombat_evade_travel_ratio = _savedRatio;
bcombat_player_positions_until = -1;
