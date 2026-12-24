// A wounded soldier's run to cover, one man a flat lane, no enemy and no fire. Each scenario gives its eighteen soldiers
// one wound and runs the whole cover move from rest, as most wounded soldiers ask for it in a fight: prone, crouched or
// standing (trials 0-5, 6-11, 12-17), to a spot beside him, behind his shoulder or behind him (90, 135 and 180 degrees
// from his facing, two trials each), 4 m away in the even trials and 8 m in the odd ones. Read it by trial: a mean over
// a scenario mixes the cells.
//   _on    sets the dev feature Body, so a soldier with sound legs may hop
//   _off   clears it: today's rule, a walk from overall damage 0.5
//   _asrun leaves the dev feature as the run set it, for `ab --base . --head . --head-setting bcombat_dev_body=true`
//   _walk  switches direct hops off, for the walk of a sound soldier
// A build from before the dev feature ignores its variable and gives today's behaviour in _on and _off alike, which makes
// it the control.
//   body  overall damage with the legs put back to sound (setDamage, then HitLegs)
//   legs  the legs alone, or with a body wound
// Metrics: hop is 1 when a direct hop was the first order and woundedNotes counts the orders that name a wound as the
// reason for a walk. t05 and t2 are seconds from the request until he is 0.5 and 2 m nearer the spot, tNear until he is
// within 1 m of it and tHold until the cover move notes him as arrived or holding. pace is his speed in m/s between two
// of his own steps, the first at 2 m nearer and the last up to 6 m nearer (8 m lanes only). limp and heal are 1 when a
// limp or a treatment showed during the run. miss is metres to the spot one second after the cover move ended, past how
// far beyond it along the lane (negative: short of it). arrived is the task's own outcome and released says that MOVE,
// PATH and the hop's state were back. damage0, legs0, canMove0 and canStand0 are what the engine reported at the
// request, damage1 and legs1 at the end.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _savedHop = bcombat_allow_direct_hop;
private _savedDetail = bcombat_degradation_distance;
private _hadDev = !isNil "bcombat_dev_body";
private _savedDev = missionNamespace getVariable ["bcombat_dev_body", false];
bcombat_degradation_distance = -1;

// [id, window, trials, overall damage, leg damage, the dev feature, direct hops]
private _scenarios = [
	["body000_walk", 22, 18, 0, 0, false, false],
	["body000_on", 22, 18, 0, 0, true, true],
	["body050_on", 22, 18, 0.5, 0, true, true],
	["body070_off", 22, 18, 0.7, 0, false, true],
	["body070_on", 22, 18, 0.7, 0, true, true],
	["body085_on", 22, 18, 0.85, 0, true, true],
	["body097_off", 22, 18, 0.97, 0, false, true],
	["body097_on", 22, 18, 0.97, 0, true, true],
	["body070_legs045_on", 22, 18, 0.7, 0.45, true, true],
	["legs060_off", 26, 18, 0, 0.6, false, true],
	["legs060_on", 26, 18, 0, 0.6, true, true],
	["body070_legs060_on", 26, 18, 0.7, 0.6, true, true],
	["body070_asrun", 22, 18, 0.7, 0, "as run", true]
];
private _stances = [["DOWN", "PRONE", "AmovPpneMstpSrasWrflDnon"], ["MIDDLE", "CROUCH", "AmovPknlMstpSrasWrflDnon"], ["UP", "STAND", "AmovPercMstpSrasWrflDnon"]];
private _bearings = [90, 135, 180];
private _lengths = [4, 8];
{
	_x params ["_name", "_window", "_trials", "_damage", "_legs", "_dev", "_hops"];
	if !([_name] call BCB_runScenario) then { continue; };
	bcombat_dev_body = if (_dev isEqualType true) then { _dev } else { _savedDev };
	bcombat_allow_direct_hop = _hops;
	private _row = _forEachIndex;
	private _units = [];
	for "_i" from 0 to _trials - 1 do {
		private _u = [west, [1200 + 60 * _i, 2400 + 80 * _row, 0]] call BCT_spawnUnit;
		_u allowFleeing 0;
		_u setDir 90;
		(group _u) setBehaviour "COMBAT";
		(group _u) setCombatMode "BLUE";
		_u setUnitPos ((_stances select (floor (_i / 6))) select 0);
		_units pushBack _u;
	};
	{ [[_x, 8] call BCT_waitUnitInit, format ["%1: soldier %2 initialised", _name, _forEachIndex]] call BCT_assertTrue; } forEach _units;
	private _posed = [{ (_units findIf { stance _x != ((_stances select (floor ((_units find _x) / 6))) select 1) }) < 0 }, 8, 0.1] call BCT_waitUntil;
	[_posed, format ["%1: every soldier in his starting stance (%2)", _name, _units apply { stance _x }]] call BCT_assertTrue;

	private _runs = [];
	{
		private _u = _x;
		private _i = _forEachIndex;
		// The wound, the ready pose and the request in one frame: an idle animation or a treatment begun in between
		// would be timed with the run. The stance is his own again, as a mission's prone order refuses a hop.
		isNil {
			if (_damage > 0) then { _u setDamage _damage; };
			_u setHitPointDamage ["HitLegs", _legs];
			_u setUnitPos "AUTO";
			_u switchMove ((_stances select (floor (_i / 6))) select 2);
			_u setDir 90;
			private _from = getPosATL _u;
			private _bearing = 90 + (_bearings select (floor ((_i mod 6) / 2)));
			private _along = [sin _bearing, cos _bearing, 0];
			private _dest = _from vectorAdd (_along vectorMultiply (_lengths select (_i mod 2)));
			_dest set [2, 0];
			private _s = createHashMapFromArray [
				["unit", _u], ["goal", _dest], ["along", _along], ["start", time], ["d0", _u distance2D _dest], ["at", getPosASL _u],
				["t05", "na"], ["t2", "na"], ["tNear", "na"], ["steps", []], ["limp", 0], ["heal", 0],
				["miss", "na"], ["past", "na"], ["damage0", damage _u], ["legs0", _u getHitPointDamage "HitLegs"],
				["canMove0", parseNumber (canMove _u)], ["canStand0", parseNumber (canStand _u)]
			];
			_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
			_u setVariable ["bcombat_owner_log", []];
			[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set;
			_s set ["observer", [{
				params ["_s"];
				private _unit = _s get "unit";
				if (!alive _unit || { (_s get "miss") isNotEqualTo "na" }) exitWith {};
				private _now = time - (_s get "start");
				private _dist = _unit distance2D (_s get "goal");
				private _gain = (_s get "d0") - _dist;
				{
					_x params ["_key", "_at"];
					if ((_s get _key) isEqualTo "na" && { _gain >= _at }) then { _s set [_key, _now]; };
				} forEach [["t05", 0.5], ["t2", 2]];
				if ((_s get "tNear") isEqualTo "na" && { _dist <= 1 }) then { _s set ["tNear", _now]; };
				// The engine moves a soldier nobody is near in steps. Only a frame with a step says where he is when.
				private _at = getPosASL _unit;
				if (_at distance2D (_s get "at") > 0.01) then {
					_s set ["at", _at];
					if (_gain >= 2 && { _gain <= 6 }) then { (_s get "steps") pushBack [_now, _gain]; };
				};
				private _state = toLowerANSI (animationState _unit);
				if (_state find "mlmp" >= 0) then { _s set ["limp", 1]; };
				if (_state find "medic" >= 0 || { (_state select [0, 4]) == "ainv" }) then { _s set ["heal", 1]; };
				// A sprint can carry on past the spot after the task reports its hold: read where he really stopped.
				if !([_unit] call bcombat_fnc_has_task) then {
					if !("finished" in _s) then { _s set ["finished", time]; };
					if (time - (_s get "finished") >= 1) then {
						_s set ["miss", _dist];
						_s set ["past", ((getPosATL _unit) vectorDiff (_s get "goal")) vectorDotProduct (_s get "along")];
					};
				};
			}, 0, _s] call CBA_fnc_addPerFrameHandler];
			_runs pushBack _s;
		};
		// The requests of one frame share the engine's script time. Spread them.
		sleep 0.15;
	} forEach _units;

	[{ (_runs findIf { (_x get "miss") isEqualTo "na" && { alive (_x get "unit") } }) < 0 }, _window - 6, 0.1] call BCT_waitUntil;
	{
		private _s = _x;
		private _u = _s get "unit";
		private _i = _forEachIndex;
		[_s get "observer"] call CBA_fnc_removePerFrameHandler;
		private _log = [_u] call BCT_ownerEntries;
		private _first = _log findIf { (_x select 2) == "moving" };
		private _held = _log findIf { (_x select 2) in ["arrived", "holding"] };
		private _steps = _s get "steps";
		private _pace = "na";
		if (_i mod 2 == 1 && { count _steps >= 3 }) then {
			(_steps select 0) params ["_t0", "_g0"];
			(_steps select -1) params ["_t1", "_g1"];
			if (_t1 - _t0 >= 0.5) then { _pace = (_g1 - _g0) / (_t1 - _t0); };
		};
		private _metrics = [
			["start", floor (_i / 6)], ["bearing", _bearings select (floor ((_i mod 6) / 2))], ["length", _lengths select (_i mod 2)],
			["hop", parseNumber (_first >= 0 && { ((_log select _first) select 4) == "direct hop" })],
			["woundedNotes", { "(wounded)" in (_x select 5) } count _log],
			["t05", _s get "t05"], ["t2", _s get "t2"], ["tNear", _s get "tNear"],
			["tHold", if (_held >= 0) then { ((_log select _held) select 0) - (_s get "start") } else { "na" }],
			["pace", _pace], ["limp", _s get "limp"], ["heal", _s get "heal"],
			["miss", _s get "miss"], ["past", _s get "past"],
			["arrived", parseNumber (_held >= 0)],
			["alive", parseNumber (alive _u)],
			["released", parseNumber (_u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" } && { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } })],
			["damage0", _s get "damage0"], ["legs0", _s get "legs0"], ["canMove0", _s get "canMove0"], ["canStand0", _s get "canStand0"],
			["damage1", damage _u], ["legs1", _u getHitPointDamage "HitLegs"]
		];
		[_name, _i, _metrics] call BCB_emit;
		[_u] call bcombat_fnc_task_clear;
	} forEach _runs;
	[_units] call BCT_cleanup;
} forEach _scenarios;

bcombat_allow_direct_hop = _savedHop;
bcombat_degradation_distance = _savedDetail;
if (_hadDev) then { bcombat_dev_body = _savedDev; } else { bcombat_dev_body = nil; };
