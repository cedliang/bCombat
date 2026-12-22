// Exercise the command boundary on a real advancing formation. Change one
// condition at a time without allowing an engine frame between checks.
// Renewal is what a squad falls back to when long strides are off.
private _strides = bcombat_allow_long_strides;
bcombat_allow_long_strides = false;
private _base = [2300, 5100, 0];
private _g = createGroup [west, true];
private _team = [];
{
	private _pos = _base vectorAdd _x;
	private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
	_u setPosATL _pos;
	_u setDir 0;
	_team pushBack _u;
} forEach [[0,0,0], [5,-5,0], [-5,-5,0], [10,-10,0], [-10,-10,0], [15,-15,0]];
{ [[_x] call BCT_waitUnitInit, "formation member initialized"] call BCT_assertTrue } forEach _team;
private _lead = leader _g;
_g setBehaviour "COMBAT";
_g setCombatMode "YELLOW";
private _goal = _base vectorAdd [0,550,0];
private _wp = _g addWaypoint [_goal, 0];
_wp setWaypointType "MOVE";
// A missed start counts too. A single stopped sample never authorises
// replaying a point. Check renewal on the same live forward leg.
private _paused = false;
private _caught = [{
	isNil {
		private _idx = _team findIf { vectorMagnitude velocity _lead <= 1 && { [_x] call bcombat_fnc_can_refresh_formation } };
		if (_idx < 0) exitWith {};
		private _u = _team select _idx;
		_u setVariable ["bcombat_fire_time", time];
		[[_u] call bcombat_fnc_try_refresh_formation, "recent fire during a pause"] call BCT_assertFalse;
		_u setVariable ["bcombat_fire_time", nil];
		_u setVariable ["bcombat_lof_suppress_until", time + 10];
		[[_u] call bcombat_fnc_try_refresh_formation, "continuing burst"] call BCT_assertFalse;
		_u setVariable ["bcombat_lof_suppress_until", nil];
		{
			_u disableAI _x;
			[[_u] call bcombat_fnc_try_refresh_formation, "mission movement lock"] call BCT_assertFalse;
			_u enableAI _x;
		} forEach ["PATH","MOVE"];
		[_u, _lead, _goal, []] call bcombat_fnc_cover_claim_move;
		[[_u] call bcombat_fnc_try_refresh_formation, "claim takes priority during leader pause"] call BCT_assertFalse;
		[_u, "move"] call bcombat_fnc_owner_release;
		_paused = [_u] call bcombat_fnc_try_refresh_formation;
		[formLeader _u, _lead, "renewal keeps the same paused leader"] call BCT_assertEqual;
		false
	};
	_paused
}, 24, 0.05] call BCT_waitUntil;
[_caught, "at least one renewal through a pause"] call BCT_assertTrue;
private _selected = objNull;
private _ready = [{
	isNil {
		private _idx = _team findIf { vectorMagnitude velocity _lead > 1 && { [_x] call bcombat_fnc_can_refresh_formation } };
		if (_idx < 0) exitWith {};
		private _u = _team select _idx;
		_selected = _u;
		[_u != _lead && { vectorMagnitude velocity _lead > 1 }, "moving leader and distinct follower"] call BCT_assertTrue;
		[[_lead] call bcombat_fnc_try_refresh_formation, "no leader order"] call BCT_assertFalse;
		_u setVariable ["bcombat_suppression_level", 26];
		[[_u] call bcombat_fnc_try_refresh_formation, "suppressed follower"] call BCT_assertFalse;
		_u setVariable ["bcombat_suppression_level", 0];
		{
			_x setVariable ["BIS_fnc_moduleRemoteControl_owner", _lead];
			[[_u] call bcombat_fnc_try_refresh_formation, "remote control on either side"] call BCT_assertFalse;
			_x setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
			[_x, _lead, _goal, []] call bcombat_fnc_cover_claim_move;
			[[_u] call bcombat_fnc_try_refresh_formation, "cover owns movement"] call BCT_assertFalse;
			[_x, "move"] call bcombat_fnc_owner_release;
			_x forceSpeed 2;
			[[_u] call bcombat_fnc_try_refresh_formation, "nonzero mission speed cap"] call BCT_assertFalse;
			_x forceSpeed -1;
			_x disableAI "AUTOCOMBAT";
			[[_u] call bcombat_fnc_try_refresh_formation, "mission behaviour lock"] call BCT_assertFalse;
			_x enableAI "AUTOCOMBAT";
		} forEach [_u, _lead];
		// A redundant doFollow can leave both command and plan unchanged.
		// Count successful issues inside this unscheduled block only.
		private _refresh = bcombat_fnc_try_refresh_formation;
		private _calls = 0;
		bcombat_fnc_try_refresh_formation = {
			if (_this call _refresh) then { _calls = _calls + 1 };
		};
		[_u, objNull, false, true] call bcombat_fnc_try_combat_actions;
		[_u, objNull, true, false] call bcombat_fnc_try_combat_actions;
		[_calls, 0, "no refresh during a hold or a hand-back pass"] call BCT_assertEqual;
		[_u, objNull] call bcombat_fnc_try_combat_actions;
		bcombat_fnc_try_refresh_formation = _refresh;
		[_calls, 1, "one refresh in the eligible pass"] call BCT_assertEqual;
		[formLeader _u, _lead, "same formation leader"] call BCT_assertEqual;
		[((expectedDestination _lead) select 0) distance2D _goal < 3, "leader still has original group route"] call BCT_assertTrue;
		false
	};
	!isNull _selected
}, 30, 0.05] call BCT_waitUntil;
[_ready, "long combat advance admitted a refresh"] call BCT_assertTrue;

private _east = (getPosATL _lead) vectorAdd [190,0,0];
private _redirected = [{
	isNil {
		private _idx = _team findIf { [_x] call bcombat_fnc_can_refresh_formation };
		if (_idx < 0) exitWith {};
		private _u = _team select _idx;
		_wp setWaypointType "HOLD";
		[[_u] call bcombat_fnc_try_refresh_formation, "hold waypoint"] call BCT_assertFalse;
		_wp setWaypointType "MOVE";
		_wp setWaypointPosition [_east, 0];
		[[_u] call bcombat_fnc_try_refresh_formation, "changed waypoint invalidates old plan"] call BCT_assertFalse;
		false
	};
	waypointPosition _wp distance2D _east < 3
}, 25, 0.05] call BCT_waitUntil;
[_redirected, "edited a live route"] call BCT_assertTrue;
[[{ ((expectedDestination _lead) select 0) distance2D _east < 3 }, 8] call BCT_waitUntil,
	"engine accepted new route"] call BCT_assertTrue;
private _mover = objNull;
private _stopped = objNull;
private _personal = [];
private _resumed = [{
	isNil {
		private _free = _team select { [_x] call bcombat_fnc_can_refresh_formation };
		if (count _free < 2) exitWith {};
		_mover = _free select 0;
		_stopped = _free select 1;
		_personal = (getPosATL _mover) vectorAdd [-90,0,0];
		_mover doMove _personal;
		doStop _stopped;
		[[_mover] call bcombat_fnc_try_refresh_formation, "fresh personal move"] call BCT_assertFalse;
		[[_stopped] call bcombat_fnc_try_refresh_formation, "fresh stop"] call BCT_assertFalse;
		false
	};
	!isNull _mover
}, 30, 0.05] call BCT_waitUntil;
[_resumed, "new route admitted followers again"] call BCT_assertTrue;
if (!_resumed) exitWith { [_team] call BCT_cleanup; bcombat_allow_long_strides = _strides };
sleep 5;
[((expectedDestination _mover) select 0) distance2D _personal < 3, "personal destination survives maintenance"] call BCT_assertTrue;
[currentCommand _stopped, "STOP", "stopped member remains stopped"] call BCT_assertEqual;
[[_mover] call bcombat_fnc_try_refresh_formation, "settled personal move"] call BCT_assertFalse;
[_team] call BCT_cleanup;

// A supplied assignment can stay in place behind a solid screen.
// Opening the lane to the same perceived point must protect it again.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _pair = [[2100, 4700, 0]] call BCT_screened;
_pair params ["_observer", "_actor", "_screen"];
_observer reveal [_actor, 4];
_observer doTarget _actor;
private _blind = [{
	assignedTarget _observer == _actor && { !([_observer] call bcombat_fnc_formation_engaged) }
}, 7, 0.05] call BCT_waitUntil;
[_blind, format ["assignment without a view may travel, focus %1 knowledge %2", getAttackTarget _observer,
	_observer targetKnowledge _actor]] call BCT_assertTrue;
deleteVehicle _screen;
[[{ assignedTarget _observer == _actor && { [_observer] call bcombat_fnc_formation_engaged } }, 3, 0.05] call BCT_waitUntil,
	"same assignment with a clear lane stays engaged"] call BCT_assertTrue;
[_pair] call BCT_cleanup;
call BCT_endEvidence;
bcombat_allow_long_strides = _strides;
