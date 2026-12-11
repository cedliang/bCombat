// Roadmap A12 part 2: one scored cover decision for every soldier under fire (lib/utility.sqf), with the advance drive
// (an engine ATTACK, a planned move), the fire's pressure (suppression, a hit), boldness and alertness as inputs.
//   U1: the direction term. At drive 0 a spot closer to the threat costs 2 per metre; at drive 1 a spot forward along
//       the heading earns up to bcombat_cover_forward_cap and one behind costs more than it did.
//   U2: pressure ramps with suppression; a hit and a request are full pressure.
//   U3: press is never above 0 without drive (the old rule: any cover found wins); with drive it rises with boldness
//       and alertness; at full pressure it sinks below any cover; the hold after a choice to press fades.
//   D1: a soldier at drive 0 (no ATTACK) under light fire still takes the cover behind him.
//   D2: a bold attacker under light fire presses on rather than backtrack to that same cover, and says "press" (so the
//       caller throws no smoke for the run he declined).
//   D3: the same attacker under heavy fire breaks off to it.
//   D4: an attacker under light fire takes cover ahead of him on his attack line.
// D1-D4 stub bcombat_fnc_in_engine_attack for their subject, so the drive does not hang on the engine's ATTACK timing
// (test_attack_cover covers the ATTACK itself); each heading is then the threat the subject perceives.
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_fnc_react_smoke;
private _savedInAttack = bcombat_fnc_in_engine_attack;
private _savedMode = bcombat_cover_mode;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
bcombat_cover_mode = 1;
bcombat_fnc_react_smoke = { false };

private _cleanup = [];

// --- U1: the direction term.
private _u = [0, 0, 0];
private _threat = [0, 100, 0];
private _fwd = [0, 10, 0];
private _back = [0, -10, 0];
private _score = {
	params ["_cand", "_drive"];
	[_u, _cand, _threat, true, "hard", "full", false, 0, false, [[], _drive, [[], _threat] select (_drive > 0)]] call bcombat_fnc_cover_score
};
[([_back, 0] call _score) - ([_fwd, 0] call _score), 20, 0.001, "U1: at drive 0, 10 m closer to the threat should cost 20"] call BCT_assertNear;
[([_fwd, 1] call _score) - ([_back, 1] call _score), 25, 0.001, "U1: at drive 1, forward 10 m should earn 10 and back 10 m cost 15"] call BCT_assertNear;
private _far = [[0, 30, 0], 1] call _score;
private _near = [[0, 10, 0], 1] call _score;
[_far < _near, format ["U1: the forward bonus should be capped, so a spot 30 m ahead (%1) scores below one 10 m ahead (%2)", _far, _near]] call BCT_assertTrue;
private _terms = createHashMap;
private _sum = [_u, _fwd, _threat, true, "hard", "full", false, 3, false, [[], 1, _threat], _terms] call bcombat_fnc_cover_score;
private _termSum = 0;
{ _termSum = _termSum + _y; } forEach _terms;
[_termSum, _sum, 0.001, format ["U1: the named terms should add up to the score (%1)", _terms]] call BCT_assertNear;

// --- U2/U3 on a live soldier (the press utility reads its disposition, alertness and suppression).
private _p = [west, [7600, 7600, 0]] call BCT_spawnUnit;
_cleanup pushBack _p;
[[_p, 8] call BCT_waitUnitInit, "U fixture should initialize"] call BCT_assertTrue;
_p setVariable ["bcombat_disposition", 0.5, true];
_p setVariable ["bcombat_alert", nil];
_p setVariable ["bcombat_cover_press_at", nil];
_p setVariable ["bcombat_suppression_level", 10];
[[_p, true, ""] call bcombat_fnc_cover_pressure, 0, 0.001, "U2: suppression 10 should be no pressure"] call BCT_assertNear;
_p setVariable ["bcombat_suppression_level", 42.5];
[[_p, true, ""] call bcombat_fnc_cover_pressure, 0.5, 0.001, "U2: suppression 42.5 should be half pressure"] call BCT_assertNear;
_p setVariable ["bcombat_suppression_level", 90];
[[_p, true, ""] call bcombat_fnc_cover_pressure, 1, 0.001, "U2: suppression 90 should be full pressure"] call BCT_assertNear;
_p setVariable ["bcombat_suppression_level", 0];
[[_p, true, "hit"] call bcombat_fnc_cover_pressure, 1, 0.001, "U2: a hit should be full pressure"] call BCT_assertNear;
[[_p, false, ""] call bcombat_fnc_cover_pressure, 1, 0.001, "U2: a request should be full pressure"] call BCT_assertNear;

[[_p, 0, 0] call bcombat_fnc_cover_press_utility, 0, 0.001, "U3: no drive, no pressure should press at 0"] call BCT_assertNear;
[([_p, 0, 0.5] call bcombat_fnc_cover_press_utility) < 0, "U3: no drive under pressure should press below 0"] call BCT_assertTrue;
private _calm = [_p, 1, 0] call bcombat_fnc_cover_press_utility;
[_calm, 32.5, 0.001, "U3: drive 1, boldness 0.5, no alertness should press at 25 + 7.5"] call BCT_assertNear;
[_p, 50, "test"] call bcombat_fnc_alert_raise;
private _alerted = [_p, 1, 0] call bcombat_fnc_cover_press_utility;
[_alerted > _calm + 4, format ["U3: alertness should raise press (%1 -> %2)", _calm, _alerted]] call BCT_assertTrue;
[([_p, 0, 1] call bcombat_fnc_cover_press_utility) <= -bcombat_cover_press_pressure, "U3: full pressure should sink press"] call BCT_assertTrue;
_p setVariable ["bcombat_alert", nil];
_p setVariable ["bcombat_cover_press_at", time];
[([_p, 1, 0] call bcombat_fnc_cover_press_utility) - _calm, bcombat_cover_press_hold, 0.5, "U3: a fresh choice to press should hold its bonus"] call BCT_assertNear;
_p setVariable ["bcombat_cover_press_at", time - bcombat_cover_press_hold_time - 1];
[[_p, 1, 0] call bcombat_fnc_cover_press_utility, _calm, 0.001, "U3: the hold should fade"] call BCT_assertNear;
_p setVariable ["bcombat_cover_press_at", time];
[[_p, 0, 0] call bcombat_fnc_cover_press_utility, 0, 0.001, "U3: the hold should not apply without drive"] call BCT_assertNear;
[([_p, 0.25, 0] call bcombat_fnc_cover_press_utility) - 0.25 * _calm, 0.25 * bcombat_cover_press_hold, 0.5, "U3: the hold should scale with the drive"] call BCT_assertNear;

// --- D1-D4: live decisions. A standing soldier 60 m south of a revealed, harmless enemy, a concrete barrier 8 m
// behind him (D1-D3) or ahead of him (D4).
private _attackers = [];
bcombat_test_decide_saved = _savedInAttack;
bcombat_test_decide_attackers = _attackers;
bcombat_fnc_in_engine_attack = {
	params [["_unit", objNull, [objNull]]];
	_unit in bcombat_test_decide_attackers || { [_unit] call bcombat_test_decide_saved }
};
private _fixture = {
	params ["_base", "_coverDy", "_bold"];
	private _barrier = createVehicle ["Land_CncBarrier_F", _base vectorAdd [0, _coverDy, 0], [], 0, "CAN_COLLIDE"];
	_barrier setDir 0;
	_cleanup pushBack _barrier;
	private _s = [west, _base] call BCT_spawnUnit;
	_s setPosATL _base;
	_s setDir 0;
	_s allowDamage false;
	_s allowFleeing 0;
	removeAllWeapons _s;
	_s disableAI "AUTOCOMBAT";
	(group _s) setBehaviour "COMBAT";
	(group _s) setCombatMode "BLUE";
	_s setVariable ["bcombat_disposition", _bold, true];
	private _e = [east, _base vectorAdd [0, 60, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "ALL";
	_e setDir 180;
	_cleanup append [_s, _e];
	[_s, _e]
};
private _decide = {
	params ["_s", "_e", "_supp", ["_trigger", ""]];
	_s setVariable ["bcombat_suppression_level", _supp];
	_s setVariable ["bcombat_alert", nil];
	_s setVariable ["bcombat_evasive_cover", nil];
	_s setVariable ["bcombat_cover_press_at", nil];
	_s setVariable ["bcombat_move_to_cover_checktime", -100];
	_s setVariable ["bcombat_cover_decision", nil];
	private _r = [_s, _e, true, false, -1, _trigger, 10] call bcombat_fnc_evasive_cover;
	[_r, _s getVariable ["bcombat_cover_decision", []]]
};
private _cases = [
	["D1", [7700, 7700, 0], -8, 0.5, false, 30, "move", "cover"],
	["D2", [7800, 7700, 0], -8, 1, true, 10, "press", "press"],
	["D3", [7900, 7700, 0], -8, 1, true, 80, "move", "cover"],
	["D4", [8000, 7700, 0], 8, 0.5, true, 10, "move", "cover"]
];
private _subjects = _cases apply { [_x select 1, _x select 2, _x select 3] call _fixture };
{ { [[_x, 8] call BCT_waitUnitInit, "D fixture should initialize"] call BCT_assertTrue; } forEach _x; } forEach _subjects;
{ (_x select 0) reveal [_x select 1, 4]; } forEach _subjects;
sleep 1;
{
	_x params ["_id", "", "", "", "_attack", "_supp", "_wantResult", "_wantWinner"];
	(_subjects select _forEachIndex) params ["_s", "_e"];
	if (_attack) then { _attackers pushBack _s; };
	([_s, _e, _supp] call _decide) params ["_r", "_note"];
	_note params [["_t", 0], ["_winner", ""], ["_scores", []], ["_cTerms", createHashMap], ["_inputs", []]];
	diag_log format ["[BCOMBAT_TEST] INFO test_cover_decide %1 -> %2 (%3) scores=%4 inputs=%5 terms=%6", _id, _winner, _r, _scores, _inputs, _cTerms];
	[_r == _wantResult && { _winner == _wantWinner }, format ["%1: should decide %2 (%3); got %4 (%5) scores=%6 inputs=%7 terms=%8", _id, _wantWinner, _wantResult, _winner, _r, _scores, _inputs, _cTerms]] call BCT_assertTrue;
	if (_id == "D4" && { _winner == "cover" }) then {
		[(_cTerms getOrDefault ["direction", 0]) > 0, format ["D4: the cover ahead should earn a direction bonus (%1)", _cTerms]] call BCT_assertTrue;
	};
	if ([_s] call bcombat_fnc_has_task) then { [_s] call bcombat_fnc_task_clear; };
} forEach _cases;

bcombat_fnc_in_engine_attack = _savedInAttack;
bcombat_test_decide_attackers = nil;
bcombat_test_decide_saved = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_fnc_react_smoke = _savedSmoke;
bcombat_cover_mode = _savedMode;
[_cleanup] call BCT_cleanup;
