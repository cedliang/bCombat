// Where a run to cover stops (dev feature Body; bcombat_fnc_hop_run_on in lib/hop.sqf). Arma moves a distant soldier in
// strides of 0.76 m upright and 0.57 m crouched, so his run can end up to half a metre short of the spot and leave him beside his cover.
//   S1: The comparison itself, with a soldier put 1.3 m before the spot: he takes one more stride where the stop now is open
//       and the next one screened. Not where both are screened or both open, where the stop is no more than 0.15 m short, where something
//       stands in the way, where nobody named a threat, or with the part switched off.
//   S2: Runs of six lengths along a low barrier whose near end is at the spot, the threat beside it. With the part off at
//       least one of them ends in the open, with it on none does, and none runs far past the spot.
//   S3: The same for the ordinary crouched hop, whose part has a switch of its own. With the dev feature off nobody hands
//       him a threat to choose against.

call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";
private _savedDetail = bcombat_degradation_distance;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_direct_hop;
private _savedSides = +bcombat_allowed_sides;
private _savedDev = bcombat_dev_body;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = true;
bcombat_allowed_sides = [west];
bcombat_dev_body = true;

private _base = [6440, 2600, 0];
private _cleanup = [];
// A barrier along his way, 1 m to the east of _spot, that begins _inside metres before it.
private _wallAt = {
	params ["_spot", "_inside"];
	private _wall = createVehicle ["Land_CncBarrier_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
	_cleanup pushBack _wall;
	_wall setDir 90;
	(boundingBoxReal _wall) params ["_mn", "_mx"];
	_wall setPosATL (_spot vectorAdd [1, ((_mx select 0) - (_mn select 0)) / 2 - _inside, 0]);
	_wall
};
private _open = {
	params ["_u", "_threat"];
	!(([getPosASL _u, 0.6, _threat, _u, objNull] call bcombat_fnc_close_cover_probe) select 0)
};

// ============================================================================
// S1: the comparison
// ============================================================================
private _man = [_base vectorAdd [-40, 0, 0], "stand"] call BCT_msRunner;
_cleanup pushBack _man;
[[_man, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
_man disableAI "ALL";
private _spot = _base vectorAdd [-40, 1.3, 0];
private _wall = [_spot, 0.3] call _wallAt;
private _block = createVehicle ["Land_CncBarrier_F", _base vectorAdd [-40, -30, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _block;
private _threat = (AGLToASL _spot) vectorAdd [60, 0, 1.5];
private _hop = createHashMapFromArray [["slide", 0.85], ["dest", AGLToASL _spot], ["boxes", []], ["screen", [_threat, objNull]]];
private _askOn = {
	params [["_dist", 1.3], ["_stride", 0.76]];
	_man setPosATL (_spot vectorAdd [0, -_dist, 0]);
	_hop set ["boxes", [_man, _spot, 8] call bcombat_fnc_hop_boxes_collect];
	[_man, _hop, _dist, _stride] call bcombat_fnc_hop_run_on
};
sleep 0.2;
isNil {
	[[] call _askOn, "S1 this stop is beside the barrier, the next one behind it"] call BCT_assertTrue;
	[[0.95] call _askOn, "S1 0.1 m short is the spot"] call BCT_assertFalse;
	[[1.3, 0.05] call _askOn, "S1 a soldier moved every frame has no stride to choose"] call BCT_assertFalse;
	bcombat_hop_stop_screened = false;
	private _off = [] call _askOn;
	bcombat_hop_stop_screened = true;
	[_off, "S1 the part switched off"] call BCT_assertFalse;
	_hop deleteAt "screen";
	private _none = [] call _askOn;
	_hop set ["screen", [_threat, objNull]];
	[_none, "S1 no threat named"] call BCT_assertFalse;
};
{
	_x params ["_label", "_thing", "_at", "_want"];
	private _was = getPosATL _thing;
	_thing setPosATL (_was vectorAdd _at);
	sleep 0.2;
	private _got = false;
	isNil { _got = [] call _askOn; };
	_thing setPosATL _was;
	[_got, _want, format ["S1 %1", _label]] call BCT_assertEqual;
	sleep 0.1;
} forEach [
	["both stops screened", _wall, [0, -0.6, 0], false],
	["both stops open", _wall, [0, 4, 0], false],
	["something stands just past the spot", _block, [0, 31.8, 0], false],
	["the same again with the way free", _block, [0, 0, 0], true]
];

// ============================================================================
// S2: runs along a barrier
// ============================================================================
private _runs = [];
for "_i" from 0 to 5 do {
	private _from = _base vectorAdd [0, 24 * _i, 0];
	private _dist = 7.9 + 0.13 * _i;
	private _to = _from vectorAdd [0, _dist, 0];
	[_to, 0.3] call _wallAt;
	private _u = [_from, "stand"] call BCT_msRunner;
	_u allowDamage false;
	_cleanup pushBack _u;
	private _point = (AGLToASL _to) vectorAdd [60, 0, 1.5];
	_runs pushBack [_u, _from, _dist, _point];
};
{ [[_x select 0, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _runs;
{
	_x params ["_case", "_on"];
	private _upright = _case == "S2";
	bcombat_hop_upright_start = _upright;
	bcombat_hop_stop_screened = _on || { !_upright };
	bcombat_hop_stop_screened_any = _on;
	private _recs = _runs apply {
		_x params ["_u", "_from", "_dist", "_point"];
		_u setPosATL _from;
		_u setDir 0;
		_u setUnitPosWeak "AUTO";
		_u setVariable ["bcombat_stance", nil];
		createHashMapFromArray [["label", format ["%3 %1 m, %2", _dist toFixed 2, ["off", "on"] select _on, _case]], ["unit", _u], ["bearing", 0], ["dist", _dist], ["meta", createHashMapFromArray [["threatASL", _point]]]]
	};
	sleep 1;
	[_recs, 7] call BCT_msRunBatch;
	private _bare = 0;
	{
		private _rec = _x;
		private _u = _rec get "unit";
		private _point = (_runs select _forEachIndex) select 3;
		private _hop = _rec getOrDefault ["hop", createHashMap];
		private _past = ((getPosATL _u) select 1) - ((_rec get "goal") select 1);
		private _isOpen = [_u, _point] call _open;
		if (_isOpen) then { _bare = _bare + 1; };
		diag_log text format ["[BCOMBAT_TEST] INFO test_screened_stop %1: result=%2 past the spot %3 m, open=%4", _rec get "label", _hop getOrDefault ["result", "none"], _past toFixed 2, _isOpen];
		[["kneel" in _hop, _hop getOrDefault ["result", ""], "screen" in _hop], [_upright, "arrived", _on || { _upright }], format ["%1: the run ends at the spot", _rec get "label"]] call BCT_assertEqual;
		// The extra stride is up to 0.61 m past the spot, and one stop in seventy takes hold a stride of 0.79 m late.
		if (_on) then { [abs _past <= 1.5, format ["%1: near the spot (%2 m)", _rec get "label", _past toFixed 2]] call BCT_assertTrue; };
		[_u] call bcombat_fnc_task_clear;
		[_u, "move"] call bcombat_fnc_owner_release;
	} forEach _recs;
	if (_on) then {
		[_bare, 0, format ["%1: nobody ends beside his barrier", _case]] call BCT_assertEqual;
	} else {
		// The crouched strides are shorter: only one run in six ended in the open there, and by chance none does.
		if (_upright) then { [_bare > 0, format ["%1 fixture: without the part some of these runs end beside the barrier", _case]] call BCT_assertTrue; };
	};
	[{ (_runs findIf { [_x select 0] call bcombat_fnc_has_task }) < 0 }, 4, 0.05] call BCT_waitUntil;
	sleep 0.5;
} forEach [["S2", false], ["S2", true], ["S3", false], ["S3", true]];

bcombat_dev_body = false;
[[_man] call bcombat_fnc_hop_screen_wanted, "S3 the dev feature off"] call BCT_assertFalse;

[_cleanup] call BCT_cleanup;
BCT_msBatch = nil;
bcombat_hop_stop_screened = true;
bcombat_hop_stop_screened_any = true;
bcombat_hop_upright_start = true;
bcombat_dev_body = _savedDev;
bcombat_allowed_sides = _savedSides;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
