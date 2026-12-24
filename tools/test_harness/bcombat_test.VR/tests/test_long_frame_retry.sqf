// A soldier whose reactive move to cover an engine ATTACK dragged away looks for cover once more, 2.1 s later. One long
// frame while he waits must not lose that look, and must not bring it when its reason has gone.
//   keep     every condition still holds: he looks again, at his time
//   ended    the attack ends while he waits: he does not
//   ordered  a new order comes while he waits: he does not
//   second   asked for right after the long frame, for comparison
// The engine ATTACK and the knowledge of the enemy are stubbed, as in test_attack_cover, so that a real attack ending
// cannot decide the test.
private _base = [7350, 2560, 0];
private _enemy = [east, _base vectorAdd [0, 100, 0]] call BCT_spawnUnit;
private _men = ["keep", "ended", "ordered", "second"] apply {
	private _u = [west, _base vectorAdd [20 * (["keep", "ended", "ordered", "second"] find _x), 0, 0]] call BCT_spawnUnit;
	_u setVariable ["BCT_case", _x];
	_u
};
{
	_x allowDamage false;
	_x allowFleeing 0;
	(group _x) setCombatMode "BLUE";
	[[_x, 8] call BCT_waitUnitInit, "actor initialised"] call BCT_assertTrue;
} forEach (_men + [_enemy]);
_enemy disableAI "MOVE";
_men params ["_keep", "_ended", "_ordered", "_second"];

BCT_lfMen = _men;
BCT_lfSeen = (getPosASL _enemy) vectorAdd [0, 0, 1.5];
BCT_lfAttack = bcombat_fnc_in_engine_attack;
BCT_lfKnowledge = bcombat_fnc_get_target_knowledge;
BCT_lfCover = bcombat_fnc_evasive_cover;
BCT_lfLooks = createHashMap;
bcombat_fnc_in_engine_attack = {
	params ["_u"];
	if (_u in BCT_lfMen) exitWith { !(_u getVariable ["BCT_attackOver", false]) };
	_this call BCT_lfAttack
};
bcombat_fnc_get_target_knowledge = {
	if ((_this select 0) in BCT_lfMen) exitWith { [true, 1, 1, BCT_lfSeen] };
	_this call BCT_lfKnowledge
};
bcombat_fnc_evasive_cover = {
	params ["_u"];
	if (_u in BCT_lfMen) exitWith {
		private _case = _u getVariable "BCT_case";
		BCT_lfLooks set [_case, (BCT_lfLooks getOrDefault [_case, []]) + [[time - (_u getVariable "BCT_askedAt"), _this param [5, ""]]]];
	};
	_this call BCT_lfCover
};
private _ask = {
	params ["_u"];
	isNil {
		_u setVariable ["BCT_askedAt", time];
		_u setVariable ["bcombat_move_to_cover_checktime", time + 1];
		[_u, _enemy, "hit", (getPosATL _u) vectorAdd [0, 20, 0], true] call bcombat_fnc_cover_retry_schedule;
	};
	[!isNil { _u getVariable "bcombat_cover_retry" }, (_u getVariable "BCT_case") + " retry pending"] call BCT_assertTrue;
};

{ [_x] call _ask; } forEach [_keep, _ended, _ordered];
sleep 1;
private _lag = [0.5] call BCT_longFrame;
[_lag > 0.3, format ["the long frame put mission time behind (%1 s)", _lag]] call BCT_assertTrue;
[_second] call _ask;
_ended setVariable ["BCT_attackOver", true];
isNil {
	// The order ends the attack. Another begins at once, so that only the cancelled request can keep him from looking.
	_ordered setVariable ["BCT_attackOver", true];
	doStop _ordered;
	[group _ordered] call bcombat_fnc_owner_on_command_changed;
	_ordered setVariable ["BCT_attackOver", false];
};
[isNil { _ordered getVariable "bcombat_cover_retry" }, "a new order cancels the pending look"] call BCT_assertTrue;
sleep 2.6;

{
	private _case = _x getVariable "BCT_case";
	private _looks = BCT_lfLooks getOrDefault [_case, []];
	if (_x in [_keep, _second]) then {
		[count _looks, 1, format ["%1 looks for cover once more", _case]] call BCT_assertEqual;
		if (_looks isNotEqualTo []) then {
			(_looks select 0) params ["_after", "_trigger"];
			[_trigger, "reconsider", _case + " trigger"] call BCT_assertEqual;
			[_after >= 2.09 && { _after < 2.35 }, format ["%1 at his time (%2 s)", _case, _after]] call BCT_assertTrue;
		};
	} else {
		[_looks, [], _case + " does not look again"] call BCT_assertEqual;
	};
	[isNil { _x getVariable "bcombat_cover_retry" }, _case + " request used up"] call BCT_assertTrue;
} forEach _men;

bcombat_fnc_in_engine_attack = BCT_lfAttack;
bcombat_fnc_get_target_knowledge = BCT_lfKnowledge;
bcombat_fnc_evasive_cover = BCT_lfCover;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_lfMen", "BCT_lfSeen", "BCT_lfAttack", "BCT_lfKnowledge", "BCT_lfCover", "BCT_lfLooks"];
[_men + [_enemy]] call BCT_cleanup;
