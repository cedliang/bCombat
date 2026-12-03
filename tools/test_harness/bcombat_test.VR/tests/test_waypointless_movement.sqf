// An isolated eight-person Zeus-style squad, with no mission waypoints.
private _leader = [west, [6000, 5000, 0]] call BCT_spawnUnit;
private _grp = group _leader;
_grp setCombatMode "YELLOW";
private _members = [];
for "_i" from 1 to 7 do {
	private _unit = _grp createUnit ["B_Soldier_F", [6000 + 2 * _i, 5000, 0], [], 0, "NONE"];
	_members pushBack _unit;
};
{ [_x] call BCT_waitUnitInit; } forEach units _grp;

private _free = _members select 0;
private _stopped = _members select 1;
private _garrison = _members select 2;
_free doFollow _leader;
doStop _stopped;
_garrison disableAI "PATH";
private _setupReady = [{ [_free] call bcombat_fnc_in_formation && { currentCommand _stopped == "STOP" } }, 3, 0.05] call BCT_waitUntil;
[_setupReady, "free follower should enter formation and stopped follower should enter STOP"] call BCT_assertTrue;

private _sound = _leader getPos [100, 90];
private _screen = createVehicle ["Land_Cargo20_blue_F", _leader getPos [50, 90], [], 0, "CAN_COLLIDE"];
private _shooter = [east, _sound] call BCT_spawnUnit;
_shooter disableAI "ALL";
_shooter setPosATL _sound;
[[_leader, _shooter] call bcombat_fnc_is_visible, "the sound source should be hidden from the leader"] call BCT_assertFalse;
[_shooter, objNull, _sound, 150] call bcombat_fnc_soundalert;
private _scouts = units _grp select { [_x] call bcombat_fnc_scout_active };
[count _scouts, 2, "a large eligible waypointless group should send two scouts"] call BCT_assertEqual;
[(_stopped in _scouts) || { _garrison in _scouts }, "stopped and garrisoned soldiers should stay put"] call BCT_assertFalse;

// Keep the designated follower available even if formation offsets made it one of the closest scouts.
// No production code ends a scout early, so end it on the record (tests may read and write it directly).
((_free getVariable ["bcombat_owner", createHashMap]) getOrDefault ["scout", createHashMap]) set ["until", -1];
_free doFollow _leader;
[{ [_free] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
private _otherScout = (_scouts - [_free, _leader]) param [0, objNull];
[_leader, _leader getPos [180, 0]] call bcombat_fnc_move_team;
[(_free getVariable ["bcombat_debug_last_move", []]) param [0, ""], "follow chase", "a free formation follower should accompany its pursuing leader"] call BCT_assertEqual;
[currentCommand _stopped, "STOP", "a chase should preserve a follower's STOP order"] call BCT_assertEqual;
[isNil { _garrison getVariable "bcombat_debug_last_move" }, "a locked follower should receive no movement orders"] call BCT_assertTrue;
if (!isNull _otherScout) then {
	[(_otherScout getVariable "bcombat_debug_last_move") select 0, "investigate", "a scout on assignment should not be recalled"] call BCT_assertEqual;
};
deleteVehicle _screen;
[(units _grp) + [_shooter]] call BCT_cleanup;
