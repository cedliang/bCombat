// Advance under contact. A soldier standing on his squad's live MOVE route can be offered a protected position farther
// along it. Cases:
//   G1  every permission, one at a time, on a free soldier of an advancing squad
//   G2  the progress clock and a waypoint edit on the leader
//   O1  a low wall ahead earns a bound to its lee, and ordinary travel is worth less after a long stand
//   O2  open ground and a wall behind him earn none
//   E1  the bound runs, holds briefly and hands the leader back to the route, including an edit made during the hold
// Maintenance would act on its own, so the setting is on only inside each check.
private _saved = [bcombat_allow_advance_bounds, bcombat_degradation_distance];
bcombat_allow_advance_bounds = false;
// Nobody plays on the test server, so every soldier counts as in detail range.
bcombat_degradation_distance = -1;

private _passive = {
	params ["_pos"];
	private _g = createGroup [east, true];
	private _e = _g createUnit ["O_Soldier_F", _pos, [], 0, "NONE"];
	_e setPosATL _pos;
	_e setDir 180;
	_e allowDamage false;
	_e disableAI "PATH";
	_g setBehaviour "COMBAT";
	_g setCombatMode "BLUE";
	_e
};
private _spawn = {
	params ["_base", "_n", ["_ahead", 600]];
	private _g = createGroup [west, true];
	private _team = [];
	for "_i" from 0 to (_n - 1) do {
		private _pos = _base vectorAdd [([0, 5, -5, 10] select _i), -5 * _i, 0];
		private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
		_u setPosATL _pos;
		_u setDir 0;
		_u allowDamage false;
		_team pushBack _u;
	};
	{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _team;
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	private _wp = _g addWaypoint [_base vectorAdd [0, _ahead, 0], 0];
	_wp setWaypointType "MOVE";
	_team
};
// Sets a soldier's progress clock back: he has gained no ground on the route for that many seconds.
private _stall = {
	params ["_u", "_seconds"];
	private _at = waypointPosition [group _u, currentWaypoint group _u];
	_u setVariable ["bcombat_advance_since", [time - _seconds, _at, _u distance2D _at, time]];
};
// Runs _code unscheduled on the first soldier who is free, so no maintenance pass can get in between. His progress
// clock is set back first: Arma moves him on in an empty field.
private _with = {
	params ["_team", "_enemy", "_label", "_code", ["_pick", { true }]];
	private _seen = [{
		private _done = false;
		isNil {
			bcombat_allow_advance_bounds = true;
			private _i = _team findIf {
				(_x call _pick) && {
					[_x, 30] call _stall;
					([_x, _enemy] call bcombat_fnc_advance_free) isNotEqualTo []
				}
			};
			if (_i >= 0) then { [_team select _i, _enemy] call _code; _done = true };
			bcombat_allow_advance_bounds = false;
		};
		_done
	}, 40, 0.02] call BCT_waitUntil;
	[_seen, _label] call BCT_assertTrue;
	_seen
};

// --- G1, G2 ---
private _team = [[2600, 6100, 0], 4] call _spawn;
private _enemy = [[2600, 6400, 0]] call _passive;
private _g = group (_team select 0);
private _wp = [_g, currentWaypoint _g];

[_team, _enemy, "G1 a free soldier to check", {
	params ["_u", "_e"];
	private _no = { [([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G1 " + _this] call BCT_assertTrue };
	bcombat_allow_advance_bounds = false;
	"setting off" call _no;
	bcombat_allow_advance_bounds = true;
	_u setVariable ["bcombat_suppression_level", 26];
	"suppressed" call _no;
	_u setVariable ["bcombat_suppression_level", 0];
	{
		_u setVariable [_x, time];
		format ["recent %1", _x] call _no;
		_u setVariable [_x, nil];
	} forEach ["bcombat_last_hit", "bcombat_suppression_time"];
	// Fighting from here is an option in the comparison, not a bar on the offer.
	_u setVariable ["bcombat_fire_time", time];
	[([_u, _e] call bcombat_fnc_advance_free) isNotEqualTo [], "G1 a soldier who has just fired still gets the comparison"] call BCT_assertTrue;
	_u setVariable ["bcombat_fire_time", nil];
	_u setVariable ["bcombat_advance_next", time + 5];
	"searched a moment ago" call _no;
	_u setVariable ["bcombat_advance_next", nil];
	_u forceSpeed 2;
	"mission speed cap" call _no;
	_u forceSpeed -1;
	{
		_u disableAI _x;
		format ["mission lock on %1", _x] call _no;
		_u enableAI _x;
	} forEach ["PATH", "MOVE", "AUTOCOMBAT", "COVER", "SUPPRESSION", "FIREWEAPON"];
	_u setUnitCombatMode "BLUE";
	"hold fire" call _no;
	_u setUnitCombatMode "YELLOW";
	private _leader = leader _u;
	_leader setVariable ["BIS_fnc_moduleRemoteControl_owner", _leader];
	"leader under remote control" call _no;
	_leader setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
	[_u, objNull, getPosATL _u, []] call bcombat_fnc_cover_claim_move;
	"cover owns his movement" call _no;
	[_u, "move"] call bcombat_fnc_owner_release;
	_wp setWaypointType "HOLD";
	"hold waypoint" call _no;
	_wp setWaypointType "MOVE";
	[([_u, _leader] call bcombat_fnc_advance_free) isEqualTo [], "G1 only an enemy is a target"] call BCT_assertTrue;
	// Another order, hold fire or a hold waypoint started his clock over.
	[([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G1 the clock started over"] call BCT_assertTrue;
	[_u, 30] call _stall;
	[([_u, _e] call bcombat_fnc_advance_free) isNotEqualTo [], "G1 free again"] call BCT_assertTrue;
}] call _with;

[_team, _enemy, "G2 a free leader", {
	params ["_u", "_e"];
	_u setVariable ["bcombat_advance_since", nil];
	[([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G2 a clock that has only just started"] call BCT_assertTrue;
	[_u, (bcombat_advance_stood select 0) - 1] call _stall;
	[([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G2 not yet long enough"] call BCT_assertTrue;
	[_u, (bcombat_advance_stood select 0) + 1] call _stall;
	private _duty = [_u, _e] call bcombat_fnc_advance_free;
	[_duty param [1, false], "G2 leader has gone without progress long enough and leads"] call BCT_assertTrue;
	[(_duty param [0, [0,0,0]]) distance2D (waypointPosition _wp) < 3, "G2 his duty point is the waypoint"] call BCT_assertTrue;
	(_u getVariable "bcombat_advance_since") set [2, (_u distance2D (waypointPosition _wp)) + bcombat_advance_step + 1];
	[([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G2 a step gained starts the clock over"] call BCT_assertTrue;
	[_u, 30] call _stall;
	(_u getVariable "bcombat_advance_since") set [3, time - 21];
	[([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G2 a gap between checks starts the clock over"] call BCT_assertTrue;
	[_u, 30] call _stall;
	private _at = waypointPosition _wp;
	_wp setWaypointPosition [_at vectorAdd [200, 0, 0], 0];
	[([_u, _e] call bcombat_fnc_advance_free) isEqualTo [], "G2 a plan that is not the live waypoint"] call BCT_assertTrue;
	_wp setWaypointPosition [_at, 0];
}, { _this == leader _this }] call _with;
[_team + [_enemy]] call BCT_cleanup;

// --- O1, O2: candidate generation on fixed geometry. The guards are tested above, so here they are stood in for. ---
private _free = bcombat_fnc_advance_free;
private _base = [3600, 6100, 0];
private _lead = ([_base, 1, 300] call _spawn) select 0;
_lead disableAI "PATH";
private _foe = [_base vectorAdd [0, 150, 0]] call _passive;
private _goal = waypointPosition [group _lead, currentWaypoint group _lead];
bcombat_fnc_advance_free = compile format ["[%1, true, 20]", _goal];
private _offer = {
	private _s = createHashMapFromArray [
		["unit", _lead], ["target", _foe], ["point", eyePos _foe], ["distance", _lead distance2D _foe],
		["options", [["continue", 0], ["advance", 8]]], ["seen", 2], ["age", 2]
	];
	isNil { [_s] call bcombat_fnc_advance_offer; };
	_s
};
private _wall = createVehicle ["Land_HBarrier_3_F", _base vectorAdd [0, 16, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
sleep 0.5;
private _s = call _offer;
private _bounds = (_s get "options") select { (_x select 0) == "bound" };
[_bounds isNotEqualTo [], format ["O1 a bound to the wall's lee is offered %1", _s get "advanceProbes"]] call BCT_assertTrue;
if (_bounds isNotEqualTo []) then {
	private _best = [_bounds] call bcombat_fnc_utility_best;
	private _spot = (_best select 2) select 0;
	[(_spot select 1) < (getPosATL _wall select 1) && { _spot distance2D _wall < 4 }, format ["O1 the landing is behind the wall %1", _spot vectorDiff getPosATL _wall]] call BCT_assertTrue;
	[((_best select 2) select 3) get "gain" >= (bcombat_advance_gain select 0), "O1 the landing gains ground"] call BCT_assertTrue;
	[(_best select 1) > (((_s get "options") select { (_x select 0) == "advance" }) select 0 select 1), format ["O1 the bound outscores stalled travel %1", (_s get "options") apply { _x select [0, 2] }]] call BCT_assertTrue;
};
private _travel = (((_s get "options") select { (_x select 0) == "advance" }) select 0) select 1;
[_travel < 8, format ["O1 ordinary travel is worth less after a long stand (%1)", _travel]] call BCT_assertTrue;
deleteVehicle _wall;
sleep 0.5;
_s = call _offer;
[((_s get "options") findIf { (_x select 0) == "bound" }) < 0, "O2 open ground earns no bound"] call BCT_assertTrue;
_wall = createVehicle ["Land_HBarrier_3_F", _base vectorAdd [0, -16, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
sleep 0.5;
_s = call _offer;
[((_s get "options") findIf { (_x select 0) == "bound" }) < 0, "O2 a wall behind him earns no bound"] call BCT_assertTrue;
deleteVehicle _wall;
bcombat_fnc_advance_free = _free;
[[_lead, _foe]] call BCT_cleanup;

// --- E1: the bound and its hand-back, through the real executor. ---
_base = [4600, 6100, 0];
private _pair = [_base, 2, 300] call _spawn;
_lead = _pair select 0;
_foe = [_base vectorAdd [0, 160, 0]] call _passive;
_g = group _lead;
_wp = [_g, currentWaypoint _g];
_goal = waypointPosition _wp;
_wall = createVehicle ["Land_HBarrier_3_F", (getPosATL _lead) vectorAdd [0, 14, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_lead reveal [_foe, 2];
private _planned = [{ currentCommand _lead == "MOVE" && { ((expectedDestination _lead) select 0) distance2D _goal < 3 } }, 15] call BCT_waitUntil;
[_planned, "E1 the leader follows the waypoint"] call BCT_assertTrue;
// Stand in for the guards again, at this moment, and take the comparison's winner.
bcombat_fnc_advance_free = compile format ["[%1, true, 20]", _goal];
private _result = "";
private _spot = [];
isNil {
	_s = createHashMapFromArray [
		["unit", _lead], ["target", _foe], ["point", eyePos _foe], ["distance", _lead distance2D _foe],
		["options", [["continue", 0], ["advance", 8]]], ["seen", 2], ["age", 2]
	];
	[_s] call bcombat_fnc_advance_offer;
	bcombat_fnc_advance_free = _free;
	private _bounds = (_s get "options") select { (_x select 0) == "bound" };
	if (_bounds isNotEqualTo []) then {
		private _best = [_bounds] call bcombat_fnc_utility_best;
		_spot = (_best select 2) select 0;
		_result = [_s, _best] call bcombat_fnc_advance_commit;
	};
};
bcombat_fnc_advance_free = _free;
[_result, "bound", "E1 the bound is admitted"] call BCT_assertEqual;
if (_result == "bound") then {
	private _task = _lead getVariable ["bcombat_task", []];
	[((_task param [3, []]) param [2, ""]), "advance", "E1 the cover task carries it"] call BCT_assertEqual;
	private _held = [{ ([_lead] call bcombat_fnc_cover_hold) isNotEqualTo [] && { ([_lead] call bcombat_fnc_task_get_name) == "" } }, 20] call BCT_waitUntil;
	[_held, "E1 he arrives and holds"] call BCT_assertTrue;
	[_lead distance2D _spot < 2.5, format ["E1 he is at the landing (%1 m)", (_lead distance2D _spot) toFixed 1]] call BCT_assertTrue;
	// A waypoint edit during the hold must be what he follows afterwards.
	private _edited = _goal vectorAdd [120, 0, 0];
	_wp setWaypointPosition [_edited, 0];
	private _released = [{ !([_lead, "move"] call bcombat_fnc_owner_holds) }, 25] call BCT_waitUntil;
	[_released, "E1 the hold ends"] call BCT_assertTrue;
	private _back = [{ currentCommand _lead == "MOVE" && { ((expectedDestination _lead) select 0) distance2D _edited < 3 } }, 10] call BCT_waitUntil;
	[_back, format ["E1 he follows the edited route (%1 %2)", currentCommand _lead, expectedDestination _lead]] call BCT_assertTrue;
	[currentCommand _lead != "STOP", "E1 no STOP left behind"] call BCT_assertTrue;
};
deleteVehicle _wall;
[_pair + [_foe]] call BCT_cleanup;

bcombat_allow_advance_bounds = _saved select 0;
bcombat_degradation_distance = _saved select 1;
