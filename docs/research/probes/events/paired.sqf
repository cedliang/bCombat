private _reverse = _case in ["reverse", "cadence"];
private _grid = switch (_case) do {
	case "pilot": { [[false, 120]] };
	case "cadence": { [[true, 120]] };
	case "relocated";
	case "grid";
	case "reverse": { [[false, 120], [true, 120], [false, 1600], [true, 1600]] };
	default { [] };
};
[_grid isNotEqualTo [], "unknown paired scene"] call BCT_assertTrue;
if (_reverse) then { reverse _grid };
private _pair = 0;
private _owners = +_both;
if (_reverse) then { reverse _owners };
{
	_x params ["_far", "_separation"];
	private _origin = [[1050, 1200, 0], [7100, 5400, 0]] select _far;
	{
		if (_broken) exitWith {};
		private _src = _x;
		private _dst = (_both - [_src]) select 0;
		_pair = _pair + 1;
		private _s = [east, _origin] call BCT_spawnUnit;
		private _l = [west, _origin vectorAdd [0, _separation, 0]] call BCT_spawnUnit;
		{
			_x disableAI "MOVE";
			_x disableAI "TARGET";
			_x disableAI "AUTOTARGET";
			(group _x) setCombatMode "BLUE";
			_x allowDamage false;
		} forEach [_s, _l];
		_s setDir 180;
		_l setDir 0;
		_l disableAI "FIREWEAPON";
		(group _l) setBehaviour "SAFE";
		sleep 1;
		(group ([_s, _l] select (_src == clientOwner))) setGroupOwner _peer;
		private _transferred = [{ owner _s == _src && { owner _l == _dst } }, 12, 0.05] call BCT_waitUntil;
		[_transferred, "pair transfer"] call BCT_assertTrue;
		if (!_transferred) exitWith { _broken = true };
		private _sid = netId _s;
		private _lid = netId _l;
		["pair", _pair, _sid, _lid, _src, _dst, _separation, _far, time] call BCR_log;
		{ [_x, "attach", [_pair, _sid, _lid, _x == _src, _reverse]] call _rpc } forEach _both;
		sleep 1.2;
		private _sample = {
			{ [_x, "check", [_x == _src]] call _rpc } forEach _both;
		};
		call _sample;
		for "_round" from 1 to _cycles do {
			if (_broken) exitWith {};
			["mark", [_round]] call _execute;
			private _reply = [_src, "act"] call _rpc;
			["stimulus", _pair, _round, _reply param [1, -1], owner _s, owner _l] call BCR_log;
			sleep _window;
			call _sample;
		};
		["mark", [-1]] call _execute;
		sleep 1;
		call _sample;
		["detach"] call _execute;
		call _collect;
		[[_s, _l]] call BCT_cleanup;
		sleep 0.3;
	} forEach _owners;
} forEach _grid;
