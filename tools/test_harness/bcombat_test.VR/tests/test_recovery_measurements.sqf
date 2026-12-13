// Known trajectories for the benchmark observers. Inject sampled inputs
// so the engine cannot make a stationary member look like a real walk.
call compile preprocessFileLineNumbers "bench\recovery.sqf";
private _p = [2370, 3470, 0];
private _north = _p vectorAdd [0, 10, 0];
private _l = [west, _p vectorAdd [10, 0, 0]] call BCT_spawnUnit;
private _u = (group _l) createUnit ["B_Soldier_F", _p, [], 0, "NONE"];
{ [[_x] call BCT_waitUnitInit, "formation fixture initialized"] call BCT_assertTrue } forEach [_l, _u];
_u doFollow _l;
[[{ [_u] call bcombat_fnc_in_formation }, 4] call BCT_waitUntil, "native follower plan established"] call BCT_assertTrue;
isNil {
	// Exclude this member for one reading, without changing its orders.
	_u setVariable ["bcombat_init_done", false];
	[[_u] call bcombat_fnc_in_formation, "unmanaged follower outside mod scope"] call BCT_assertFalse;
	[[_u] call BCB_isFollowing, "benchmark still observes the formation plan"] call BCT_assertTrue;
	_u setVariable ["bcombat_init_done", true];

	_u setPosATL _p;
	[_u, _l, _l, _north, false, 0] call BCB_sampleSlot;
	[_u, _l, _u, _p, true, 1] call BCB_sampleSlot;
	[_u, _l, _l, [], false, 3] call BCB_sampleSlot;
	[_u, _l, _l, _p, true, 4] call BCB_sampleSlot;
	[_u getVariable ["back", 0], 0, "missing slot interrupts the dwell"] call BCT_assertEqual;
	_l setPosATL ((getPosATL _l) vectorAdd [5, 0, 0]);
	[_u, _l, _l, _p, true, 7] call BCB_sampleSlot;
	[_u getVariable "forms", 2, "temporary formation split and rejoin"] call BCT_assertEqual;
	[_u getVariable "back", 1, "slot returned to stationary member"] call BCT_assertEqual;
	[_u getVariable ["walkBack", 0], 0, "no physical return"] call BCT_assertEqual;
	[_u getVariable "BCB_net", [0, 5, 10], "member, leader and slot move independently"] call BCT_assertEqual;

	[_u, _l, _l, _north, false, 8] call BCB_sampleSlot;
	_u setPosATL _north;
	[_u, _l, _l, _north, true, 9] call BCB_sampleSlot;
	[_u, _l, _l, _north, true, 12] call BCB_sampleSlot;
	[_u getVariable "walkBack", 1, "member travelled to slot"] call BCT_assertEqual;
	[_u, _l, _l, _p, false, 13] call BCB_sampleSlot;
	[_u, _u, _u, _north, false, 14] call BCB_sampleSlot;
	[isNil { _u getVariable "away" }, "promotion censors departure"] call BCT_assertTrue;
	[isNil { _u getVariable "BCB_net" }, "leader no longer contributes follower distances"] call BCT_assertTrue;

	[_u, true, true, false, 0] call BCB_sampleAdvance;
	[_u, false, true, false, 1] call BCB_sampleAdvance;
	_u setPosATL _p;
	[_u, false, true, false, 3] call BCB_sampleAdvance;
	[_u getVariable ["BCB_resumed", 0], 0, "backward motion gives no route progress"] call BCT_assertEqual;
	[_u, true, false, false, 4] call BCB_sampleAdvance;
	[_u, false, true, false, 5] call BCB_sampleAdvance;
	_u setPosATL _north;
	[_u, false, true, true, 7] call BCB_sampleAdvance;
	[_u, false, true, false, 8] call BCB_sampleAdvance;
	[_u getVariable "BCB_screened", 1, "exposure and lack of opposition interrupt shelter"] call BCT_assertEqual;
	[_u getVariable "BCB_opposed", 6, "exclude unopposed samples"] call BCT_assertEqual;
	[_u getVariable "BCB_releases", 2, "two observed releases"] call BCT_assertEqual;
	[_u getVariable "BCB_resumed", 1, "count forward gain once from latest release"] call BCT_assertEqual;
};
[[_u, _l]] call BCT_cleanup;
BCB_isFollowing = nil;
BCB_sampleSlot = nil;
BCB_sampleAdvance = nil;
BCB_afterContact = nil;
