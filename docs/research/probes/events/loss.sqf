// Independently cross the affected unit's role, the group owner and site.
// Drive one administrative state transition per fresh group, no combat scene.
private _plans = [[clientOwner, false], [_peer, false], [clientOwner, true], [_peer, true]];
private _hidden = _case in ["lossHidden", "lossHiddenReverse", "lossCreditHidden"];
private _down = _case in ["lossDown", "lossDownReverse"];
private _credit = _case in ["lossCredit", "lossCreditReverse", "lossCreditAged", "lossCreditHidden"];
private _attribution = _credit || _case == "lossControl";
private _view = _attribution || _hidden || _case in ["lossView", "lossViewReverse"];
private _reverse = _case find "Reverse" >= 0;
if (_reverse) then { reverse _plans };
{
	if (_broken) exitWith {};
	_x params ["_id", "_leader"];
	private _pair = _forEachIndex + 1;
	private _base = [[1090, 1260, 0], [7100, 5400, 0]] select (_forEachIndex mod 2);
	if (_view && { _pair > 2 }) then { _base = _base vectorAdd [0, 120, 0] };
	private _born = time;
	private _g = createGroup [west, true];
	private _units = [-5, 0, 5] apply {
		private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [_x, 0, 0], [], 0, "NONE"];
		_u disableAI "MOVE";
		_u disableAI "FIREWEAPON";
		_u
	};
	_g setCombatMode "BLUE";
	sleep 1;
	if (_id == _peer) then { _g setGroupOwner _id };
	private _ok = [{ groupOwner _g == _id && { _units findIf { owner _x != _id } < 0 }
		&& { leader _g in _units } }, 15, 0.05] call BCT_waitUntil;
	[_ok, "group owner and leader before simulated loss"] call BCT_assertTrue;
	if (!_ok) exitWith { _broken = true };
	// Give the dedicated-owned groups a comparable setup interval to
	// those that had to wait for their initial HC assignment.
	if (_case in ["lossCreditAged", "lossCreditHidden"] && { _id == clientOwner }) then { sleep 9 };
	sleep 0.8;
	private _index = _units find (leader _g);
	if (!_leader) then { _index = (_index + 1) mod 3 };
	private _ids = _units apply { netId _x };
	private _extra = [];
	private _nominee = "";
	if (_attribution) then {
		// The only additional actor is screened, inactive and server-owned.
		private _spot = _base vectorAdd [0, -80, 0];
		private _screen = createVehicle ["Land_CncWall4_F", _spot vectorAdd [0, 2, 0], [], 0, "CAN_COLLIDE"];
		_screen setDir 0;
		private _token = [east, _spot] call BCT_spawnUnit;
		_token disableAI "ALL";
		_token setUnitPos "UP";
		(group _token) setCombatMode "BLUE";
		_extra = [_screen, _token];
		_nominee = netId _token;
		["nominee", _pair, _nominee, _credit] call BCR_log;
		sleep 1;
	};
	["loss", _pair, _id, _ids, _index, _leader, _base] call BCR_log;
	{ [_x, "attach", [_pair, _ids, _index, _x == _id, _leader, _view, _base, _reverse, _hidden, _nominee, _credit]] call _rpc } forEach _both;
	sleep 0.7;
	["check"] call _execute;
	if (_down) then {
		// Check a downed but still living subject before the later loss.
		["mark", [7]] call _execute;
		[_id, "down"] call _rpc;
		sleep _window;
		["inspectDown"] call _execute;
	};
	["age", _pair, _born, time] call BCR_log;
	["mark", [1]] call _execute;
	[_id, "act"] call _rpc;
	sleep _window;
	["check"] call _execute;
	if (_view) then {
		["mark", [2]] call _execute;
		[_id, "open"] call _rpc;
		sleep _window;
		["check"] call _execute;
	};
	["mark", [-1]] call _execute;
	sleep 1;
	["check"] call _execute;
	if (_view) then {
		// Independent positive control after the closing loss check.
		["mark", [3]] call _execute;
		[_id, "contact", [_base vectorAdd [0, 29, 0]]] call _rpc;
		sleep 11;
		[_id, "verify"] call _rpc;
	};
	["detach"] call _execute;
	call _collect;
	// Let both peers finish the control cleanup before removing this
	// group. Remove the original subject last, after the other actors.
	private _subject = _units select _index;
	sleep 0.5;
	[(_units - [_subject]) + _extra] call BCT_cleanup;
	sleep 0.8;
	[[_subject]] call BCT_cleanup;
	sleep 0.3;
} forEach _plans;
