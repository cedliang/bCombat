private _migrate = _case == "migrate";
private _paths = if (_migrate) then { [[clientOwner, _peer, clientOwner]] } else { [[clientOwner], [_peer]] };
private _transfer = _case in ["transfer", "transferReverse", "transferControl", "transferCap", "transferSwapped", "transferNeutral"];
if (_transfer) then { _paths = [[clientOwner, _peer], [_peer, clientOwner]] };
// Independently reverse route order or omit a server-side speed cap on
// members whose first assigned owner will be the HC.
private _neutral = _case == "transferNeutral";
if (_case == "transferSwapped") then { reverse _paths };
private _pair = 0;
{
	if (_broken) exitWith {};
	private _path = _x;
	private _base = [3400 + 300 * _forEachIndex, 3200, 0];
	private _g = createGroup [west, true];
	private _units = [-6, 0, 6] apply {
		private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [_x, 0, 0], [], 0, "NONE"];
		if (!_neutral || { (_path select 0) == clientOwner }) then { _u forceSpeed 0 };
		_u disableAI "FIREWEAPON";
		_u
	};
	_g setCombatMode "BLUE";
	private _ids = _units apply { netId _x };
	sleep 1;
	{
		private _id = _x;
		private _first = _forEachIndex == 0;
		_pair = _pair + 1;
		if (!_first) then { ["mark", [-1]] call _execute };
		if (groupOwner _g != _id) then { _g setGroupOwner _id };
		private _ok = [{ groupOwner _g == _id && { _units findIf { owner _x != _id } < 0 } }, 12, 0.05] call BCT_waitUntil;
		[_ok, "command group transfer"] call BCT_assertTrue;
		if (!_ok) exitWith { _broken = true };
		if (_first) then {
			{ [_x, "attach", [_pair, _ids, _x == _id]] call _rpc } forEach _both;
		};
		{ [_x, "settle", [_pair, _x == _id]] call _rpc } forEach _both;
		sleep 0.8;
		["group", _pair, _id, _ids, _first, groupOwner _g] call BCR_log;
		private _other = (_both - [_id]) select 0;
		private _steps = [
			[1, "stop", _id], [1, "stop", _id], [2, "stop", _id],
			[1, "move", _id, 14], [1, "move", _id, -14], [1, "stop", _other],
			[1, "stop", _id], [2, "stop", _id], [1, "both", _id]
		];
		if (_transfer) then {
			_steps = if (_first) then {
				[[1, "move", _id, -14], [2, "move", _id, 14], [[1, 2] select (_case == "transferReverse"), "stop", _other]]
			} else { [] };
			if (_case == "transferControl" && _first) then { _steps set [2, [1, "idle", _other]] };
		};
		{
			if (_broken) exitWith {};
			_x params ["_i", "_op", "_issuer", ["_offset", 0]];
			private _trial = _forEachIndex + 1;
			private _goal = _base vectorAdd [_offset, 20, 0];
			["mark", [_trial]] call _execute;
			["order", _pair, _trial, _issuer, _i, _op, _goal, _id] call BCR_log;
			if (_case == "transferCap" && _trial == 3) then {
				// Invert the pre-existing setting on just the future owner's copy.
				[_other, "cap", [_i, [0, -1] select (_other == clientOwner)]] call _rpc;
			};
			[_issuer, "act", [_i, _op, _goal]] call _rpc;
			sleep _window;
			{ [_x, "check", [_x == _id]] call _rpc } forEach _both;
		} forEach _steps;
		if (_transfer && !_first) then {
			{
				["mark", [_forEachIndex + 1]] call _execute;
				if (_forEachIndex == 2) then { [_id, "unlock"] call _rpc };
				sleep _x;
				{ [_x, "check", [_x == _id]] call _rpc } forEach _both;
			} forEach [0.1, _window, 8];
		};
		call _collect;
	} forEach _path;
	["detach"] call _execute;
	call _collect;
	[_units] call BCT_cleanup;
	sleep 0.5;
} forEach _paths;
