// A soldier at a corner claims his place and the place he comes out to, so that no squadmate goes there (lib/corner.sqf). The claims go
// when the corner is no longer his, and only then.
//   given up  The corner covers him no longer and he looks for another.
//   deleted   He is deleted while he sits there. His squad goes on.
//   moved     He joins another squad while he sits there. His claims were made in the first.
//   stopped   The hold could not end because the leader was stopped. He may still use it until its cap with Body on.
//   player    A player-led soldier takes the corner with Body on, then obeys a new order.
//   stance    A tagged Down and a displaced weak kneel keep the claims. The same Down ordered by the player ends them.
//   control   The claims stand until a tagged Down with Body off.
//   again     Something interrupts him there and he may go back to it: the claims stand meanwhile.
//   too late  The same, and until he may go back the enemy has come round.
//   aside     The same, and it has left him farther from the corner than he would go to one, though still at his cover.
private _names = ["bcombat_dev_body", "bcombat_fnc_is_player_led", "bcombat_degradation_distance", "bcombat_allow_grenades", "bcombat_allow_halt_cover", "bcombat_fnc_corner_covered"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;
private _orders = ["stop", "move", "regroup", "hold fire", "stance", "target"];
private _cases = [["given up"], ["deleted", "corner", -1], ["moved"], ["control"], ["again"], ["too late"], ["aside"], ["stopped"]];
private _lanes = [_cases + (_orders apply { [_x] }), [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{
	private _u = _x get "u";
	private _at = [_x get "origin", _x get "mirror", 5, -8] call BCT_cornerAt;
	private _mate = (group _u) createUnit ["B_Soldier_F", ASLToATL _at, [], 0, "NONE"];
	_mate allowDamage false;
	if ((_x get "label") == "stopped" || { (_x get "label") in _orders }) then {
		// An AI stand-in would give his own Engage before the order the lane is testing.
		(group _u) enableAttack false;
		_mate disableAI "PATH";
		removeAllWeapons _mate;
		(group _u) selectLeader _mate;
		_x set ["leader", _mate];
		if ((_x get "label") in _orders) then { _mate setVariable ["BCT_ccPlayer", true]; };
	} else { _mate disableAI "ALL"; };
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
bcombat_fnc_is_player_led = { (leader (_this select 0)) getVariable ["BCT_ccPlayer", false] };
private _players = _lanes select [count _cases];
private _stopped = _lanes select 7;
private _follower = _stopped get "u";
private _leader = _stopped get "leader";
doStop _leader;
[[{ leader _follower == _leader && { currentCommand _leader == "STOP" } }, 4] call BCT_waitUntil, format ["Stopped leader ready, leader %1 expected %2 command %3", leader _follower, _leader, currentCommand _leader]] call BCT_assertTrue;
isNil {
	bcombat_dev_body = false;
	{ [_x] call BCT_cornerHold; } forEach _lanes;
	[_follower, true] call bcombat_fnc_task_rejoin;
	[[_follower, "retained", ""] call bcombat_fnc_cover_field, "squad stopped", "Nobody to follow keeps the STOP"] call BCT_assertEqual;
};
[[{ [_follower] call bcombat_fnc_may_open_fire && { _players findIf { !([_x get "u"] call bcombat_fnc_may_open_fire) } < 0 } }, 3] call BCT_waitUntil, "Follower has received YELLOW"] call BCT_assertTrue;
isNil {
	[[_follower, true] call bcombat_fnc_raise_in_cover_free, "Body off refuses the retained holder"] call BCT_assertFalse;
	{
		[[_x get "u"] call bcombat_fnc_is_player_led, "Player leader in place"] call BCT_assertTrue;
		[[_x get "u", true] call bcombat_fnc_raise_in_cover_free, "Body off refuses the player squad"] call BCT_assertFalse;
	} forEach _players;
	bcombat_dev_body = true;
	[[_follower, true] call bcombat_fnc_raise_in_cover_free, "Body on admits the same hold"] call BCT_assertTrue;
};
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
		if ((_lane get "label") == "hold fire" && { (_r get "turns") == 0 }) then { continue };
		isNil {
			_lane set ["mine", _r get "reserved"];
			_lane set ["before", [_lane] call _claims];
			switch (_lane get "label") do {
				case "stopped": {
					[_u, time, time] call bcombat_fnc_cover_hold_begin;
					[_u] call bcombat_fnc_task_rejoin;
					[[_u] call bcombat_fnc_cover_owns_stop, "Expiry waits for the stopped leader"] call BCT_assertTrue;
					[[_u, true] call bcombat_fnc_raise_in_cover_free, "Expiry bars the corner"] call BCT_assertFalse;
				};
				case "stop": { doStop _u; };
				case "move": { _u doMove (_u getRelPos [15, 180]); };
				case "regroup": { _u doFollow (leader _u); };
				case "hold fire": { _u setUnitCombatMode "GREEN"; };
				case "stance": {
					// Same unitPos three times. Judge before another frame can change his stance or start a turn.
					{
						_u setUnitPosWeak "Down";
						_u setVariable ["bcombat_stance", _x];
						[toUpperANSI (unitPos _u), "DOWN", "Weak Down reached the soldier"] call BCT_assertEqual;
						[_r, _u, "hold"] call bcombat_fnc_corner_judge;
						[[_r get "state", [_lane] call _claims, toUpperANSI (unitPos _u), _u getVariable ["bcombat_stance", ""]],
							["hold", 2, "MIDDLE", "Middle"], "Keeps his corner after weak Down under " + _x] call BCT_assertEqual;
					} forEach ["Down", "Middle"];
					_u setUnitPos "DOWN";
					[_r, _u, "hold"] call bcombat_fnc_corner_judge;
					[_r getOrDefault ["result", ""], "mission stance", "Strong Down ends the routine at once"] call BCT_assertEqual;
					[toUpperANSI (unitPos _u), "DOWN", "The strong order stands"] call BCT_assertEqual;
					_u setUnitPos "AUTO";
					[toUpperANSI (unitPos _u), "AUTO", "No weak kneel left beneath the order"] call BCT_assertEqual;
					_u setUnitPos "DOWN";
				};
				case "target": { _u doTarget (_stopped get "e"); };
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
[_lanes apply { _x get "before" }, _lanes apply { 2 }, "two places are claimed at the corner"] call BCT_assertEqual;
[_lanes apply { [_x] call _claims }, _lanes apply { [0, 2] select ((_x get "label") == "control") }, "only the control keeps its corner"] call BCT_assertEqual;
[_left, "within six seconds"] call BCT_assertTrue;
[_kept, [2], "they stand while he may still go back"] call BCT_assertEqual;

isNil {
	private _control = _lanes select 3;
	private _u = _control get "u";
	private _r = _control get "record";
	bcombat_dev_body = false;
	_u setUnitPosWeak "Down";
	_u setVariable ["bcombat_stance", "Down"];
	_r call bcombat_fnc_corner_tick;
	bcombat_dev_body = true;
	[_r getOrDefault ["result", ""], "mission stance", "Body off still ends on a tagged Down"] call BCT_assertEqual;
	[[_control] call _claims, 0, "Body off releases both places"] call BCT_assertEqual;
	_u setUnitPosWeak "AUTO";
	_u setVariable ["bcombat_stance", nil];
};

{
	private _u = _x get "u";
	private _label = _x get "label";
	[[_u] call bcombat_fnc_corner_seated || { [_u] call bcombat_fnc_corner_down }, _label + " ends the player squad routine"] call BCT_assertFalse;
	if (_label in ["stop", "move", "regroup"]) then {
		[[_u, "move"] call bcombat_fnc_owner_holds, _label + " takes the movement order"] call BCT_assertFalse;
	};
	if (_label == "stop") then { [currentCommand _u, "STOP", "Player STOP stands"] call BCT_assertEqual; };
	if (_label == "stance") then { [toUpper unitPos _u, "DOWN", "Player stance stands"] call BCT_assertEqual; };
	if (_label == "target") then { [assignedTarget _u, _stopped get "e", "Player target stands"] call BCT_assertEqual; };
} forEach _players;
_leader doFollow _leader;
[[{ currentCommand _leader != "STOP" }, 3] call BCT_waitUntil, "Leader free"] call BCT_assertTrue;
[_follower] call bcombat_fnc_task_rejoin;
[[{ currentCommand _follower != "STOP" && { !([_follower, "move"] call bcombat_fnc_owner_holds) } }, 3] call BCT_waitUntil, "The follower rejoins"] call BCT_assertTrue;

[_all select { !isNull _x }] call BCT_cleanup;
{ missionNamespace setVariable _x; } forEach _saved;
bcombat_player_positions_until = -1;
