// A squad can change machines while a soldier's behaviour is borrowed, or just after. He must not arrive stuck in AWARE.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _hc = owner HC1;
private _saved = bcombat_allow_long_strides;
bcombat_allow_long_strides = true;
// The HC must not start strides of its own, or a sample could catch one.
[{ bcombat_allow_long_strides = false }] remoteExec ["call", _hc];
{
	private _wait = _x;
	private _base = [2300 + 900 * _forEachIndex, 6900, 0];
	private _g = createGroup [west, true];
	private _team = [];
	{
		private _pos = _base vectorAdd _x;
		private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
		_u setPosATL _pos;
		_team pushBack _u;
	} forEach [[0, 0, 0], [5, -5, 0], [-5, -5, 0], [10, -10, 0]];
	{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _team;
	_g setBehaviour "COMBAT";
	private _wp = _g addWaypoint [_base vectorAdd [0, 600, 0], 0];
	_wp setWaypointType "MOVE";
	// Let the HC hear about COMBAT first, or it can keep the behaviour they spawned with.
	sleep 8;
	private _subject = objNull;
	[[{
		isNil {
			private _i = _team findIf { [_x] call bcombat_fnc_can_stride };
			if (_i >= 0) then {
				_subject = _team select _i;
				[_subject] call bcombat_fnc_stride_try;
				if (_wait < 0) then { _g setGroupOwner _hc };
			};
		};
		!isNull _subject
	}, 30, 0.02] call BCT_waitUntil, "a soldier planning before transfer"] call BCT_assertTrue;
	if (_wait >= 0) then {
		waitUntil { isNil { _subject getVariable "bcombat_stride" } };
		sleep _wait;
		_g setGroupOwner _hc;
	};
	[[{ !local _subject }, 10, 0.02] call BCT_waitUntil, "squad transferred"] call BCT_assertTrue;
	BCT_strideReply = nil;
	[[_team], {
		params ["_team"];
		private _until = time + 12;
		waitUntil { sleep 0.1; time > _until || { _team findIf { !local _x } < 0 } };
		private _arrived = _team apply { behaviour _x };
		sleep 3;
		BCT_strideReply = [_team apply { [local _x, behaviour _x] }, _arrived];
		publicVariableServer "BCT_strideReply";
	}] remoteExec ["spawn", _hc];
	[[{ !isNil "BCT_strideReply" }, 20, 0.05] call BCT_waitUntil, "HC replied"] call BCT_assertTrue;
	diag_log format ["[BCOMBAT_TEST] INFO stride transfer at %1 arrived as %2", _wait, BCT_strideReply select 1];
	[BCT_strideReply select 0, _team apply { [true, "COMBAT"] }, format ["everyone in COMBAT after a transfer at %1", _wait]] call BCT_assertEqual;
	[_team] call BCT_cleanup;
} forEach [-1, 0, 0.1, 0.3, 1];
[{ bcombat_allow_long_strides = true }] remoteExec ["call", _hc];
bcombat_allow_long_strides = _saved;
BCT_strideReply = nil;
