// Covered order probe: does a mission's doMove, given to a soldier in the engine's ATTACK, survive until the ATTACK ends?
//
// Nine squads as in test_attack_cover, one of BCT_coveredWays each:
//   [bCombat on, what he got before the order: "" nothing, "stop" a doStop (as a cover hold leaves him) or "follow" a
//    doFollow (as a hand-back leaves him), seconds from the order to the end of the ATTACK, how it ends,
//    and how the ATTACK came: "" by itself, "fire" also a doFire at the target, "red" also his own combat mode RED,
//    "pair" a squad of two, "mute" a leader who may not fire, "hide" a rock in front of the target 2 s before the order,
//    "blue" a squad that starts in BLUE and turns RED 4 s later, "born" the same with a doFire at the target in the frame
//    of that change, so that the ATTACK starts from the doFire, or several of them in one string]
//   Ends: "death" of the target, "pulse" his own combat mode BLUE and back, "yellow" the group's combat mode YELLOW,
//   "stopped" a doStop and then the pulse, "followed" a doFollow and then the pulse (as bCombat gives them over an order),
//   "noattack" the group's enableAttack false, "gone" the target put 3 km away, "captive" the target made captive.
// Logged per lane: every CommandChanged of the group with the soldier's command and target, whether the MOVE showed once
// the ATTACK was over, and how near he came to the goal in the 12 s after it.
private _savedSides = +bcombat_allowed_sides;
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_allowed_sides = [west, resistance];
private _ways = missionNamespace getVariable ["BCT_coveredWays", [
	[true, "", 3, "death"], [false, "", 3, "death"], [true, "stop", 3, "death"], [false, "stop", 3, "death"],
	[true, "", 15, "death"], [false, "", 15, "death"], [true, "stop", 15, "death"], [false, "stop", 15, "death"],
	[false, "stop", 1, "pulse"]
]];
private _cleanup = [];
private _lanes = [];
for "_i" from 0 to 8 do {
	private _base = [1500 + 800 * _i, 60, 0];
	(_ways select _i) params ["_on"];
	private _grp = createGroup [west, true];
	for "_k" from 0 to ([3, 1] select ("pair" in ((_ways select _i) param [4, ""]))) do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_k * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_cleanup pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	private _made = (_ways select _i) param [4, ""];
	if ("mute" in _made) then { (leader _grp) disableAI "FIREWEAPON"; };
	_grp setBehaviour "COMBAT";
	_grp setCombatMode (["RED", "BLUE"] select ("blue" in _made || { "born" in _made }));
	private _e = [east, _base vectorAdd [4, 90, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_cleanup append [_e, group _e, _grp];
	_lanes pushBack [_grp, _e, _i, _ways select _i];
};
// Off means off for these soldiers only: the units list wins over the side.
bcombat_allowed_sides = [];
private _savedUnits = +bcombat_allowed_units;
bcombat_allowed_units = flatten ((_lanes select { (_x select 3) select 0 }) apply { units (_x select 0) });
if (bcombat_allowed_units isEqualTo []) then { bcombat_allowed_sides = [resistance]; };
{ _x params ["_grp", "_e"]; { [_x, 8] call BCT_waitUnitInit; _x reveal [_e, 4]; } forEach units _grp; } forEach _lanes;
private _scripts = _lanes apply { (_x + [_cleanup]) spawn {
	params ["_grp", "_enemy", "_lane", "_way", "_cleanup"];
	_way params ["_on", "_prep", "_secs", "_how", ["_setup", ""]];
	private _found = [];
	if ("blue" in _setup) then { sleep 4; _grp setCombatMode "RED"; };
	if ("born" in _setup) then {
		sleep 4;
		private _first = (units _grp) select 1;
		isNil { _grp setCombatMode "RED"; _first setUnitCombatMode "RED"; _first doFire _enemy; };
		[{ [_first] call bcombat_fnc_in_engine_attack }, 25, 0.1] call BCT_waitUntil;
	};
	[{ _found = (units _grp) select { _x != leader _grp && { [_x] call bcombat_fnc_in_engine_attack } }; count _found > 0 }, 25, 0.1] call BCT_waitUntil;
	if (_found isEqualTo []) exitWith { diag_log format ["[covered] lane %1 way %2: nobody under an ATTACK", _lane, _way]; };
	private _u = _found select 0;
	if ("red" in _setup) then { _u setUnitCombatMode "RED"; };
	if ("fire" in _setup) then { _u doFire _enemy; };
	if (_setup != "") then { sleep 1; };
	if ("hide" in _setup) then {
		private _rock = createVehicle ["Land_Stone_8m_F", (getPosATL _enemy) vectorAdd [0, -40, 0], [], 0, "CAN_COLLIDE"];
		_cleanup pushBack _rock;
		sleep 2;
	};
	_grp setVariable ["BCT_c", [_u, [], time]];
	_grp addEventHandler ["CommandChanged", {
		params ["_g", "_label"];
		(_g getVariable "BCT_c") params ["_who", "_events", "_t0"];
		_events pushBack [(time - _t0) toFixed 2, _label, currentCommand _who, getAttackTarget _who];
	}];
	if (_prep == "follow") then { _u doFollow leader _grp; };
	if (_prep == "stop") then { doStop _u; };
	if (_prep != "") then { sleep 1; [{ [_u] call bcombat_fnc_in_engine_attack }, 12, 0.05] call BCT_waitUntil; };
	private _goal = (getPosATL _u) vectorAdd [-40, -20, 0];
	private _under = currentCommand _u;
	isNil { _u doMove _goal; };
	(_grp getVariable "BCT_c") set [1, []];
	(_grp getVariable "BCT_c") set [2, time];
	private _t = time;
	private _seq = [];
	private _note = {
		private _c = [currentCommand _u, [_u] call bcombat_fnc_task_get_name];
		if (_seq isEqualTo [] || { (_seq select -1) select 1 isNotEqualTo _c }) then { _seq pushBack [(time - _t) toFixed 2, _c, (_u distance2D _goal) toFixed 1]; };
	};
	waitUntil { call _note; time - _t >= _secs };
	private _below = "";
	isNil {
		switch (_how) do {
			case "death": { _enemy allowDamage true; _enemy setDamage 1; };
			case "yellow": { _grp setCombatMode "YELLOW"; };
			case "noattack": { _grp enableAttack false; };
			case "gone": { _enemy setPosATL ((getPosATL _enemy) vectorAdd [0, 3000, 0]); };
			case "captive": { _enemy setCaptive true; };
			case "pulse"; case "stopped"; case "followed": {
				if (_how == "stopped") then { doStop _u; };
				if (_how == "followed") then { _u doFollow leader _grp; };
				private _mode = unitCombatMode _u;
				_u setUnitCombatMode "BLUE";
				_below = currentCommand _u;
				_u setUnitCombatMode _mode;
			};
		};
	};
	private _shown = false;
	private _near = _u distance2D _goal;
	private _end = time + 12;
	waitUntil {
		call _note;
		if (currentCommand _u == "MOVE" && { ((expectedDestination _u) param [0, [0,0,0]]) distance2D _goal < 2 }) then { _shown = true; };
		_near = _near min (_u distance2D _goal);
		time > _end
	};
	diag_log text format ["[covered] %1", str [_lane, _way, _under, _below, currentCommand _u, _shown, _near toFixed 1, [leader _grp, currentCommand leader _grp], _seq, (_grp getVariable "BCT_c") select 1]];
} };
waitUntil { sleep 0.5; _scripts findIf { !scriptDone _x } < 0 };
[_cleanup] call BCT_cleanup;
bcombat_allowed_units = _savedUnits;
bcombat_allowed_sides = _savedSides;
bcombat_degradation_distance = _savedDetail;
[true, "covered order probe ran"] call BCT_assertTrue;
