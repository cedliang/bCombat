// Quiet VR controls derived from the knowledge study. Only the owner supplies
// a scripted cue. For passive sight the coordinator removes one screen.
private _reverse = _case == "contactsReverse";
private _plans = [[false, clientOwner], [false, _peer], [true, clientOwner], [true, _peer]];
if (_reverse) then { reverse _plans };
{
	if (_broken) exitWith {};
	_x params ["_passive", "_id"];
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
	private _subject = [east, [_cx, _cy + 34, 0]] call BCT_spawnUnit;
	_subject disableAI "ALL";
	_subject setUnitPos "UP";
	(group _subject) setCombatMode "BLUE";
	sleep 1;
	["contact", _pair, _id, _ids, netId _subject, _passive, (_observers select 0) == leader _g] call BCR_log;
	{ [_x, "attach", [_pair, _ids, netId _subject, _x == _id, _marks]] call _rpc } forEach _both;
	sleep 1;
	private _check = { { [_x, "check", [_x == _id]] call _rpc } forEach _both };
	call _check;
	if (_passive) then {
		["mark", [1]] call _execute;
		["opening", _pair, time] call BCR_log;
		deleteVehicle (_screens select 0);
		sleep _window;
		call _check;
	} else {
		{
			["mark", [_forEachIndex + 1]] call _execute;
			[_id, "act", [_x]] call _rpc;
			sleep 0.8;
			call _check;
		} forEach [0.5, 1, 4, 4, 1, -1];
	};
	["mark", [-1]] call _execute;
	sleep 1;
	call _check;
	["detach"] call _execute;
	call _collect;
	[_observers + _screens + [_subject]] call BCT_cleanup;
	sleep 0.3;
} forEach _plans;
