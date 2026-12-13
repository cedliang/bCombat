// Entity callbacks on both actor replicas versus one simulated effect's own event.
private _plans = [[clientOwner, false], [_peer, false], [clientOwner, true], [_peer, true]];
if (_case == "effectPilot") then { _plans resize 2 };
private _track = _case find "effectTrack" == 0;
private _early = _case find "effectTrackEarly" == 0;
private _assigned = _case in ["effectTrackEarlyParent", "effectTrackEarlyParentReverse"];
private _contact = _case in ["effectContact", "effectContactAll"];
private _natural = _assigned || { _contact } || { _case in ["effectAllNatural", "effectNatural", "effectNaturalReverse", "effectNaturalRelocated",
	"effectNaturalDefault", "effectTrackNatural", "effectTrackNaturalReverse", "effectTrackEarlyNatural"] };
private _reverse = _case in ["effectReverse", "effectNaturalReverse", "effectTrackNaturalReverse", "effectTrackEarlyParentReverse"];
private _wait = _track || { _natural } || { _case in ["effectWait", "effectWaitLong"] };
private _bothCopies = _case in ["effectAll", "effectAllNatural", "effectContactAll"];
if (_reverse) then { reverse _plans };
private _protected = !(_case in ["effectDefault", "effectNaturalDefault"]);
{
	if (_broken) exitWith {};
	_x params ["_source", "_far"];
	private _pair = _forEachIndex + 1;
	private _centre = ([[1120, 1260, 0.5], [7100, 5400, 0.5]] select _far) vectorAdd [0, 40 * (_pair - 1), 0];
	private _units = [];
	private _offsets = [[-4, 0, -0.5], [4, 0, -0.5]];
	if (_reverse) then { reverse _offsets };
	private _marks = (_offsets + [[0, 180, -0.5]]) apply { _centre vectorAdd _x };
	{
		private _u = [west, _x] call BCT_spawnUnit;
		_u disableAI "MOVE";
		_u disableAI "FIREWEAPON";
		(group _u) setCombatMode "BLUE";
		_units pushBack _u;
	} forEach _marks;
	sleep 1;
	private _owners = [clientOwner, _peer, _source];
	{ if (_x == _peer) then { (group (_units select _forEachIndex)) setGroupOwner _peer } } forEach _owners;
	private _ok = [{ (_units apply { owner _x }) isEqualTo _owners }, 14, 0.05] call BCT_waitUntil;
	[_ok, "effect owner assignments"] call BCT_assertTrue;
	if (!_ok) exitWith { _broken = true };
	sleep 1;
	private _ids = _units apply { netId _x };
	["effect", _pair, _source, _ids, _owners, _far, _protected, _centre] call BCR_log;
	// Group assignment can change an actor's position. Settle both
	// owners before checking distances on either replica.
	["place", [_pair, _ids, _owners, _protected, _marks, _bothCopies]] call _execute;
	sleep 0.7;
	["attach", [_centre, _early]] call _execute;
	sleep 0.8;
	["check"] call _execute;
	["mark", [1]] call _execute;
	[_source, "create", [_centre, !_wait, _natural, _assigned]] call _rpc;
	if (_wait) then {
		sleep ([0.7, 4] select (_case == "effectWaitLong"));
		["observe", [_track && { !_early }]] call _execute;
		[_source, "activate"] call _rpc;
	};
	sleep _window;
	["check"] call _execute;
	["mark", [-1]] call _execute;
	sleep 1;
	["check"] call _execute;
	// Validate the release queue sensor independently, after both effect checks.
	private _extra = [];
	if (_contact) then {
		["mark", [3]] call _execute;
		private _point = _centre vectorAdd [0, 30, -0.5];
		["turn", [_point]] call _execute;
		sleep 0.5;
		private _control = [east, _point] call BCT_spawnUnit;
		_control disableAI "ALL";
		_control setUnitPos "UP";
		_control setPosATL _point;
		(group _control) setCombatMode "BLUE";
		["contact", [netId _control, _point]] call _execute;
		sleep 12;
		["verify"] call _execute;
		_extra pushBack _control;
	};
	["detach"] call _execute;
	call _collect;
	[_units + _extra] call BCT_cleanup;
	sleep 0.4;
} forEach _plans;
