// The owner record (lib/owner.sqf), continued from test_ownership: fighting from a hold is no new order (O8).

private _cleanupUnits = [];
(call compile preprocessFileLineNumbers "tests\ownership_helpers.sqf") params ["_hold", "_assertReleasedByOrder"];

private _fightFromHold = call compile preprocessFileLineNumbers "tests\ownership_fight_helpers.sqf";


{
	_x params ["_label", "_x0", "_mode", "_aim"];
	private _fixture = [_label, _x0, 5500] call _hold;
	if (_fixture isNotEqualTo []) then {
		sleep 0.5;
		[_label, _fixture select 1, [_x0 + 4, 5545, 0], _mode, _aim, "doFollow anchor", ["none", "new order"]] call _fightFromHold;
	};
} forEach [
	["O8 member, YELLOW doFire", 3800, "YELLOW", { params ["_s", "_e"]; _s doFire _e; }],
	["O8 member, YELLOW fire task", 3900, "YELLOW", {
		params ["_s", "_e"];
		private _set = [_s, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_e, 2]] call bcombat_fnc_task_set;
		[_set, "O8 member, YELLOW fire task: the fire task should start from the hold"] call BCT_assertTrue;
	}],
	["O8 member, RED doFire", 4000, "RED", { params ["_s", "_e"]; _s doFire _e; }]
];

[_cleanupUnits] call BCT_cleanup;
