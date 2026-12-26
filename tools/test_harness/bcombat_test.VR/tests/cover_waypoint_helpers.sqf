// Twin groups get the same mission edits. Only one gets a cover request.
// A later turn distinguishes a live route from continuing to the old point.
BCT_routeSettled = ["settled","sameTeam","split","pointSplit","join","pointJoin","sameMove","offRoute","duoCover","sibling"];
BCT_routeDuos = ["duoCover","leaderFirst","partnerFirst"];

BCT_routePartner = {
	params ["_team"];
	private _ok = [_team select 1,"ordinary","control"] call BCT_submitCoverLaunch;
	[_ok, "partner accepted a separate cover task"] call BCT_assertTrue;
};

BCT_routeSetup = {
	params ["_u", "_team", "_point", "_case"];
	switch (_case) do {
		case "acting": { doStop leader _u; };
		case "isolated"; case "join": { { doStop _x } forEach (_team select [1]); };
		case "private"; case "pointJoin": { _u doMove _point; };
		case "team"; case "gain"; case "pointSplit"; case "offRoute": { _team doMove _point; };
	};
};

BCT_routeKeepsPoint = ["private","team","gain","sameTeam","pointSplit","pointJoin","sameMove","offRoute"];

BCT_routePlan = {
	params ["_u", "_pos"];
	private _plan = expectedDestination _u;
	currentCommand _u == "MOVE" && { (_plan param [1, ""]) == "LEADER PLANNED" }
		&& { (_plan select 0) distance2D _pos < 0.1 }
};

BCT_routeEdit = {
	params ["_u", "_case"];
	isNil {
		{
			_x params ["_actor", "_team", "_point", "_west"];
			private _g = group _actor;
			private _wp = [_g, currentWaypoint _g];
			switch (_case) do {
				case "steady"; case "hopClear"; case "openingClear"; case "routeClear"; case "cross": {};
				case "append": { _g addWaypoint [_west, 0]; };
				case "near"; case "far": {
					private _distance = [0.05, 0.15] select (_case == "far");
					_wp setWaypointPosition [_point vectorAdd [_distance, 0, 0], 0];
					[waypointPosition _wp distance2D _point, _distance, 0.01, "waypoint displacement"] call BCT_assertNear;
				};
				case "gain"; case "refresh": { _wp setWaypointPosition [_point, 0]; };
				case "advance"; case "index": { _g setCurrentWaypoint [_g, (_wp select 1) + 1]; };
				case "replace"; case "delete"; case "reuse": { deleteWaypoint _wp; };
				case "radius": { _wp setWaypointCompletionRadius 20; };
				case "type": { _wp setWaypointType "SAD"; };
				case "hold": { _wp setWaypointType "HOLD"; };
				case "shape": { _g setFormation "LINE"; };
				case "sibling": { doStop (_team select 2); };
				case "sameTeam": { _team doMove _point; };
				case "sameMove": { _actor doMove _point; };
				case "split"; case "pointSplit"; case "offRoute": { { doStop _x } forEach (_team select [1]); };
				case "join"; case "pointJoin": { { _x doFollow _actor } forEach (_team select [1]); };
				case "duoCover": { [_team] call BCT_routePartner; };
				case "leaderFirst"; case "partnerFirst"; case "oneOfTwo": {};
				default { _wp setWaypointPosition [_west, 0]; };
			};
		} forEach (_u getVariable "BCT_routePair");
		_u setVariable ["BCT_editFrame", diag_frameNo];
	};
	if (canSuspend && { _case in BCT_routeSettled }) then { sleep 0.2; };
	// The partner goes first and the leader after him. In the mod a leader waits for followers who have a cover task when his
	// own begins (bcombat_fnc_cover_wait_followers). This one got his later, so the fixture waits in his place. A leader who
	// leaves in between changes his partner's plan, and the partner's start is refused as "new order before launch".
	if (canSuspend && { _case == "duoCover" }) then {
		private _teams = (_u getVariable "BCT_routePair") apply { _x select 1 };
		private _until = time + 3;
		waitUntil {
			sleep 0.02;
			time >= _until || { _teams findIf {
				([_x select 1, "moving"] call BCT_ownerEntries) isEqualTo [] || { count formationMembers (_x select 0) >= 2 }
			} < 0 }
		};
	};
	_u setVariable ["BCT_attachedAfter", count formationMembers _u >= 2];
};

BCT_routeClean = {
	params ["_u", ["_partnerMoving", false]];
	!([_u, "move"] call bcombat_fnc_owner_holds)
		&& { !([_u] call bcombat_fnc_cover_moving) && { ([_u] call bcombat_fnc_cover_hold) isEqualTo [] } }
		&& { ((group _u) getVariable ["bcombat_cover_blacklist", []]) findIf { !_partnerMoving || { (_x param [2,objNull]) == _u } } < 0 }
		&& { (["bcombat_task", "bcombat_hop", "bcombat_stance", "bcombat_task_ai_state", "bcombat_hop_ai_state"]
			findIf { !isNil { _u getVariable _x } }) < 0 }
		&& { getForcedSpeed _u == -1 }
		&& { (["TARGET", "AUTOTARGET", "MOVE", "PATH", "COVER"] findIf { !(_u checkAIFeature _x) }) < 0 }
};

BCT_routeRoster = {
	params ["_team"];
	_team apply { [currentCommand _x, _team find formLeader _x, _team find formationLeader _x] }
};

// Observe the first native issue or animated stride, including a hop that
// subsequently aborts and a short request that can only start by walking.
BCT_routeIssue = {
	params ["_u", "_method"];
	if (isNil { _u getVariable "BCT_routePair" } || { !isNil { _u getVariable "BCT_routeIssue" } }) exitWith {};
	private _prior = ([_u] call bcombat_fnc_cover_hold) param [2, []];
	_u setVariable ["BCT_routeIssue", [_method, time, diag_frameNo, canSuspend,
		_prior, ([_u, "routeGroup", false] call bcombat_fnc_cover_field) isEqualType grpNull, count formationMembers _u]];
};

BCT_routeObserve = {
	call BCT_beginCoverLaunch;
	BCT_routeTravel = bcombat_fnc_cover_travel;
	bcombat_fnc_cover_travel = {
		[_this select 0, "walk"] call BCT_routeIssue;
		_this call BCT_routeTravel
	};
	BCT_routePlay = bcombat_fnc_hop_play;
	bcombat_fnc_hop_play = {
		[_this select 0, "hop"] call BCT_routeIssue;
		_this call BCT_routePlay
	};
};

BCT_routeRestore = {
	bcombat_fnc_cover_travel = BCT_routeTravel;
	bcombat_fnc_hop_play = BCT_routePlay;
	BCT_routeTravel = nil;
	BCT_routePlay = nil;
	call BCT_endCoverLaunch;
};

// The test can pin the edit to first issue. Both sides of the benchmark
// instead get it on return from the same scheduled path probe.
BCT_routePanel = {
	params ["_cases", ["_scenario", ""]];
	private _bench = _scenario != "";
	private _nextFrame = _scenario == "route_pending";
	private _settings = [bcombat_allow_driven_movement, bcombat_allow_halt_cover, bcombat_allow_initiative];
	bcombat_allow_driven_movement = true;
	bcombat_allow_halt_cover = false;
	bcombat_allow_initiative = false;
	if (_bench) then { call BCB_beginIsolationCheck; };
	private _units = [];
	private _pairs = [];
	{
		private _case = _x;
		private _id = _forEachIndex;
		private _pair = [];
		private _size = if (_case in BCT_routeDuos) then { 2 } else { [3,1] select (_case == "solo") };
		private _site = if (_bench) then {
			[850 + 3200 * (_id mod 3), 850 + 3200 * floor (_id / 3), 0]
		} else {
			[870 + 950 * (_id mod 7), 1180 + 1120 * floor (_id / 7), 0]
		};
		{
			private _base = _site vectorAdd [_x, 0, 0];
			private _g = createGroup [west, true];
			private _team = [];
			{
				private _pos = _base vectorAdd _x;
				private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
				_u setPosATL _pos;
				_u setDir 0;
				_u allowDamage false;
				_u allowFleeing 0;
				if (_bench) then { [_u, _id] call BCB_watchTrialUnit; };
				_team pushBack _u;
			} forEach ([[0,0,0], [5,-5,0], [-5,-5,0]] select [0, _size]);
			_g setBehaviour "AWARE";
			_g setCombatMode "BLUE";
			_units append _team;
			_pair pushBack [_team select (parseNumber (_case == "acting")), _team, _base vectorAdd [0,320,0],
				_base vectorAdd [-220,65,0], _base vectorAdd [-320,30,0]];
		} forEach [0, 410];
		_pairs pushBack _pair;
	} forEach _cases;
	{ [[_x] call BCT_waitUnitInit, "route member initialized"] call BCT_assertTrue; } forEach _units;
	{
		private _case = _cases select _forEachIndex;
		{
			_x params ["_u", "", "_point", "_west"];
			private _g = group _u;
			_g addWaypoint [[_point, _west] select (_case in ["gain","offRoute"]), 0];
			if (_case in ["replace", "advance"]) then { _g addWaypoint [_west, 0]; };
			if (_case in ["reuse", "index"]) then { _g addWaypoint [_point, 0]; };
		} forEach _x;
	} forEach _pairs;
	// Establish a moving route first. The array order deliberately has the
	// same destination as the original route, except in the reverse test.
	[[{
		_pairs findIf {
			_x findIf {
				private _g = group (_x select 0);
				!([leader _g, waypointPosition [_g, 1]] call BCT_routePlan)
			} >= 0
		} < 0
	}, 6] call BCT_waitUntil, "initial waypoints planned"] call BCT_assertTrue;
	{
		private _case = _cases select _forEachIndex;
		{
			_x params ["_u", "_team", "_point"];
			[_u,_team,_point,_case] call BCT_routeSetup;
		} forEach _x;
	} forEach _pairs;
	private _since = time;
	[[{
		time - _since > 3 && { _pairs findIf {
			_x findIf {
				_x params ["_u", "", "_point"];
				!([_u, _point] call BCT_routePlan) || { _u != formLeader _u } || { _u != formationLeader _u }
					|| { vectorMagnitude velocity _u < 1 }
			} >= 0
		} < 0 }
	}, 10, 0.1] call BCT_waitUntil, "self-led plans and actual travel before offer"] call BCT_assertTrue;

	call BCT_routeObserve;
	private _requests = _pairs apply { [] };
	private _dispatch = {
		params ["_indexes"];
		isNil {
			{
				private _index = _x;
				private _pair = _pairs select _index;
				private _case = _cases select _index;
				(_pair select 0) params ["_u", "_team"];
				private _forward = _case in ["hop", "hopClear", "opening", "openingClear", "route", "routeClear", "fallback"];
				private _opening = _case in ["opening", "openingClear"];
				private _short = _case in ["hop", "hopClear", "cross", "fallback"];
				private _leg = [19,8] select _short;
				// He runs toward this spot at 5 m/s until his script has checked the way, and a hop needs a second of
				// running left ("no room to blend"). The longest whole hop is 12 m.
				if (!_bench && { _case in ["hop", "hopClear"] }) then { _leg = 11; };
				private _route = _case in ["route", "routeClear"];
				private _path = switch (true) do {
					case _opening: { "partial" };
					case _route: { "route" };
					default { ["ordinary","fallback"] select (_case == "fallback") };
				};
				private _trigger = ["request","incoming fire"] select (_opening || _route);
				private _origin = getPosATL _u;
				private _ahead = [0,_leg,0];
				// "Forward" is the way he runs. Where earlier tests have fought the engine bends his route north by up to
				// 48 degrees, and the mod rightly refuses a hop that far off his stride.
				if (!_bench && { vectorMagnitude velocity _u > 1 }) then {
					private _run = [0,0,0] getDir velocity _u;
					_ahead = [_leg * sin _run, _leg * cos _run, 0];
				};
				private _aside = [_leg,0,0];
				// A runner is taken over for cover 90 degrees or more off his run. Right beside him some requests fell short of it.
				if (!_bench && { _case == "cross" } && { vectorMagnitude velocity _u > 1 }) then {
					private _run = ([0,0,0] getDir velocity _u) + 105;
					_aside = [_leg * sin _run, _leg * cos _run, 0];
				};
				private _spot = _origin vectorAdd ([_aside, _ahead] select _forward);
				_spot set [2,0];
				_u setVariable ["BCT_routePair", _pair];
				_u setVariable ["BCT_editCase", _case];
				private _probe = if ((_bench && { !_nextFrame }) || { _case in BCT_routeSettled }) then { BCT_routeEdit } else { {} };
				_u setVariable ["BCT_launchCase", [_path, _case, _probe]];
				_u setVariable ["BCT_attachedBefore", count formationMembers _u >= 2];
				private _s = [_u, objNull, false, _trigger, 0, bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
				// The two simultaneous controls impose no sleep or order of execution.
				if (_case == "partnerFirst") then { { [_x select 1] call BCT_routePartner } forEach _pair; };
				private _admitted = [_s, [_spot, objNull, 2, createHashMap]] call bcombat_fnc_cover_dispatch;
				if (_case == "leaderFirst") then { { [_x select 1] call BCT_routePartner } forEach _pair; };
				[_admitted, "move", _case + " admitted"] call BCT_assertEqual;
				_requests set [_index, [_u, diag_frameNo, _spot, _leg, 0, time, 0]];
			} forEach _indexes;
			if (_nextFrame) then {
				BCT_nextEdits = _requests apply { [_x select 0, (_x select 0) getVariable "BCT_editCase"] };
				BCT_requestFrame = diag_frameNo;
				addMissionEventHandler ["EachFrame", {
					if (diag_frameNo <= BCT_requestFrame) exitWith {};
					removeMissionEventHandler ["EachFrame", _thisEventHandler];
					{ _x call BCT_routeEdit; } forEach BCT_nextEdits;
					BCT_nextEdits = nil;
					BCT_requestFrame = nil;
				}];
			};
		};
	};
	// All cover scripts share three milliseconds a frame. With some forty started at once a hop's plan waited up to
	// 0.9 s, and the running soldier was by then too near the spot, or past where the plan had him, for the hop to
	// start: the mod walks him there instead. Six hops at once still cost the short opening its plan in one mission of
	// eight (docs/research/late_orders.md). So the test sends the hops one by one, each when the one before has
	// decided, and then the rest. The benchmark compares two builds under the same load and sends all at once.
	private _all = [];
	{ _all pushBack _forEachIndex; } forEach _cases;
	private _hops = if (_bench) then { [] } else {
		_all select { (_cases select _x) in ["hop","opening","route","hopClear","openingClear","routeClear"] }
	};
	private _queue = (_hops apply { [_x] }) + ([[], [_all - _hops]] select (count _all > count _hops));
	private _sentNow = _queue deleteAt 0;
	[_sentNow] call _dispatch;
	private _decided = {
		_sentNow findIf {
			private _u = (_requests select _x) select 0;
			isNil { _u getVariable "BCT_routeIssue" } && { ([_u, "abandoned"] call BCT_ownerEntries) isEqualTo [] }
		} < 0
	};
	// Measure physical approach independently of the travel log. Sample
	// cleanup early enough that a reservation cannot time out on its own.
	private _start = time;
	private _sampled = [];
	waitUntil {
		sleep 0.1;
		if (_bench) then { _units call BCB_sampleTrialTargets; };
		if (_queue isNotEqualTo [] && { call _decided || { time - _start > 3 } }) then {
			_sentNow = _queue deleteAt 0;
			[_sentNow] call _dispatch;
			_start = time;
		};
		{
			if (_x isEqualTo []) then { continue };
			_x params ["_u", "", "_spot", "_leg", "_peak", "_sent", "_stride"];
			private _sampleNow = !(_forEachIndex in _sampled) && { time - _sent >= 1.5 };
			private _gain = _leg - (_u distance2D _spot);
			_x set [4, _peak max _gain];
			// Confirm motion with the requested forward animation while
			// the hop still owns travel. A later native walk cannot qualify.
			private _hop = _u getVariable "bcombat_hop";
			if (!isNil "_hop" && { _gain > _stride } && { (_hop get "ownMoveDest") isEqualTo [] }
				&& { (_hop get "moveOff") == 0 } && { (_hop get "animAt") >= 0 } && { (_hop get "braking") == "" }
				&& { ((_u getVariable ["BCT_routeIssue",[]]) param [0,""]) == "hop" }
				&& { toLowerANSI animationState _u == (_hop get "moveL") }
				&& { vectorMagnitude velocity _u > 1 }) then { _x set [6, _gain]; };
			if (_sampleNow) then {
				_sampled pushBack _forEachIndex;
				if ((_cases select _forEachIndex) == "fallback") then {
					[getForcedSpeed _u, 1.5, "veto preserves speed cap"] call BCT_assertEqual;
					_u forceSpeed -1;
				};
				_u setVariable ["BCT_cleanEarly", [_u, (_cases select _forEachIndex) in BCT_routeDuos] call BCT_routeClean];
			};
		} forEach _requests;
		time - _start >= 15
	};
	call BCT_routeRestore;

	isNil {
		{
			private _case = _cases select _forEachIndex;
			{
				_x params ["_u", "_team", "", "", "_turn"];
				_x pushBack getPosATL _u;
				private _g = group _u;
				if (_case == "delete") then {
					_g setCurrentWaypoint (_g addWaypoint [_turn, 0]);
				} else {
					private _wp = [_g, currentWaypoint _g];
					if (_case in ["hold","type"]) then { _wp setWaypointType "MOVE"; };
					_wp setWaypointPosition [_turn, 0];
				};
			} forEach _x;
		} forEach _pairs;
	};
	private _until = time + 14;
	waitUntil {
		sleep 0.25;
		if (_bench) then { _units call BCB_sampleTrialTargets; };
		time >= _until
	};
	private _results = [];
	{
		_x params ["_u", "_frame", "", "", "_peak", "_at", "_stride"];
		private _case = _cases select _forEachIndex;
		private _pointOrder = _case in BCT_routeKeepsPoint;
		private _pair = _pairs select _forEachIndex;
		private _partnerStarts = 0;
		private _partnerClean = true;
		private _partnerLog = [];
		if (_case in BCT_routeDuos) then {
			{
				private _partner = _x select 1 select 1;
				if (([_partner,"moving"] call BCT_ownerEntries) isNotEqualTo []) then { _partnerStarts = _partnerStarts + 1; };
				_partnerLog pushBack (([_partner] call BCT_ownerEntries) apply { [(_x select 0) toFixed 2, _x select 2, _x select 4, _x select 5] });
				if !([_partner] call BCT_routeClean) then { _partnerClean = false; };
			} forEach _pair;
			if (_case == "duoCover") then { [_partnerStarts, 2, format ["both partners moved to cover (%1)", _partnerLog]] call BCT_assertEqual; };
		};
		private _outcomes = _pair apply {
			_x params ["_actor", "_team", "_point", "", "_turn", "_from"];
			private _d = (getPosATL _actor) vectorDiff _from;
			private _gain = [-(_d select 0), _d select 1] select _pointOrder;
			private _ok = _gain > 10 && { [_actor, [_turn, _point] select _pointOrder] call BCT_routePlan };
			[_ok, _gain, [_team] call BCT_routeRoster]
		};
		(_outcomes select 0) params ["_ok", "_gain", "_roster"];
		(_outcomes select 1) params ["_control", "_controlGain", "_controlRoster"];
		// Keep the original private duty in the benchmark even when the
		// regression test expects the detour to follow the edited waypoint.
		(_pair select 0) params ["", "", "", "", "_turn", "_from"];
		private _turned = (_from distance2D _turn) - (_u distance2D _turn) > 10 && { [_u, _turn] call BCT_routePlan };
		private _issue = _u getVariable ["BCT_routeIssue", []];
		private _edit = _u getVariable ["BCT_editFrame", -1];
		private _veto = ([_u, "abandoned"] call BCT_ownerLastEntry) param [5, ""];
		private _handback = ([_u, "released"] call BCT_ownerLastEntry) param [4, ""];
		private _arrived = ([_u] call BCT_ownerEntries) findIf { (_x select 2) in ["holding","arrived"] } >= 0;
		private _clean = _partnerClean && { [_u] call BCT_routeClean };
		private _immediate = _u getVariable ["BCT_cleanEarly", false];
		private _probe = _u getVariable ["BCT_launchSeen", []];
		private _method = _issue param [0, "none"];
		[_edit >= 0 && { _nextFrame || { _probe param [0, false] } }, _case + " mission intervention"] call BCT_assertTrue;
		if (_nextFrame) then { [_edit - _frame, 1, _case + " next-frame edit"] call BCT_assertEqual; };
		diag_log format ["[BCOMBAT_TEST] INFO route launch %1 %2 edit %3 first %4 peak %5 release %6 refusal %7 result/control %8 clean %9 probe %10 starts %11",
			clientOwner, _case, _edit, _issue, _peak, _handback, _veto, _outcomes, [_immediate, _clean], _probe, _u getVariable ["BCT_hopStarts", []]];
		_results pushBack createHashMapFromArray [
			["case", _case], ["first", _method], ["approach", _peak], ["forwardHop", _stride],
			["started", ([_u,"moving"] call BCT_ownerEntries) isNotEqualTo []],
			["delay", if (_issue isEqualTo []) then { "na" } else { (_issue select 1) - _at }],
			["offset", if (_issue isEqualTo []) then { "na" } else { (_issue select 2) - _edit }],
			["arrived", _arrived], ["replay", _handback == "doMove prior move"],
			["gain", _gain], ["controlGain", _controlGain], ["control", _control], ["obeyed", _ok],
			["turned", _turned], ["handback", _handback], ["rosters", [_roster, _controlRoster]],
			["roster", _roster isEqualTo _controlRoster], ["clean", _clean], ["early", _immediate],
			["before", _u getVariable "BCT_attachedBefore"], ["after", _u getVariable ["BCT_attachedAfter", false]],
			["partnerStarts", _partnerStarts],
			["refusal", _veto], ["boundary", _u getVariable ["BCT_boundary", []]], ["scheduled", _issue param [3, false]]
		];
	} forEach _requests;
	[_units findIf { !local _x || { !local group _x } || { !alive _x } } < 0, "local groups and units at end"] call BCT_assertTrue;
	if (_bench) then { [_scenario] call BCB_endIsolationCheck; };
	[_units] call BCT_cleanup;
	bcombat_allow_driven_movement = _settings select 0;
	bcombat_allow_halt_cover = _settings select 1;
	bcombat_allow_initiative = _settings select 2;
	_results
};
