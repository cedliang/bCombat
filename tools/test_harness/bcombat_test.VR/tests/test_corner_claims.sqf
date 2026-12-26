// A soldier at a corner claims his place and the place he comes out to, so that no squadmate goes there (lib/corner.sqf). The claims go
// when the corner is no longer his, and only then.
//   given up  The corner covers him no longer and he looks for another.
//   deleted   He is deleted while he sits there. His squad goes on.
//   moved     He joins another squad while he sits there. His claims were made in the first.
//   control   Nothing happens: the claims stand.
//   again     Something interrupts him there and he may go back to it: the claims stand meanwhile.
//   too late  The same, and until he may go back the enemy has come round.
//   aside     The same, and it has left him farther from the corner than he would go to one, though still at his cover.
private _names = ["bcombat_degradation_distance", "bcombat_allow_grenades", "bcombat_allow_halt_cover", "bcombat_fnc_corner_covered"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;
private _lanes = [[["given up"], ["deleted", "corner", -1], ["moved"], ["control"], ["again"], ["too late"], ["aside"]], [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{
	private _u = _x get "u";
	private _at = [_x get "origin", _x get "mirror", 5, -8] call BCT_cornerAt;
	private _mate = (group _u) createUnit ["B_Soldier_F", ASLToATL _at, [], 0, "NONE"];
	_mate disableAI "ALL";
	_mate allowDamage false;
	_x set ["squad", group _u];
	_all append ([_u, _x get "e", _mate] + (_x get "things"));
	[[_u, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
} forEach _lanes;
private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, "every soldier kneels under his STOP"] call BCT_assertTrue;

BCT_ccCovered = bcombat_fnc_corner_covered;
bcombat_fnc_corner_covered = {
	if ((_this select 2) getVariable ["BCT_ccOpen", false]) exitWith { false };
	_this call BCT_ccCovered
};
{ [_x] call BCT_cornerHold; } forEach _lanes;
// The claims of the routine that are still there, by the places themselves.
private _claims = {
	params ["_lane"];
	private _there = ((_lane get "squad") getVariable ["bcombat_cover_blacklist", []]) apply { _x select 0 };
	count ((_lane getOrDefault ["mine", []]) select { private _at = _x; (_there findIf { _x isEqualRef _at }) >= 0 })
};
private _again = _lanes select 4;
private _kept = [];
// He goes back with claims made anew.
private _look = { if ("before" in _again && { ((_again get "record") get "state") in ["away", "watch"] }) then { _kept pushBackUnique ([_again] call _claims); }; };
private _seated = [{
	call _look;
	{
		private _lane = _x;
		if ("before" in _lane) then { continue };
		private _u = _lane get "u";
		private _r = _lane get "record";
		if (isNil "_r" || { (_r get "state") != "hold" }) then { continue };
		isNil {
			_lane set ["mine", _r get "reserved"];
			_lane set ["before", [_lane] call _claims];
			switch (_lane get "label") do {
				case "given up": { _u setVariable ["BCT_ccOpen", true]; };
				case "deleted": { deleteVehicle _u; };
				case "again": { [_r, "grenade"] call bcombat_fnc_corner_give_way; };
				case "too late": { [_r, "grenade"] call bcombat_fnc_corner_give_way; _u setVariable ["BCT_ccOpen", true]; };
				case "aside": { [_r, "grenade"] call bcombat_fnc_corner_give_way; _u setPosASL ([_lane get "origin", _lane get "mirror", -3, -2.6] call BCT_cornerAt); };
				case "moved": { private _new = createGroup [west, true]; [_u] joinSilent _new; [_r, "test"] call bcombat_fnc_corner_end; };
			};
		};
	} forEach _lanes;
	_lanes findIf { !("before" in _x) } < 0
}, 40, 0.02] call BCT_waitUntil;
[_seated, "every soldier has sat at his corner. " + str (_lanes apply { [_x] call BCT_cornerState })] call BCT_assertTrue;
private _left = [{
	call _look;
	(_lanes findIf { (_x get "label") != "control" && { ([_x] call _claims) > 0 } }) < 0
}, 6, 0.05] call BCT_waitUntil;
{ diag_log text format ["[BCT_CORNER] claims %1: %2 before, %3 now, %4", _x get "label", _x get "before", [_x] call _claims, (_x get "record") get "state"]; } forEach _lanes;
[_lanes apply { _x get "before" }, [2, 2, 2, 2, 2, 2, 2], "two places are claimed at the corner"] call BCT_assertEqual;
[_lanes apply { [_x] call _claims }, [0, 0, 0, 2, 0, 0, 0], "the claims go with the corner: given up, deleted, moved, control, again, too late, aside"] call BCT_assertEqual;
[_left, "within six seconds"] call BCT_assertTrue;
[_kept, [2], "they stand while he may still go back"] call BCT_assertEqual;

[_all select { !isNull _x }] call BCT_cleanup;
{ missionNamespace setVariable _x; } forEach _saved;
bcombat_player_positions_until = -1;
