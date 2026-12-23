// Needs --hc. A soldier has bCombat's doFire order from the server when he goes to the client. While he is there his group is
// told to hold fire (BLUE). Does the old order make him shoot when he is back, and what ends it?
// Pass "engine" has bCombat off on both machines and gives the order itself. Pass "mod" uses the real fire task.
//   trip     goes and comes back               stay    never leaves, gets BLUE at the same time
//   late     never leaves, and his fire task has been over for 8 s when BLUE comes
//   + ...    the command given in his Local event on return, a second after it ("later"), or at that time to one who stayed
// The second engine pass looks for anything that ends the order without a transfer.
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 12, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _client = owner HC1;
private _was = bcombat_enable;
BCT_lhClear = {
	params ["_u", "_with"];
	switch (_with) do {
		case "doTarget": { _u doTarget objNull; };
		case "doWatch": { _u doWatch objNull; };
		case "both": { _u doTarget objNull; _u doWatch objNull; };
		case "doFire": { _u doFire objNull; };
		case "doFollow": { _u doFollow _u; };
		case "doStop": { doStop _u; };
		case "doMove": { _u doMove (_u getPos [10, 180]); };
		case "unit BLUE": { _u setUnitCombatMode "BLUE"; };
		case "suppressFor 0": { _u suppressFor 0; };
		case "forgetTarget": { (group _u) forgetTarget (_u getVariable "BCT_enemy"); };
		case "another target": { private _pad = createVehicle ["Land_HelipadEmpty_F", _u getPos [50, 180], [], 0, "CAN_COLLIDE"]; _u doFire _pad; deleteVehicle _pad; };
		case "FIREWEAPON pulse": { _u disableAI "FIREWEAPON"; _u spawn { sleep 0.5; _this enableAI "FIREWEAPON"; }; };
		case "TARGET pulse": { { _u disableAI _x } forEach ["TARGET", "AUTOTARGET"]; _u spawn { sleep 0.5; { _this enableAI _x } forEach ["TARGET", "AUTOTARGET"]; }; };
		case "out of sight": { (_u getVariable "BCT_enemy") spawn { private _p = getPosATL _this; _this setPosATL (_p vectorAdd [0, 1500, 0]); sleep 5; _this setPosATL _p; }; };
		default {};
	};
};
private _pass = {
	params ["_name", "_table", "_copies"];
	[[_name == "mod"], { params ["_on"]; bcombat_enable = _on; }] remoteExec ["call", 0];
	sleep 1;
	private _all = [];
	private _lanes = [];
	{
		_x params ["_label", "_order", "_travels", ["_with", ""], ["_later", false]];
		private _row = _forEachIndex;
		for "_i" from 1 to _copies do {
			private _at = [3000 + 60 * _i + 300 * (_row % 4), 3000 + 400 * floor (_row / 4), 0];
			private _u = [west, _at] call BCT_spawnUnit;
			private _enemy = [east, _at vectorAdd [0, 120, 0]] call BCT_spawnUnit;
			{ _x allowDamage false; } forEach [_u, _enemy];
			{ _enemy disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON", "FSM"];
			_enemy setUnitPos "UP";
			_u setDir 0;
			(group _u) setCombatMode "BLUE";
			(group _u) setBehaviour "AWARE";
			_u setVariable ["BCT_shots", 0];
			_u setVariable ["BCT_enemy", _enemy];
			_u addEventHandler ["Fired", { params ["_u"]; if (local _u) then { _u setVariable ["BCT_shots", (_u getVariable "BCT_shots") + 1]; }; }];
			if (_travels && { _with != "" } && { !_later }) then {
				_u setVariable ["BCT_with", _with];
				_u addEventHandler ["Local", { params ["_u", "_now"]; if (_now) then { [_u, _u getVariable "BCT_with"] call BCT_lhClear; }; }];
			};
			_all append [_u, _enemy];
			_lanes pushBack [_label, _u, _enemy, _order, _travels, _with, _later];
		};
	} forEach _table;
	sleep 4;
	private _report = {
		params ["_what"];
		{
			_x params ["_label", "_u", "_enemy"];
			diag_log text format ["[BCOMBAT_TEST] INFO holdfire pass=%1 at=%2 lane=%3 owner=%4 shots=%5 mode=%6 task=%7 assigned=%8 attack=%9", _name, _what, _label, [2, _client] find owner _u,
				_u getVariable "BCT_shots", unitCombatMode _u, [_u] call bcombat_fnc_task_get_name, assignedTarget _u == _enemy, getAttackTarget _u == _enemy];
			_u setVariable ["BCT_shots", 0];
		} forEach _lanes;
	};
	private _give = {
		params ["_u", "_enemy", "_order"];
		(group _u) setCombatMode "YELLOW";
		_u reveal [_enemy, 4];
		if (_order == "fire") then { _u doFire _enemy; };
		if (_order == "task") then { [_u, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_enemy, 2]] call bcombat_fnc_task_set; };
	};
	{ if ("late" in (_x select 0)) then { [_x select 1, _x select 2, _x select 3] call _give; }; } forEach _lanes;
	private _late = (_lanes select { "late" in (_x select 0) }) apply { _x select 1 };
	if (_late isNotEqualTo []) then {
		sleep 2;
		{ [_x] call bcombat_fnc_task_clear; } forEach _late;
		// Nothing of bCombat's is to start again before the test. The engine keeps the order.
		private _until = time + 8;
		waitUntil { { if ([_x] call bcombat_fnc_has_task) then { [_x] call bcombat_fnc_task_clear; }; } forEach _late; sleep 0.05; time > _until };
	};
	{ if !("late" in (_x select 0)) then { [_x select 1, _x select 2, _x select 3] call _give; }; } forEach _lanes;
	sleep 2.5;
	["ordered"] call _report;
	private _travellers = (_lanes select { _x select 4 }) apply { _x select 1 };
	{ (group _x) setGroupOwner _client; } forEach _travellers;
	[{ _travellers findIf { owner _x != _client } < 0 }, 40, 0.01] call BCT_waitUntil;
	{ [group (_x select 1), "BLUE"] remoteExec ["setCombatMode", 0]; } forEach _lanes;
	sleep 8;
	["8 s of BLUE"] call _report;
	{ (group _x) setGroupOwner 2; } forEach _travellers;
	[{ _travellers findIf { !local _x } < 0 }, 40, 0.01] call BCT_waitUntil;
	{ if (!(_x select 4) && { (_x select 5) != "" }) then { [_x select 1, _x select 5] call BCT_lhClear; }; } forEach _lanes;
	sleep 1;
	{ if (_x select 6) then { [_x select 1, _x select 5] call BCT_lhClear; }; } forEach _lanes;
	sleep 1;
	["first 2 s back"] call _report;
	sleep 18;
	["next 18 s"] call _report;
	[_all] call BCT_cleanup;
	sleep 1;
};
["engine", [
	["none trip", "", true], ["fire trip", "fire", true], ["fire stay", "fire", false],
	["stay + doTarget", "fire", false, "doTarget"], ["stay + doWatch", "fire", false, "doWatch"], ["stay + both", "fire", false, "both"],
	["stay + doFire", "fire", false, "doFire"], ["stay + doFollow", "fire", false, "doFollow"],
	["trip + both", "fire", true, "both"], ["trip + doFire", "fire", true, "doFire"],
	["trip + both later", "fire", true, "both", true], ["trip + doFire later", "fire", true, "doFire", true]
], 4] call _pass;
["engine", ["", "doStop", "doMove", "unit BLUE", "suppressFor 0", "forgetTarget", "another target", "FIREWEAPON pulse", "TARGET pulse", "out of sight"] apply { ["stay + " + _x, "fire", false, _x] }, 4] call _pass;
["mod", [["none trip", "", true], ["task trip", "task", true], ["task stay", "task", false], ["late stay", "task", false]], 4] call _pass;
[[_was], { params ["_was"]; bcombat_enable = _was; }] remoteExec ["call", 0];
