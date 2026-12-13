// Quiet VR controls derived from the knowledge study. Only the owner supplies
// a scripted cue. For passive sight the coordinator removes one screen.
private _reverse = _case find "Reverse" >= 0;
private _hold = _case in ["contactsHold", "contactsHoldReverse", "contactsExpiry"];
private _reset = _case in ["contactsReset", "contactsResetReverse"];
private _late = _case in ["contactsLate", "contactsRepeat", "contactsWait"];
private _decay = _late || _case == "contactsDecay";
private _follow = _case in ["contactsFollow", "contactsFollowReverse"];
private _neutral = _case find "contactsNeutral" == 0;
private _hcSubject = _case in ["contactsHC", "contactsHCReverse"];
private _quiet = _case == "contactsSplitQuiet";
private _split = _quiet || { _case in ["contactsSplit", "contactsSplitReverse"] };
private _plans = [[false, clientOwner], [false, _peer], [true, clientOwner], [true, _peer]];
if (_case in ["contactsExpiry", "contactsNeutralForget", "contactsNeutralWait"] || _reset || _decay) then {
	_plans resize 2;
};
if (_reverse) then { reverse _plans };
{
	if (_broken) exitWith {};
	_x params ["_flag", "_id"];
	private _passive = _split || _flag;
	private _pair = _forEachIndex + 1;
	private _cx = 2200 + 4000 * (_forEachIndex mod 2);
	private _cy = 2200 + 4000 * floor (_forEachIndex / 2);
	private _point = [_cx, _cy + 34, 1.5];
	private _g = createGroup [west, true];
	private _screens = [];
	private _observers = [];
	private _marks = [];
	{
		private _wall = createVehicle ["Land_CncWall4_F", [_cx + _x * 0.9412, _cy + 2, 0], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_screens pushBack _wall;
		private _spot = [_cx + _x, _cy, 0];
		_marks pushBack _spot;
		private _u = _g createUnit ["B_Soldier_F", _spot, [], 0, "NONE"];
		_u disableAI "MOVE";
		_u disableAI "FIREWEAPON";
		_u setUnitPos "UP";
		_u setDir (_u getDir _point);
		_observers pushBack _u;
	} forEach [-9, 9];
	_g setCombatMode "BLUE";
	if (_reverse) then { reverse _observers; reverse _screens; reverse _marks };
	sleep 1;
	if (_id == _peer) then { _g setGroupOwner _id };
	private _ok = [{ groupOwner _g == _id && { _observers findIf { owner _x != _id } < 0 } }, 12, 0.05] call BCT_waitUntil;
	[_ok, "knowledge group transfer"] call BCT_assertTrue;
	if (!_ok) exitWith { _broken = true };
	private _ids = _observers apply { netId _x };
	// A newly assigned subordinate can move out from behind its screen.
	// Place on the actual owner before introducing anything to observe.
	// Let any pending movement finish before the final placement. Check it
	// while there is still no subject to observe.
	[_id, "place", [_ids, _marks, _point, _pair, false]] call _rpc;
	sleep 1;
	[_id, "place", [_ids, _marks, _point, _pair, true]] call _rpc;
	if (_broken) exitWith {};
	sleep 1;
	// With split visibility the second screen remains only on the blocked
	// machine. It must already be present before the subject exists.
	private _blocked = -1;
	if (_split) then {
		_blocked = if (_flag) then { (_both - [_id]) select 0 } else { _id };
		private _screen = (_marks select 0) vectorAdd [[1.059, -1.059] select _reverse, 4, 0];
		[_blocked, "screen", [_screen]] call _rpc;
		["split", _pair, _blocked] call BCR_log;
		sleep 0.5;
	};
	private _pos = [_cx, _cy + 34, 0];
	private _subject = if (_neutral) then {
		[civilian, _pos, "C_man_1"] call BCT_spawnUnit
	} else {
		[east, _pos] call BCT_spawnUnit
	};
	_subject disableAI "ALL";
	_subject setUnitPos "UP";
	(group _subject) setCombatMode "BLUE";
	sleep 1;
	if (_hcSubject) then {
		(group _subject) setGroupOwner _peer;
		[_peer, "subject", [_pair, netId _subject, _pos]] call _rpc;
		sleep 1;
	};
	if (_broken) exitWith {};
	["contact", _pair, _id, _ids, netId _subject, _passive, (_observers select 0) == leader _g] call BCR_log;
	{ [_x, "attach", [_pair, _ids, netId _subject, _x == _id, _marks, _quiet, _pos]] call _rpc } forEach _both;
	sleep 1;
	private _check = { { [_x, "check", [_x == _id]] call _rpc } forEach _both };
	call _check;
	if (_follow) then {
		// First establish a known subject without personal sight by member
		// zero. Then give just that member a new opportunity to see it.
		["mark", [1]] call _execute;
		if (_passive) then {
			deleteVehicle (_screens select 1);
		} else {
			[_id, "act", [4]] call _rpc;
		};
		sleep _window;
		call _check;
	};
	if (_passive || _follow) then {
		["mark", [[1, 2] select _follow]] call _execute;
		if (_quiet) then { ["idle"] call _execute };
		["opening", _pair, time] call BCR_log;
		deleteVehicle (_screens select 0);
		sleep _window;
		call _check;
	} else {
		private _train = [0.5, 1, 4, 4, 1, -1];
		// Cross repeated, lower and higher boosts after losing the flags.
		if (_reset) then { _train = [0.5, 1, -1, 1, -1, 0.5, 1, 4, -1, 4, -1, 1, 4] };
		if (_decay) then { _train = [0.5, 1, 1, 4, -1, 1, 4, -1] };
		if (_case in ["contactsRepeat", "contactsWait"]) then {
			_train = [0.5, [0.5, "wait"] select (_case == "contactsWait"), 0.5, 4, -1, 1, 4, -1];
		};
		if (_case == "contactsNeutralForget") then { _train = [-1, 4, -1] };
		if (_case == "contactsNeutralWait") then { _train = ["wait", -1, 4] };
		{
			["mark", [_forEachIndex + 1]] call _execute;
			if (_x isEqualType 0) then { [_id, "act", [_x]] call _rpc };
			private _wait = 0.8;
			if (_hold && { _forEachIndex == 2 }) then { _wait = _window };
			if (_hold && { _forEachIndex == 5 }) then { _wait = _window min 15 };
			if (_neutral && { _case != "contactsNeutral" } && { _x in [-1, "wait"] }) then { _wait = _window };
			// Move just the second boost later. Does the new callback
			// restart the observed time to loss of the knowledge flags?
			if (_late && { _forEachIndex == 0 }) then { _wait = 60 };
			if (_decay && { _forEachIndex == 1 }) then { _wait = _window };
			sleep _wait;
			call _check;
		} forEach _train;
	};
	["mark", [-1]] call _execute;
	sleep 1;
	call _check;
	["detach"] call _execute;
	call _collect;
	[_observers + _screens + [_subject]] call BCT_cleanup;
	sleep 0.3;
} forEach _plans;
