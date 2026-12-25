// The end of a run to cover on a slope (bcombat_fnc_cover_walk_goal and bcombat_fnc_hop_run_on in lib/hop.sqf). Both ask whether
// a soldier's shoulders would be hidden at places before and past the spot, 0.6 m above the ground there. The test tilts a
// piece of the VR ground by 0.35 m a metre and puts a low barrier along it that hides what is less than about 0.75 m up.
//   P1: Uphill, a barrier that covers him before the spot too: he is not sent past it, and takes no extra stride.
//   P2: Downhill, a barrier that begins at the spot: he is sent past it.
//   P3: A spot off the ground, as on the floor of a house, keeps its height at every place along the way.
//   P4: Walks and hops up and down the slope end behind the barrier, near the spot, in a hold.
private _names = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_allow_smoke_grenades", "bcombat_allow_direct_hop",
	"bcombat_allow_steady_travel", "bcombat_dev_body"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = false;
bcombat_allow_steady_travel = false;
bcombat_dev_body = true;

private _base = [324, 2900, 0];
private _tilt = 0.35;
private _cell = getTerrainInfo select 2;
private _was = [];
private _new = [];
for "_i" from -7 to 7 do {
	for "_j" from -5 to 5 do {
		private _p = _base vectorAdd [_cell * _i, _cell * _j, 0];
		_was pushBack [_p select 0, _p select 1, getTerrainHeightASL _p];
		_new pushBack [_p select 0, _p select 1, 14 + _tilt * _cell * _j];
	};
};
setTerrainHeight [_new, false];
sleep 0.5;
[(getTerrainHeightASL (_base vectorAdd [1, 1, 0])) - (getTerrainHeightASL _base), _tilt, 0.01, "fixture: the ground is tilted"] call BCT_assertNear;

private _cleanup = [];
// One walks up with the threat to the east, the other down with the threat to the west, so that no barrier serves the other.
private _lanes = [["uphill", 1], ["downhill", -1]] apply {
	_x params ["_label", "_sign"];
	private _spot = _base vectorAdd [10 * _sign, 0, 0];
	private _g = createGroup [west, true];
	private _men = [[0, -10 * _sign, 0], [0, -5 * _sign, 0]] apply {
		private _m = _g createUnit ["B_Soldier_F", _spot vectorAdd _x, [], 0, "NONE"];
		_m setPosATL (_spot vectorAdd _x);
		_m setDir ([180, 0, 0] select (_sign + 1));
		_m allowFleeing 0;
		_m allowDamage false;
		_m disableAI "PATH";
		_m
	};
	_g setBehaviour "AWARE";
	_g setCombatMode "YELLOW";
	private _wall = createVehicle ["Land_CncBarrier_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
	_wall setDir 90;
	_wall setVectorUp surfaceNormal _spot;
	_cleanup append (_men + [_wall]);
	createHashMapFromArray [["label", _label], ["sign", _sign], ["spot", _spot], ["lead", _men select 0], ["man", _men select 1], ["wall", _wall],
		["threat", (AGLToASL _spot) vectorAdd [60 * _sign, 0, 1.5]]]
};
{ { [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach [_x get "man", _x get "lead"]; } forEach _lanes;
// The barrier's middle, in metres along the way from the spot.
private _wallAt = {
	params ["_lane", "_along"];
	private _sign = _lane get "sign";
	(_lane get "wall") setPosATL ((_lane get "spot") vectorAdd [_sign, _sign * _along, 0]);
	sleep 0.2;
};
private _hiddenAt = {
	params ["_lane", "_along"];
	private _at = (_lane get "spot") vectorAdd [0, (_lane get "sign") * _along, 0];
	_at set [2, getTerrainHeightASL _at];
	[_lane get "man", _at, _lane get "threat", objNull, AGLToASL (_lane get "spot")] call bcombat_fnc_cover_shoulders_hidden
};
private _goal = {
	params ["_lane"];
	private _out = [];
	isNil { _out = [_lane get "man", _lane get "spot", _lane get "threat", objNull] call bcombat_fnc_cover_walk_goal; };
	_out
};
_lanes params ["_up", "_down"];

// ============================================================================
// P1 to P3
// ============================================================================
[_up, -0.15] call _wallAt;
[[-0.9, -0.65, 0, 0.6] apply { [_up, _x] call _hiddenAt }, [true, true, true, true], "P1 fixture: the barrier covers him before the spot and past it"] call BCT_assertEqual;
[[_up] call _goal, [], "P1 so the walk ends at the spot itself"] call BCT_assertEqual;
private _man = _up get "man";
private _start = getPosATL _man;
_man setPosATL ((_up get "spot") vectorAdd [0, -1.5, 0]);
sleep 0.1;
private _on = true;
isNil {
	private _spotASL = AGLToASL (_up get "spot");
	private _hop = createHashMapFromArray [["slide", 0.85], ["dest", _spotASL], ["boxes", [_man, _up get "spot", 8] call bcombat_fnc_hop_boxes_collect], ["screen", [_up get "threat", objNull]]];
	_on = [_man, _hop, 1.5, 0.76] call bcombat_fnc_hop_run_on;
};
[_on, "P1 nor does he take one more stride"] call BCT_assertFalse;
_man setPosATL _start;

[_down, 0.7] call _wallAt;
[[-0.9, 0, 0.6] apply { [_down, _x] call _hiddenAt }, [false, true, true], "P2 fixture: the barrier begins at the spot"] call BCT_assertEqual;
private _past = [_down] call _goal;
[_past isNotEqualTo [] && { (_past distance2D (_down get "spot")) > 1.1 }, format ["P2 so the walk leads past it (%1)", _past]] call BCT_assertTrue;

{
	_x params ["_label", "_height", "_expected"];
	private _spotASL = AGLToASL (_up get "spot");
	_spotASL set [2, (_spotASL select 2) + _height];
	private _at = [_spotASL, 0, -0.9] call bcombat_fnc_cover_beside_spot;
	[(_at select 2) - (_spotASL select 2), _expected, 0.01, format ["P3 %1", _label]] call BCT_assertNear;
	[_at distance2D _spotASL, 0.9, 0.01, format ["P3 %1, 0.9 m off", _label]] call BCT_assertNear;
} forEach [["on the ground he goes down with it", 0, -0.9 * _tilt], ["on a floor 2 m up the height stays", 2, 0]];

// ============================================================================
// P4: up and down
// ============================================================================
[_up, 0.9] call _wallAt;
// A second barrier goes on from each. A walker stops anywhere from a fifth of a metre to nearly two past the spot, on foot
// here in 20 walks, and where he stops is Arma's. That he does not stop short of it is what is asked.
{
	private _wall = createVehicle ["Land_CncBarrier_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
	_cleanup pushBack _wall;
	_wall setDir 90;
	_wall setVectorUp surfaceNormal (_x get "spot");
	_wall setPosATL ((getPosATL (_x get "wall")) vectorAdd [0, 2.2 * (_x get "sign"), 0]);
} forEach _lanes;
sleep 0.2;
{
	_x params ["_how", "_hop", "_far"];
	bcombat_allow_direct_hop = _hop;
	{
		private _u = _x get "man";
		_u setVariable ["bcombat_owner_log", []];
		_u enableAI "PATH";
		_u setPosATL ((_x get "spot") vectorAdd [0, -_far * (_x get "sign"), 0]);
		_u setDir ([180, 0, 0] select ((_x get "sign") + 1));
	} forEach _lanes;
	sleep 0.1;
	{
		private _meta = createHashMapFromArray [["threatASL", _x get "threat"], ["class", "hard"], ["height", "low"]];
		[[_x get "man", "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_x get "spot", objNull, 2, _meta], objNull, "incoming fire"]] call bcombat_fnc_task_set,
			format ["P4 %1 %2: the cover move starts", _how, _x get "label"]] call BCT_assertTrue;
	} forEach _lanes;
	private _over = { (([_this] call BCT_ownerEntries) findIf { (_x select 2) in ["holding", "arrived", "abandoned"] }) >= 0 };
	[{ (_lanes findIf { !((_x get "man") call _over) }) < 0 }, 14, 0.05] call BCT_waitUntil;
	sleep 1;
	{
		private _u = _x get "man";
		private _label = format ["P4 %1 %2", _how, _x get "label"];
		private _along = (_x get "sign") * (((getPosATL _u) select 1) - ((_x get "spot") select 1));
		private _log = ([_u] call BCT_ownerEntries) apply { _x select [2, 4] };
		private _hidden = [_u, getPosASL _u, _x get "threat", objNull] call bcombat_fnc_cover_shoulders_hidden;
		diag_log text format ["[BCOMBAT_TEST] INFO test_cover_slope %1: past the spot %2 m, hidden=%3 log=%4", _label, _along toFixed 2, _hidden, _log];
		[(_log findIf { (_x select 0) == "holding" }) >= 0, format ["%1: he holds (%2)", _label, _log]] call BCT_assertTrue;
		[(_log findIf { (_x select 2) == "direct hop" }) >= 0, _hop, format ["%1: by a hop or on foot (%2)", _label, _log]] call BCT_assertEqual;
		[_hidden && { abs _along <= 2.4 }, format ["%1: behind the barrier (%2 m past the spot, hidden=%3)", _label, _along toFixed 2, _hidden]] call BCT_assertTrue;
		[_u] call bcombat_fnc_task_clear;
		[_u, "move"] call bcombat_fnc_owner_release;
		_u doFollow (_x get "lead");
		_u disableAI "PATH";
	} forEach _lanes;
	sleep 1;
} forEach [["on foot", false, 5], ["by a hop", true, 3]];

[_cleanup] call BCT_cleanup;
setTerrainHeight [_was, false];
{ missionNamespace setVariable _x; } forEach _saved;
sleep 0.2;
[getTerrainHeightASL _base, (_was select ((count _was - 1) / 2)) select 2, 0.01, "the ground is level again"] call BCT_assertNear;
