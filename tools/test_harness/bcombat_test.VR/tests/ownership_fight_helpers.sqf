// 8. Fighting from a hold. For a formation member a VR probe found that doFire and doTarget,
// bCombat's fire task and its standalone suppression all leave bCombat's STOP in place: the soldier fires from
// cover and the hold runs to its end. The enemy stays in view, so under the threat-driven hold the soldier would hold
// until its cap; the case shortens the cap to 6 s, and the hold ends there ("max hold reached"), or earlier if the leader moves off ("leader moved off", or
// "covered" when a groupmate fires as it goes) or a lone leader's prior order resumes ("order resumed"). In RED an
// engine ATTACK stacks on top of doStop without clearing it (VR probe, December 2026: killing the enemy uncovers STOP
// again), so the hold stays owned across ATTACK until its normal hand-back (doFollow/doMove) clears the buried STOP
// without interrupting the fight. These units are outside the detail range, so the vanilla danger-FSM fallback may add
// its 4-8 s Stop_to_fire pause, which holds the release back.
{
	params ["_label", "_unit", "_enemyPos", "_mode", "_aim", "_handBack", "_onAttack"];

	private _eg = createGroup [east, true];
	private _en = _eg createUnit ["O_Soldier_F", _enemyPos, [], 0, "NONE"];
	_en allowDamage false;
	_en disableAI "ALL";
	removeAllWeapons _en;
	_cleanupUnits append [_en, _eg];
	(group _unit) setCombatMode _mode;
	// unitCombatMode follows the group's a moment later; bCombat fires only once both allow it.
	[{ [_unit] call bcombat_fnc_may_open_fire }, 2, 0.05] call BCT_waitUntil;
	_unit reveal [_en, 4];
	[_unit, ([_unit] call bcombat_fnc_cover_hold) param [3, time], time + 6] call bcombat_fnc_cover_hold_begin;
	[_unit, _en] call _aim;
	BCT_o8Shots = 0;
	private _fired = _unit addEventHandler ["Fired", { BCT_o8Shots = BCT_o8Shots + 1; }];

	private _until = ((([_unit] call bcombat_fnc_cover_hold) param [3, time]) max time) + bcombat_features_clock + 10;
	private _released = [{ !([_unit, "move"] call bcombat_fnc_owner_holds) }, _until - time, 0.05] call BCT_waitUntil;
	private _cmd = currentCommand _unit;
	_unit removeEventHandler ["Fired", _fired];
	private _last = [_unit] call BCT_ownerLastEntry;
	private _how = [_last param [2, ""], _last param [4, ""], _last param [5, ""]];
	// A leader who moves off ends the hold before the cap, at once when a groupmate's fire covers the way back.
	// A lone leader with a prior move resumes it once the quiet window passes ("order resumed").
	private _byExpiry = _how in [
		["released", _handBack, "max hold reached"],
		["released", _handBack, "leader moved off"],
		["released", _handBack, "covered"],
		["released", _handBack, "order resumed"]
	];
	private _byAttack = _mode == "RED" && { _how isEqualTo (["released"] + _onAttack) };
	[_released && { _byExpiry || _byAttack }, format ["%1: the hold should run to its cap, resume its order, or end on the leader moving off (cmd=%2 log=%3)", _label, _cmd, [_unit] call BCT_ownerEntries]] call BCT_assertTrue;
	if (_byAttack) then {
		[_cmd, "ATTACK", format ["%1: a soldier released by the attack should keep it", _label]] call BCT_assertEqual;
	};
	// Kill the enemy and confirm no buried STOP pops back once ATTACK finishes.
	_en allowDamage true;
	_en setDamage 1;
	private _noStrandedStop = [{ currentCommand _unit != "STOP" && { !(currentCommand _unit in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) } }, 6, 0.1] call BCT_waitUntil;
	[_noStrandedStop, format ["%1: killing the enemy must not uncover a stranded STOP (cmd=%2 log=%3)", _label, currentCommand _unit, [_unit] call BCT_ownerEntries]] call BCT_assertTrue;
	// Whether the engine fires in time is its own affair (none under load once in 10 runs), so it is only logged.
	diag_log format ["[BCOMBAT_TEST] INFO test_ownership %1: the hold ended %2; %3 shots from the hold", _label, ["by the attack", "at its cap"] select _byExpiry, BCT_o8Shots];
	BCT_o8Shots = nil;
}
