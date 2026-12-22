// A squad that bCombat put in COMBAT on the server changes machines before the order goes back. The new owner reads the
// public record and gives the order back. A second squad goes over with the setting off on the HC and keeps it.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _hc = owner HC1;
[{
	BCT_coSaved = [bcombat_combat_order_quiet, bcombat_combat_order_settle, bcombat_allow_combat_handback];
	bcombat_combat_order_quiet = 3;
	bcombat_combat_order_settle = 3;
}] remoteExec ["call", _hc];
{
	_x params ["_label", "_base", "_allow"];
	[[_allow], { bcombat_allow_combat_handback = _this select 0 }] remoteExec ["call", _hc];
	private _g = createGroup [west, true];
	{
		private _u = _g createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "NONE"];
		_u setPosATL (_base vectorAdd _x);
		_u allowDamage false;
	} forEach [[0, 0, 0], [4, -4, 0], [-4, -4, 0]];
	{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach units _g;
	_g setBehaviour "AWARE";
	// Somewhere to go, so the order can go back, and PATH off so they stay put.
	private _wp = _g addWaypoint [_base vectorAdd [0, 900, 0], 0];
	_wp setWaypointType "MOVE";
	{ _x disableAI "PATH" } forEach units _g;
	// Let the HC hear about AWARE first.
	sleep 3;
	[leader _g, objNull] call bcombat_fnc_danger;
	[!isNil { _g getVariable "bcombat_combat_order" }, format ["%1 record kept on the server", _label]] call BCT_assertTrue;
	// The HC must hear about COMBAT before it owns them, or it keeps the behaviour it last heard of.
	sleep 3;
	_g setGroupOwner _hc;
	[[{ !local _g }, 10, 0.05] call BCT_waitUntil, format ["%1 squad transferred", _label]] call BCT_assertTrue;
	BCT_coReply = nil;
	[[_g], {
		params ["_g"];
		private _until = time + 25;
		waitUntil { sleep 0.2; time > _until || { ((units _g) findIf { combatBehaviour _x != "AWARE" }) < 0 } };
		BCT_coReply = [(units _g) apply { [local _x, combatBehaviour _x] }, !isNil { _g getVariable "bcombat_combat_order" }];
		publicVariableServer "BCT_coReply";
	}] remoteExec ["spawn", _hc];
	[[{ !isNil "BCT_coReply" }, 35, 0.1] call BCT_waitUntil, format ["%1 HC replied", _label]] call BCT_assertTrue;
	if (!isNil "BCT_coReply") then {
		private _want = [[true, "COMBAT"], [true, "AWARE"]] select _allow;
		[BCT_coReply select 0, (units _g) apply { _want }, format ["%1 orders on the HC", _label]] call BCT_assertEqual;
		[BCT_coReply select 1, !_allow, format ["%1 record on the HC", _label]] call BCT_assertEqual;
	};
	[units _g] call BCT_cleanup;
} forEach [["hand-back", [4000, 6000, 0], true], ["setting off", [4500, 6000, 0], false]];
[{
	BCT_coSaved params ["_quiet", "_settle", "_allow"];
	bcombat_combat_order_quiet = _quiet;
	bcombat_combat_order_settle = _settle;
	bcombat_allow_combat_handback = _allow;
	BCT_coSaved = nil;
}] remoteExec ["call", _hc];
BCT_coReply = nil;
