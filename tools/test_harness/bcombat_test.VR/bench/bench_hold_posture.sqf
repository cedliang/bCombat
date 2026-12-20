// A/B benchmark: fighting from a cover position the soldier already holds. Eight independent lanes, one per
// trial; one mission is one repeat, so compare matching trial IDs. Every lane is a real approach and landing:
// a two-man group in LINE facing north, towards an enemy 55 m away. The leader lies blind in the lee of a 6 m
// east-west barrier and the subject stands on its slot 5 m to the east, in the open past the barrier's end. Both
// hold fire during acquisition. Give slow starts a bounded extra interval. Retain missed acquisition in the
// denominator and issue no fixture request without a personal estimate.
// At 0 s both open fire and the subject is asked to take cover at a fixed spot behind the barrier: the real cover
// task walks it there, lands it and starts the hold, anchored to the leader. The fixture fixes only the destination,
// because the reactive search weighs a low barrier against fighting from the open, which is not what this benchmark
// measures. At 6 s the enemy ceases fire for good, except in the opposed lane. Both sides are invulnerable.
//
// Lanes (trial = lane):
//   0 rise     barrier sunk 0.17 m: kneeling is blind, standing sees and fires over it.
//   1 low      barrier sunk 0.65 m: kneeling already sees and fires over it.
//   2 wall     a concrete wall no posture sees over.
//   3 moved    as rise; the enemy moves 30 m east behind a wall of its own once the subject has had no clear view
//              for 13 s (the engine keeps following a target for 6.5-12.5 s after the last sight), or at 34 s.
//   4 opposed  as rise; the enemy never ceases fire (renewed fire whenever the subject shows).
//   5 renew    as rise; four close passes from 20 to 23 s (renewed suppression in the hold).
//   6 order    as rise; the subject is ordered to move 20 m south-west (a replacement Move) the first time it stands
//              in a firing peek while holding, or at 16 s at the latest (holds usually end by 17-20 s).
//   7 attack   as rise in a RED group with attack enabled, so the engine may issue a native ATTACK.
//
// Observer truth (never an input to the soldier): "screen" counts the subject's pelvis, spine2 and spine3 hit
// points that something solid hides from the enemy's eyes; "view" is a clear line from the subject's eyes to the
// enemy's eyes or aim point. "fix" (trace only) is the engine's last sighting less than 1 s old, which runs on for
// seconds after the view is gone. Metrics:
//   held, tHold        1 if it ever held cover (the cover claim with no cover move running); seconds from 0 s
//   holdS              seconds holding (the cover claim) in the window
//   releaseReason      reason of the first release after the first hold ("na" if none), spaces as underscores
//   tRelease           seconds from 0 s to that release ("na" if none)
//   jointS             seconds holding with all three torso points screened and a clear view
//   coverViewS         seconds holding with at least two torso points screened and a clear view
//   obsS               seconds holding with a clear view
//   blindS             seconds holding while the subject knows the enemy (knowledge under 30 s) without a view
//   exposedHoldS       seconds holding with any torso point open to the enemy
//   exposedStillS      seconds stationary with any torso point open, holding or not
//   upHoldS            seconds standing while holding
//   upPressS           seconds standing while holding under suppression above 30
//   stanceChanges      posture changes while holding (oscillation)
//   driftMax           metres: the farthest the subject got from where its first hold began, while holding
//   peekEnters         firing peeks started (bcombat_peek_stance set) after 0 s
//   peekS              seconds holding in a firing peek
//   shots              primary-weapon shots after 0 s; screenHits/otherHits: hits on the enemy fired with
//                      all three torso points screened, or not
//   enemyShots         fixture check: the enemy's shots after 0 s
//   tView, tShot       seconds from the first hold to the first clear view / shot during a hold ("na" if none)
//   eventAt, eventBlind moved lane: seconds from 0 s to the move, and the seconds without a clear view before it
//   afterEventPeeks    peeks started after the lane's event (moved: the move; opposed: the others' ceasefire;
//                      renew: the second volley; order: the order); "na" on lanes without one
//   afterEventUpS      seconds standing after the lane's event
//   orderMoved         order lane: metres from where the subject stood at the order, 10 s later (the route Arma
//                      plans to the ordered point is its own business, so this measures the response, not progress)
//   tOrderMove         order lane: seconds from the order until the subject is 1 m from where it stood ("na" if never)
//   orderInLook        order lane: 1 if the order came while the subject held cover in a firing peek
//   endClaim           1 if the cover claim is still held at the end
//   seenAtStart        fixture check: 1 if the subject had personally seen the enemy before the fight
//   asked              fixture check: 1 if the cover task to the spot was accepted
// Trace, every 0.5 s: [BCB_HOLD] lane t x y stance holding screen view fix peek shots suppression task command
// (x, y from the lane's barrier), and at the end the subject's ownership log as [BCB_HOLD_LOG] lane entry.
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedLogSize = bcombat_owner_log_size;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
bcombat_owner_log_size = 128;

private _scenarios = [
	["hold_lanes", 60, 8, createHashMap]
];

{
	_x params ["_name", "_window", "_trials", "_opts"];
	if !([_name] call BCB_runScenario) then { continue; };
	call BCB_beginIsolationCheck;

	private _roles = ["rise", "low", "wall", "moved", "opposed", "renew", "order", "attack"];
	private _formDir = 0;
	private _lanes = [];
	private _all = [];
	{
		private _id = _forEachIndex;
		private _role = _x;
		private _base = [1150 + 3050 * (_id mod 3), 1150 + 3050 * floor (_id / 3), 0];
		private _model = ["Land_HBarrier_5_F", "Land_CncWall4_F"] select (_role == "wall");
		private _wall = createVehicle [_model, _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL (_base vectorAdd [0, 0, switch (_role) do { case "low": { -0.65 }; case "wall": { 0 }; default { -0.17 }; }]);
		_all pushBack _wall;

		private _enemyPos = _base vectorAdd [0, 55, 0];
		private _enemy = [east, _enemyPos] call BCT_spawnUnit;
		_enemy allowDamage false;
		_enemy allowFleeing 0;
		_enemy disableAI "PATH";
		_enemy disableAI "AUTOCOMBAT";
		_enemy setUnitPos "UP";
		_enemy setPosATL _enemyPos;
		_enemy setDir 180;
		(group _enemy) setBehaviour "COMBAT";
		(group _enemy) setCombatMode "BLUE";
		_all append [_enemy, group _enemy];

		private _grp = createGroup [west, true];
		private _leaderPos = _base vectorAdd [0, -3.5, 0];
		private _leader = _grp createUnit ["B_Soldier_F", _leaderPos, [], 0, "NONE"];
		_leader setPosATL _leaderPos;
		_leader setDir _formDir;
		_grp setFormation "LINE";
		_grp setFormDir _formDir;
		private _subjectPos = _base vectorAdd [5, -3.5, 0];
		private _unit = _grp createUnit ["B_Soldier_F", _subjectPos, [], 0, "NONE"];
		_unit setPosATL _subjectPos;
		_unit setDir _formDir;
		{
			_x allowDamage false;
			_x allowFleeing 0;
			_x disableAI "AUTOCOMBAT";
		} forEach [_leader, _unit];
		// The leader only anchors the hold: pinned, prone behind the barrier, silent and blind to the fight.
		{ _leader disableAI _x; } forEach ["PATH", "FIREWEAPON", "TARGET", "AUTOTARGET"];
		_leader setUnitPos "DOWN";
		_leader setUnitCombatMode "BLUE";
		_grp setBehaviour "COMBAT";
		_grp setCombatMode (["YELLOW", "RED"] select (_role == "attack"));
		_grp enableAttack (_role == "attack");
		// During setup even a silent soldier can move off the slot. Keep
		// the exposed starting position until the common approach order.
		_unit disableAI "PATH";
		_unit setUnitCombatMode "BLUE";
		_all append [_leader, _unit, _grp];
		{ [_x, _id] call BCB_watchTrialUnit; } forEach [_unit, _leader, _enemy];
		_lanes pushBack [_unit, _leader, _enemy, _wall, _base, _role, createHashMap, _leaderPos];
	} forEach _roles;

	private _ready = true;
	{ if !([_x select 0, 8] call BCT_waitUnitInit && { [_x select 1, 8] call BCT_waitUnitInit } && { [_x select 2, 8] call BCT_waitUnitInit }) then { _ready = false; }; } forEach _lanes;
	[_ready, format ["%1: fixture units should initialise", _name]] call BCT_assertTrue;
	{ (_x select 0) doFollow (_x select 1); } forEach _lanes;

	// Hold the formation facing north, as a mission order would, so the slot stays where it is.
	private _pinFormation = {
		{
			private _leader = _x select 1;
			if (abs (((formationDirection _leader) - _formDir + 540) mod 360 - 180) > 1) then { (group _leader) setFormDir _formDir; };
		} forEach _lanes;
	};
	private _settleUntil = time + 6;
	private _personal = {
		_this params ["_unit", "", "_enemy"];
		private _raw = _unit targetKnowledge _enemy;
		(_raw select 1) && { (_raw select 2) > 0 }
	};
	while { time < _settleUntil || { time < _settleUntil + 6 && { _lanes findIf { !(_x call _personal) } >= 0 } } } do {
		call _pinFormation;
		{ if (formationLeader (_x select 0) != (_x select 1)) then { (_x select 0) doFollow (_x select 1); }; } forEach _lanes;
		sleep 0.1;
	};
	{
		_x params ["_unit", "_leader", "_enemy"];
		[[_unit, _enemy] call BCB_isExposed, format ["%1 lane %2: the subject should start exposed", _name, _forEachIndex]] call BCT_assertTrue;
		(_x select 6) set ["seenAtStart", [0, 1] select (_x call _personal)];
	} forEach _lanes;

	{
		_x params ["_unit", "", "_enemy", "", "", "", "_stats"];
		_unit setVariable ["BCB_holdLane", [_enemy, _stats]];
		_unit addEventHandler ["FiredMan", {
			params ["_unit", "_weapon", "", "", "", "", "_bullet"];
			if (_weapon != primaryWeapon _unit) exitWith {};
			(_unit getVariable "BCB_holdLane") params ["_enemy", "_stats"];
			_stats set ["shots", (_stats getOrDefault ["shots", 0]) + 1];
			if (!("tShotAbs" in _stats) && { [_unit, "move"] call bcombat_fnc_owner_holds }) then { _stats set ["tShotAbs", time]; };
			_bullet setVariable ["BCB_holdIssue", [_unit, _stats getOrDefault ["screenNow", 0]]];
		}];
		_enemy setVariable ["BCB_holdStats", _stats];
		_enemy addEventHandler ["FiredMan", {
			private _stats = (_this select 0) getVariable "BCB_holdStats";
			_stats set ["enemyShots", (_stats getOrDefault ["enemyShots", 0]) + 1];
		}];
		_enemy addEventHandler ["HitPart", {
			(_this select 0) params ["", "_from", "_bullet"];
			(_bullet getVariable ["BCB_holdIssue", [objNull, 0]]) params ["_unit", "_count"];
			if (isNull _unit || { _unit != _from }) exitWith {};
			_bullet setVariable ["BCB_holdIssue", nil];
			private _stats = (_unit getVariable "BCB_holdLane") select 1;
			private _key = ["otherHits", "screenHits"] select (_count == 3);
			_stats set [_key, (_stats getOrDefault [_key, 0]) + 1];
		}];
	} forEach _lanes;

	// Observer truth: torso hit points hidden from the enemy's eyes by anything solid.
	private _screen = {
		params ["_unit", "_enemy"];
		private _from = eyePos _enemy;
		{
			private _to = _unit modelToWorldWorld (_unit selectionPosition [_x, "HitPoints"]);
			(lineIntersectsSurfaces [_from, _to, _unit, _enemy, true, 1, "FIRE", "GEOM"]) isNotEqualTo []
		} count ["pelvis", "spine2", "spine3"]
	};
	private _eventAt = createHashMapFromArray [["moved", 14], ["opposed", 6], ["renew", 20], ["order", 6]];

	private _t0 = time;
	private _renew = [20, 21, 22, 23];
	private _done = [];
	while { time - _t0 < _window } do {
		private _t = time - _t0;
		(_lanes apply { _x select 0 }) call BCB_sampleTrialTargets;
		{
			_x params ["_unit", "_leader", "_enemy", "_wall", "_base", "_role", "_stats"];
			if (!("hit" in _stats)) then {
				_stats set ["hit", true];
				isNil {
					_unit enableAI "PATH";
					_unit setUnitCombatMode (["YELLOW", "RED"] select (_role == "attack"));
					(group _enemy) setCombatMode "YELLOW";
					_enemy setUnitCombatMode "YELLOW";
					private _spot = _base vectorAdd [-1, [-1.5, -0.9] select (_role == "wall"), 0];
					// Give the task the soldier's own estimate. A true enemy
					// position is never a substitute for a failed acquisition.
					([_unit, _enemy] call bcombat_fnc_get_threat_anchor) params ["_known", "_point"];
					private _meta = createHashMapFromArray [["class", "hard"], ["height", ["low", "full"] select (_role == "wall")], ["threatASL", _point]];
					private _asked = (_stats get "seenAtStart") > 0 && { _known } && {
						[_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover,
							[[_spot, _wall, 0, _meta], _enemy, "request", -1, time + 10]] call bcombat_fnc_task_set
					};
					_stats set ["asked", [0, 1] select _asked];
					if (_asked) then { [_unit, _spot, 25] call bcombat_fnc_cover_blacklist_add; };
				};
			};
			// Arma can switch a combat mode back on its own, so the ceasefire also locks the enemy's weapon.
			if (_t >= 6 && { _role != "opposed" } && { !("ceasefire" in _stats) }) then {
				_stats set ["ceasefire", true];
				(group _enemy) setCombatMode "BLUE";
				_enemy setUnitCombatMode "BLUE";
				_enemy disableAI "FIREWEAPON";
			};
			{
				private _key = format ["pass%1", _x];
				if (_t >= _x && { !(_key in _stats) }) then {
					_stats set [_key, true];
					isNil { [_unit, _enemy] call BCB_closePass; };
				};
			} forEach ([[], _renew] select (_role == "renew"));
			if (_t < 20) then { call _pinFormation; };
			// Holding: bCombat's cover claim without the move task, so travel to the spot does not count.
			private _holding = [_unit, "move"] call bcombat_fnc_owner_holds && { ([_unit] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" };
			if (_holding && { !("tHoldAbs" in _stats) }) then { _stats set ["tHoldAbs", time]; _stats set ["holdPos", getPosATL _unit]; };
			if (_holding) then { _stats set ["driftMax", (_stats getOrDefault ["driftMax", 0]) max ((getPosATL _unit) distance2D (_stats get "holdPos"))]; };
			private _body = [_unit, _enemy] call _screen;
			_stats set ["screenNow", _body];
			private _raw = _unit targetKnowledge _enemy;
			_raw params ["", "_personal", "_seen", "_endangered"];
			private _fix = _personal && { _seen > 0 } && { time - _seen <= 1 };
			private _age = time - (_seen max _endangered);
			private _vis = [_unit, "VIEW", _enemy];
			private _view = (_vis checkVisibility [eyePos _unit, eyePos _enemy]) > 0.5 || { (_vis checkVisibility [eyePos _unit, aimPos _enemy]) > 0.5 };
			private _still = vectorMagnitude (velocity _unit) < 0.5;
			private _stance = stance _unit;
			private _peek = (_unit getVariable ["bcombat_peek_stance", ""]) != "";
			private _level = _unit getVariable ["bcombat_suppression_level", 0];
			if (_view || { !("lastViewAbs" in _stats) }) then { _stats set ["lastViewAbs", time]; };
			private _event = _eventAt getOrDefault [_role, -1];
			// The move waits for 13 s without a clear view, so the engine has stopped following the enemy (34 s at most).
			// The order comes during the first look from the hold, or at 16 s.
			private _due = _event >= 0 && { _t >= _event }
				&& { _role != "moved" || { time - (_stats get "lastViewAbs") >= 13 } || { _t >= 34 } }
				&& { _role != "order" || { _holding && { _peek } } || { _t >= 16 } };
			if (_due && { !("event" in _stats) }) then {
				_stats set ["event", _t];
				_stats set ["eventBlind", time - (_stats get "lastViewAbs")];
				switch (_role) do {
					case "moved": {
						private _hide = createVehicle ["Land_CncWall4_F", _base vectorAdd [30, 51, 0], [], 0, "CAN_COLLIDE"];
						_hide setDir 0;
						_done pushBack _hide;
						_enemy setPosATL (_base vectorAdd [30, 54, 0]);
					};
					case "order": {
						_stats set ["orderFrom", getPosATL _unit];
						_stats set ["orderInLook", [0, 1] select (_holding && { _peek })];
						_unit doMove (_base vectorAdd [-14, -14, 0]);
					};
				};
			};
			if (_role == "order" && { "event" in _stats } && { _t - (_stats get "event") <= 10 }) then {
				private _moved = _unit distance2D (_stats get "orderFrom");
				_stats set ["orderMoved", _moved];
				if (_moved >= 1 && { !("tOrderMove" in _stats) }) then { _stats set ["tOrderMove", _t - (_stats get "event")]; };
			};

			private _afterEvent = "event" in _stats;
			if (_holding && { _view } && { !("tViewAbs" in _stats) }) then { _stats set ["tViewAbs", time]; };
			if (_peek && { !(_stats getOrDefault ["peekWas", false]) }) then {
				_stats set ["peekEnters", (_stats getOrDefault ["peekEnters", 0]) + 1];
				if (_afterEvent) then { _stats set ["afterEventPeeks", (_stats getOrDefault ["afterEventPeeks", 0]) + 1]; };
			};
			_stats set ["peekWas", _peek];
			if (_holding && { _stance != (_stats getOrDefault ["stanceWas", _stance]) }) then {
				_stats set ["stanceChanges", (_stats getOrDefault ["stanceChanges", 0]) + 1];
			};
			_stats set ["stanceWas", _stance];
			{
				if (_x select 1) then { _stats set [_x select 0, (_stats getOrDefault [_x select 0, 0]) + 0.1]; };
			} forEach [
				["holdS", _holding],
				["jointS", _holding && { _body == 3 } && { _view }],
				["coverViewS", _holding && { _body >= 2 } && { _view }],
				["obsS", _holding && { _view }],
				["blindS", _holding && { _personal } && { _age < 30 } && { !_view }],
				["exposedHoldS", _holding && { _body < 3 }],
				["exposedStillS", _still && { _body < 3 }],
				["upHoldS", _holding && { _stance == "STAND" }],
				["upPressS", _holding && { _stance == "STAND" } && { _level > 30 }],
				["peekS", _holding && { _peek }],
				["afterEventUpS", _afterEvent && { _stance == "STAND" }]
			];
			// A coarse replay trace for the evidence viewer: one line per lane every 0.5 s.
			if ((round (_t * 10)) mod 5 == 0) then {
				private _p = getPosASL _unit;
				diag_log format ["[BCB_HOLD] %1 %2 %3 %4 %5 %6 %7 %8 %9 %10 %11 %12 %13 %14",
					_forEachIndex, _t toFixed 1, (_p select 0) - (_base select 0) toFixed 2, (_p select 1) - (_base select 1) toFixed 2,
					_stance, [0, 1] select _holding, _body, [0, 1] select _view, [0, 1] select _fix, [0, 1] select _peek,
					_stats getOrDefault ["shots", 0], round _level, ([_unit] call bcombat_fnc_task_get_name) select [12], currentCommand _unit splitString " " joinString "_"];
			};
		} forEach _lanes;
		sleep 0.1;
	};

	{
		_x params ["_unit", "_leader", "_enemy", "_wall", "_base", "_role", "_stats"];
		private _entries = ([_unit] call BCT_ownerEntries) select { (_x select 0) >= _t0 && { (_x select 1) == "cover" } };
		private _release = _entries select { (_x select 2) == "released" };
		private _tHold = _stats getOrDefault ["tHoldAbs", -1];
		private _since = {
			params ["_key"];
			private _at = _stats getOrDefault [_key, -1];
			["na", (_at - _tHold) toFixed 1] select (_at >= 0 && { _tHold >= 0 })
		};
		private _hasEvent = _role in _eventAt;
		private _pairs = [
			["role", _role],
			["held", [0, 1] select (_tHold >= 0)],
			["tHold", ["na", (_tHold - _t0) toFixed 1] select (_tHold >= 0)],
			["releaseReason", ["na", ((_release select 0) param [5, "na"]) splitString " " joinString "_"] select (_release isNotEqualTo [])],
			["tRelease", ["na", (((_release select 0) select 0) - _t0) toFixed 1] select (_release isNotEqualTo [])]
		];
		{ _pairs pushBack [_x, (_stats getOrDefault [_x, 0]) toFixed 1]; } forEach
			["holdS", "jointS", "coverViewS", "obsS", "blindS", "exposedHoldS", "exposedStillS", "upHoldS", "upPressS", "peekS", "driftMax"];
		{ _pairs pushBack [_x, _stats getOrDefault [_x, 0]]; } forEach ["stanceChanges", "peekEnters", "shots", "screenHits", "otherHits", "enemyShots"];
		_pairs append [
			["tView", ["tViewAbs"] call _since],
			["eventAt", ["na", (_stats getOrDefault ["event", 0]) toFixed 1] select (_role == "moved" && { "event" in _stats })],
			["eventBlind", ["na", (_stats getOrDefault ["eventBlind", 0]) toFixed 1] select (_role == "moved" && { "event" in _stats })],
			["tShot", ["tShotAbs"] call _since],
			["afterEventPeeks", ["na", _stats getOrDefault ["afterEventPeeks", 0]] select _hasEvent],
			["afterEventUpS", ["na", (_stats getOrDefault ["afterEventUpS", 0]) toFixed 1] select _hasEvent],
			["orderMoved", ["na", (_stats getOrDefault ["orderMoved", 0]) toFixed 1] select (_role == "order")],
			["tOrderMove", ["na", (_stats getOrDefault ["tOrderMove", -1]) toFixed 1] select (_role == "order" && { "tOrderMove" in _stats })],
			["orderInLook", ["na", str (_stats getOrDefault ["orderInLook", 0])] select (_role == "order")],
			["endClaim", [0, 1] select ([_unit, "move"] call bcombat_fnc_owner_holds)],
			["seenAtStart", _stats getOrDefault ["seenAtStart", 0]],
			["asked", _stats getOrDefault ["asked", 0]]
		];
		[_name, _forEachIndex, _pairs] call BCB_emit;
		private _lane = _forEachIndex;
		{ diag_log format ["[BCB_HOLD_LOG] %1 %2", _lane, _x]; } forEach ([_unit] call BCT_ownerEntries);
	} forEach _lanes;
	[_all + _done] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_owner_log_size = _savedLogSize;
