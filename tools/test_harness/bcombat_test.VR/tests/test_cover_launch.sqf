// A replacement order in the scheduler gap wins even before its destination settles.
private _units = [];
{
	private _base = [1530,2600+80*_forEachIndex,0];
	private _u = [west,_base] call BCT_spawnUnit;
	_units pushBack _u;
	[[_u] call BCT_waitUnitInit, "launch fixture"] call BCT_assertTrue;
	private _east = _base vectorAdd [19,0,0];
	isNil {
		private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_east,objNull,0],objNull,"incoming fire"]] call bcombat_fnc_task_set;
		[_ok,"accepted before replacement"] call BCT_assertTrue;
		[_u,_east,25] call bcombat_fnc_cover_blacklist_add;
		switch (_x) do {
			case "west": {
				_u doMove (_base vectorAdd [-50,0,0]);
				private _before = [_u] call bcombat_fnc_order_snapshot;
				_before set [3,[_east,"DoNotPlan"]];
				[[_u,_before,true] call bcombat_fnc_order_intact,"same MOVE string cannot hide a different destination"] call BCT_assertFalse;
			};
			case "stop": { doStop _u; };
			case "lock": { _u disableAI "PATH"; };
		};
	};
} forEach ["west","stop","lock","control"];
_units params ["_west","_stop","_lock","_control"];
[{ (getPosATL _west select 0) < 1527 && { (getPosATL _control select 0) > 1533 } },10,0.1] call BCT_waitUntil;
[(getPosATL _west select 0) < 1527,"mission Move progresses west"] call BCT_assertTrue;
[(getPosATL _control select 0) > 1533,"unchanged order progresses east"] call BCT_assertTrue;
[currentCommand _stop,"STOP","keep mission STOP"] call BCT_assertEqual;
[_lock checkAIFeature "PATH","keep PATH lock"] call BCT_assertFalse;
{
	[[_x,"move"] call bcombat_fnc_owner_holds,"no movement claim"] call BCT_assertFalse;
	[[_x,"moving"] call BCT_ownerEntries,[],"no cover command"] call BCT_assertEqual;
	[(group _x) getVariable ["bcombat_cover_blacklist",[]],[],"released reservation"] call BCT_assertEqual;
	[_x getVariable ["bcombat_stance",""],"","travel stance released"] call BCT_assertEqual;
} forEach [_west,_stop,_lock];
[isNil { _control getVariable "bcombat_move_to_cover_checktime" }, "raw cover task spends no dispatch budget"] call BCT_assertTrue;
[_units] call BCT_cleanup;

// Later window. The task has accepted the order snapshot by the time it probes
// the lane. Return the real plan unchanged, giving the mission one turn at the
// end of that scheduled probe. No sleeps or changes to the actual issuers.
private _cases = [];
{
	private _path = _x;
	{
		private _u = [west, [1730, 2600 + 40 * count _cases, 0]] call BCT_spawnUnit;
		_u setDir ([90, 0] select (_path == "prior"));
		_cases pushBack [_u, _path, _x, 0];
	} forEach ([["Move", "Stop", "control"], ["Move", "control"]] select (_path == "prior"));
} forEach ["ordinary", "whole", "partial", "route", "fallback", "prior"];
{ [[_x select 0] call BCT_waitUnitInit, "late order fixture"] call BCT_assertTrue; } forEach _cases;
// Both personal orders start north. Only one gets replaced.
private _prior = (_cases select { (_x select 1) == "prior" }) apply { _x select 0 };
{ _x doMove ((getPosATL _x) vectorAdd [0, 80, 0]); } forEach _prior;
[[{
	_prior findIf { currentCommand _x != "MOVE" || { (expectedDestination _x param [1, ""]) != "LEADER PLANNED" } } < 0
}, 4, 0.05] call BCT_waitUntil, "initial personal Moves planned"] call BCT_assertTrue;

call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call BCT_beginCoverLaunch;
{
	_x params ["_u", "_path", "_order"];
	private _delay = _path == "ordinary" && { _order == "control" };
	_u setVariable ["BCT_delayLaunch", _delay];
	[[_u, _path, _order, {
		params ["_man"];
		if (_man getVariable ["BCT_delayLaunch", false] && { canSuspend }) then {
			private _handle = (_man getVariable "bcombat_task") select 0;
			sleep 1.25;
			[[_man,objNull] call bcombat_fnc_evasive_cover,"move","pending task still owns the response after the search window"] call BCT_assertEqual;
			[(_man getVariable "bcombat_task") select 0,_handle,"no replacement during delay"] call BCT_assertEqual;
			_man setVariable ["BCT_delayLaunch",false];
		};
		[isNil { _man getVariable "bcombat_move_to_cover_checktime" }, "no charge during probe"] call BCT_assertTrue;
	}, true] call BCT_submitCoverLaunch, format ["%1 %2 accepted", _path, _order]] call BCT_assertTrue;
} forEach _cases;
// A hop can run east even while the new command is visible, then move west.
// Record the furthest excursion, including while the controls are travelling.
[{
	private _done = true;
	{
		_x params ["_u", "", "_order", "_peak"];
		private _dx = (getPosATL _u select 0) - 1730;
		_x set [3, _peak max _dx];
		if (_order == "control") then {
			if (_dx < 6) then { _done = false; };
		} else {
			if ([_u] call bcombat_fnc_has_task || { _order == "Move" && { _dx > -3 } }) then { _done = false; };
		};
	} forEach _cases;
	_done
}, 10, 0.05] call BCT_waitUntil;
call BCT_endCoverLaunch;
{
	_x params ["_u", "_path", "_order", "_peak"];
	private _log = [_u, "moving"] call BCT_ownerEntries;
	private _dx = (getPosATL _u select 0) - 1730;
	private _msg = format ["%1 %2", _path, _order];
	[_u getVariable "BCT_delayLaunch",_msg + " pending check completed"] call BCT_assertFalse;
	diag_log format ["[BCOMBAT_TEST] INFO launch %1, east peak %2 m, final %3 m, cmd %4, travel %5", _msg, _peak toFixed 1, _dx toFixed 1, currentCommand _u, _log];
	private _cmd = switch (_order) do { case "Move": { "MOVE" }; case "Stop": { "STOP" }; default { ["", "MOVE"] select (_path == "prior") }; };
	[_u getVariable ["BCT_launchSeen", []], [true, ["", "too far"] select (_path in ["ordinary", "prior"]), _cmd], _msg + " scheduled intervention before issue"] call BCT_assertEqual;
	[_u getVariable ["bcombat_move_to_cover_checktime",-1], [-1, (_u getVariable "BCT_admittedAt") + 10] select (_order == "control"),
		_msg + " original deadline only on issue"] call BCT_assertEqual;
	if (_path == "fallback" || { _order != "control" }) then {
		[getForcedSpeed _u, [-1, 1.5] select (_path == "fallback"), _msg + " mission speed"] call BCT_assertEqual;
	};
	if (_order == "control") then {
		[(_log param [0, []]) param [4, ""], ["direct hop", "doMove"] select !(_path in ["whole", "partial", "route"]), _msg + " launch method"] call BCT_assertEqual;
		[_dx >= 6, _msg + " travels east"] call BCT_assertTrue;
	} else {
		[_log isEqualTo [], _msg + " no stale launch"] call BCT_assertTrue;
		[_peak < 1 && { if (_order == "Move") then { _dx < -3 } else { abs _dx < 1 && { currentCommand _u == "STOP" } } }, _msg + " mission order wins"] call BCT_assertTrue;
		[[_u, "move"] call bcombat_fnc_owner_holds, _msg + " claim released"] call BCT_assertFalse;
		[(group _u) getVariable ["bcombat_cover_blacklist", []], [], _msg + " reservation released"] call BCT_assertEqual;
		[_u getVariable ["bcombat_stance", ""], "", _msg + " stance released"] call BCT_assertEqual;
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _cases;
[_cases apply { _x select 0 }] call BCT_cleanup;

// Interrupt a real short move. A cancelled script deliberately keeps running
// until the next identity check, as can happen during asynchronous terminate.
private _guards = [];
{
	private _u = [west, [1980, 2600 + 40 * _forEachIndex, 0]] call BCT_spawnUnit;
	_u setDir 90;
	_u disableAI "AUTOTARGET";
	_guards pushBack [_u, _x];
} forEach ["PATH", "MOVE", "COVER", "speed", "cancel", "replace", "refresh", "holdLock", "holdMove", "holdStop", "ended"];
{
	_x params ["_u", "_case"];
	[[_u] call BCT_waitUnitInit, _case + " initialized"] call BCT_assertTrue;
	if (_case in ["holdLock", "holdMove", "holdStop"]) then {
		private _point = getPosATL _u;
		doStop _u;
		[_u, _u, _point, [], time + 60, time + 60] call BCT_fakeCoverHold;
		[_u, "move", ["STOP", _point]] call bcombat_fnc_owner_note_issued;
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		[_u, "halt", _epoch] call bcombat_fnc_cover_adopt;
		_u setVariable ["BCT_heldEpoch", _epoch];
	};
} forEach _guards;
private _frame = diag_frameNo;
waitUntil { diag_frameNo - _frame > bcombat_owner_own_frames };
private _interrupt = {
	params ["_u", "_case"];
	switch (_case) do {
		case "PATH"; case "MOVE"; case "COVER": { _u disableAI _case; };
		case "speed": { _u forceSpeed 0; };
		case "holdLock": { _u disableAI "PATH"; };
		case "holdMove": { _u doMove ((getPosATL _u) vectorAdd [-50, 0, 0]); };
		case "holdStop": { doStop _u; };
		case "cancel"; case "replace": {
			isNil {
				private _handle = (_u getVariable "bcombat_task") select 0;
				[_u, _handle, true] call bcombat_fnc_task_clear;
				if (_case == "replace") then {
					private _goal = (getPosATL _u) vectorAdd [-50, 0, 0];
					[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 0]]] call bcombat_fnc_task_set, "replacement accepted"] call BCT_assertTrue;
					[_u, _goal, 25] call bcombat_fnc_cover_blacklist_add;
				};
			};
		};
		case "refresh": {
			// Age just this plan. The new Move arrives during the real re-probe.
			_u setVariable ["BCT_launchCase", ["whole", "Move", {}]];
			if (canSuspend) then { sleep 0.6; };
		};
		case "ended": { _u setVariable ["BCT_interruptAfterStart", true]; };
	};
};
call BCT_beginCoverLaunch;
BCT_launchStart = bcombat_fnc_hop_start;
bcombat_fnc_hop_start = {
	private _hop = _this call BCT_launchStart;
	private _u = _this select 0;
	if (canSuspend && { _u getVariable ["BCT_interruptAfterStart", false] } && { "start" in _hop }) then {
		_u doMove ((getPosATL _u) vectorAdd [-50, 0, 0]);
		[{ (_hop get "result") != "" }, 3, 0.05] call BCT_waitUntil;
		_u setVariable ["BCT_hopResult", _hop get "result"];
	};
	_hop
};
{
	_x params ["_u", "_case"];
	_u setVariable ["bcombat_move_to_cover_checktime", 9876];
	_u setVariable ["bcombat_smoke_grenades_checktime", 7654];
	[[_u, "whole", _case, _interrupt, true] call BCT_submitCoverLaunch, _case + " accepted"] call BCT_assertTrue;
} forEach _guards;
[{
	_guards findIf {
		_x params ["_u", "_case"];
		(_case != "replace" && { [_u] call bcombat_fnc_has_task })
			|| { _case in ["replace", "refresh", "holdMove", "ended"] && { (getPosATL _u select 0) >= 1977 } }
	} < 0
}, 8, 0.05] call BCT_waitUntil;
bcombat_fnc_hop_start = BCT_launchStart;
BCT_launchStart = nil;
call BCT_endCoverLaunch;
{
	_x params ["_u", "_case"];
	private _log = [_u, "moving"] call BCT_ownerEntries;
	private _seen = _u getVariable ["BCT_launchSeen", []];
	private _dx = (getPosATL _u select 0) - 1980;
	private _spots = (group _u) getVariable ["bcombat_cover_blacklist", []];
	[_u getVariable "bcombat_move_to_cover_checktime", [9876, (_u getVariable "BCT_admittedAt") + 10] select (_case == "ended"),
		_case + " preserve old commitment unless hop started"] call BCT_assertEqual;
	[_u getVariable "bcombat_smoke_grenades_checktime",7654,_case + " preserve smoke budget"] call BCT_assertEqual;
	[_seen select [0, 2], [true, ""], _case + " planned a short hop"] call BCT_assertEqual;
	if (_case == "replace") then {
		// The new walk may be taken over by a route hop when it is slow to start. A hop of the old task has no route.
		private _only = (_log param [0, []]) param [4, ""] == "doMove" && { (_log select [1]) findIf { !("route" in (_x param [5, ""])) } < 0 };
		[_dx < -3 && { [_u, "move"] call bcombat_fnc_owner_holds } && { _only }
			&& { count _spots == 1 && { (_spots select 0 select 0 select 0) < 1931 } },
			format ["only the new task owns the westward walk and its reservation (x=%1, log=%2, spots=%3)", _dx, _log, _spots]] call BCT_assertTrue;
		diag_log format ["[BCOMBAT_TEST] INFO launch replacement x=%1 log=%2", _dx, _log];
	} else {
		if (_case == "ended") then {
			[_u getVariable ["BCT_hopResult", ""], "order", "new order ended the first hop before the task resumed"] call BCT_assertEqual;
			[_log apply { _x select 4 }, ["direct hop"], "an ended hop cannot start fallback travel"] call BCT_assertEqual;
		} else {
			[_log, [], _case + " no launch"] call BCT_assertEqual;
		};
		if (_case in ["refresh", "holdMove", "ended"]) then {
			[_seen param [2, ""], ["MOVE", ""] select (_case == "ended"), _case + " command at probe return"] call BCT_assertEqual;
			[_dx < -3, _case + " moved west"] call BCT_assertTrue;
		} else {
			[abs _dx < 1, _case + " stayed put"] call BCT_assertTrue;
		};
		if (_case == "holdLock") then {
			[[_u, "trigger", ""] call bcombat_fnc_cover_field, "halt", "veto kept previous hold policy"] call BCT_assertEqual;
			[[_u] call bcombat_fnc_cover_halt_epoch, _u getVariable "BCT_heldEpoch", "veto kept previous halt epoch"] call BCT_assertEqual;
			[_u checkAIFeature "PATH", "prior hold kept mission lock"] call BCT_assertFalse;
		};
		if (_case in ["PATH", "MOVE", "COVER"]) then { [_u checkAIFeature _case, _case + " remained locked"] call BCT_assertFalse; };
		[currentCommand _u == "STOP", _case in ["holdLock", "holdStop"], _case + " STOP ownership"] call BCT_assertEqual;
		[[_u, "move"] call bcombat_fnc_owner_holds, _case == "holdLock", _case + " movement claim"] call BCT_assertEqual;
		[_spots, [], _case + " reservation released"] call BCT_assertEqual;
		[getForcedSpeed _u, [-1, 0] select (_case == "speed"), _case + " speed"] call BCT_assertEqual;
		[_u checkAIFeature "TARGET" && { !(_u checkAIFeature "AUTOTARGET") }, _case + " preserved AI features"] call BCT_assertTrue;
		{
			[isNil { _u getVariable _x }, _case + " cleared " + _x] call BCT_assertTrue;
		} forEach ["bcombat_stance", "bcombat_task", "bcombat_hop", "bcombat_task_ai_state", "bcombat_hop_ai_state"];
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _guards;
[_guards apply { _x select 0 }] call BCT_cleanup;

// No UI on the harness. Substitute just the player-leadership predicate.
// A follower with an editable formation slot may still take cover. A late
// personal order, a new human leader or a changed follower plan wins.
private _led = [];
private _people = [];
{
	private _base = [2650, 2480 + 150 * _forEachIndex, 0];
	private _ldr = [west, _base] call BCT_spawnUnit;
	private _g = group _ldr;
	private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [5,-5,0], [], 0, "NONE"];
	_g setBehaviour "AWARE";
	_g setCombatMode "BLUE";
	_g setVariable ["BCT_playerLed", _x in ["Move","Stop","clear"]];
	_people append [_ldr,_u];
	_led pushBack [_u,_x,_base vectorAdd [0,230,0]];
} forEach ["Move","Stop","clear","takeover","promoted"];
{ [[_x] call BCT_waitUnitInit, "launch follower initialized"] call BCT_assertTrue; } forEach _people;
{ group (_x select 0) addWaypoint [_x select 2, 0]; } forEach _led;
private _playerCover = bcombat_allow_player_group_cover;
private _playerLed = bcombat_fnc_is_player_led;
bcombat_fnc_is_player_led = { (group (_this select 0)) getVariable ["BCT_playerLed",false] };
[[{ _led findIf { !([_x select 0] call bcombat_fnc_in_formation) || { currentCommand (_x select 0) != "MOVE" } } < 0 },
	8, 0.05] call BCT_waitUntil, "followers on formation plans"] call BCT_assertTrue;
private _follower = (_led select 2) select 0;
bcombat_allow_player_group_cover = false;
[[_follower, getPosATL _follower] call bcombat_fnc_can_move_to_cover, "player squad opt-out"] call BCT_assertFalse;
bcombat_allow_player_group_cover = true;
call BCT_beginCoverLaunch;
{
	_x params ["_u", "_case"];
	_x pushBack (getPosATL _u select 0);
	[[_u, "ordinary", _case, {
		params ["_man", "_order"];
		if (_order == "takeover") then { group _man setVariable ["BCT_playerLed",true]; };
		if (_order == "promoted") then {
			doStop leader _man;
			[[{ formLeader _man == _man && { formationLeader _man == _man }
				&& { (expectedDestination _man param [1,""]) == "LEADER PLANNED" }
			}, 4, 0.05] call BCT_waitUntil, "former follower now leads its own plan"] call BCT_assertTrue;
		};
	}] call BCT_submitCoverLaunch, _case + " follower admitted"] call BCT_assertTrue;
} forEach _led;
[[{
	_led findIf {
		_x params ["_u","_case","","_x0"];
		private _dx = (getPosATL _u select 0) - _x0;
		if (_case == "clear") then { _dx < 5 } else {
			[_u] call bcombat_fnc_has_task || { _case == "Move" && { _dx > -3 } }
		}
	} < 0
}, 10, 0.05] call BCT_waitUntil, "control moved east and personal Move west"] call BCT_assertTrue;
call BCT_endCoverLaunch;
{
	_x params ["_u","_case"];
	[(_u getVariable ["BCT_launchSeen", []]) param [0,false], _case + " intervention before issue"] call BCT_assertTrue;
	[([_u, "moving"] call BCT_ownerEntries) isNotEqualTo [], _case == "clear", _case + " follower launch"] call BCT_assertEqual;
	if (_case == "Stop") then { [currentCommand _u,"STOP","player-led Stop retained"] call BCT_assertEqual; };
	if (_case == "promoted") then {
		[([_u,"abandoned"] call BCT_ownerLastEntry) param [5,""], "new order before launch", "follower veto retained"] call BCT_assertEqual;
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _led;
bcombat_fnc_is_player_led = _playerLed;
bcombat_allow_player_group_cover = _playerCover;
[_people] call BCT_cleanup;

// A higher-priority replacement must sample after the previous task's
// cleanup. Change only the waypoint type inside that cleanup, then restore
// MOVE before the scheduled task runs. A pre-cleanup snapshot misses both.
private _next = [west,[2850,2500,0]] call BCT_spawnUnit;
[[_next] call BCT_waitUnitInit, "preemption unit initialized"] call BCT_assertTrue;
private _wp = (group _next) addWaypoint [[2850,2800,0],0];
[[{ currentCommand _next == "MOVE" && { (expectedDestination _next param [1,""]) == "LEADER PLANNED" } },5] call BCT_waitUntil,
	"preemption on an active plan"] call BCT_assertTrue;
isNil {
	private _old = (getPosATL _next) vectorAdd [-19,0,0];
	private _s = [_next,objNull,false,"request",-1,bcombat_task_prio_initiative] call bcombat_fnc_cover_situation;
	[[_s,[_old,objNull,0,createHashMap]] call bcombat_fnc_cover_dispatch, "move", "first request pending"] call BCT_assertEqual;
	private _clearPending = bcombat_fnc_task_clear;
	bcombat_fnc_task_clear = {
		_this call _clearPending;
		_wp setWaypointType "SAD";
	};
	[[_next,"ordinary","replacement",{},true] call BCT_submitCoverLaunch, "preempt pending request"] call BCT_assertTrue;
	bcombat_fnc_task_clear = _clearPending;
	[waypointType _wp,"SAD","mission edit during cleanup"] call BCT_assertEqual;
	_wp setWaypointType "MOVE";
	[count ((group _next) getVariable ["bcombat_cover_blacklist", []]),1,"only new reservation pending"] call BCT_assertEqual;
};
[[{ !([_next] call bcombat_fnc_has_task) },5] call BCT_waitUntil,"replacement ended"] call BCT_assertTrue;
[([_next,"abandoned"] call BCT_ownerLastEntry) param [5,""],"waypoint alignment changed","captured unmatched plan after cleanup"] call BCT_assertEqual;
[[_next,"moving"] call BCT_ownerEntries,[],"neither pending script moved"] call BCT_assertEqual;
[(group _next) getVariable ["bcombat_cover_blacklist", []],[],"both pending reservations released"] call BCT_assertEqual;
[isNil { _next getVariable "bcombat_move_to_cover_checktime" }, "same-frame preemption and veto leave no commitment"] call BCT_assertTrue;
[[_next]] call BCT_cleanup;

// Check the other native first command under a real engine ATTACK. Observe
// progress separately. The travel and arrival rules belong to test_attack_cover.
private _saved = [bcombat_allow_halt_cover,bcombat_allow_initiative,bcombat_allow_driven_movement,bcombat_danger_max_distance,bcombat_degradation_distance];
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_driven_movement = false;
bcombat_danger_max_distance = -1;
bcombat_degradation_distance = -1;
private _base = [3750,1830,0];
private _g = createGroup [west,true];
private _team = [];
for "_i" from 0 to 3 do {
	private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [4*_i,0,0], [], 0, "NONE"];
	_u allowDamage false;
	_u allowFleeing 0;
	_u disableAI "FIREWEAPON";
	_team pushBack _u;
};
leader _g disableAI "PATH";
_g setBehaviour "COMBAT";
_g setCombatMode "RED";
private _v = [east,_base vectorAdd [4,90,0]] call BCT_spawnUnit;
_v allowDamage false;
_v disableAI "MOVE";
_v disableAI "FIREWEAPON";
_v setUnitPos "UP";
{ [[_x] call BCT_waitUnitInit,"moveTo subject initialized"] call BCT_assertTrue; _x reveal [_v,4]; } forEach _team;
private _actor = objNull;
[{
	private _i = _team findIf { _x != leader _g && { [_x] call bcombat_fnc_in_engine_attack }
		&& { [_x,bcombat_task_prio_cover] call bcombat_fnc_owner_may_act } };
	if (_i >= 0) then { _actor = _team select _i; };
	!isNull _actor
}, 20, 0.05] call BCT_waitUntil;
if (isNull _actor) then {
	[format ["no eligible engine ATTACK for moveTo, observed %1", _team apply {
		[currentCommand _x,assignedTarget _x,[_x] call bcombat_fnc_task_get_name]
	}]] call BCT_fail;
} else {
	call BCT_beginCoverLaunch;
	BCT_beforeTravel = bcombat_fnc_cover_travel;
	bcombat_fnc_cover_travel = {
		private _man = _this select 0;
		private _via = _this call BCT_beforeTravel;
		if (isNil { _man getVariable "BCT_firstNative" }) then {
			_man setVariable ["BCT_firstNative",[_via,canSuspend]];
			[_man getVariable ["bcombat_move_to_cover_checktime",-1],(_man getVariable "BCT_admittedAt") + 10,"moveTo commitment at issue"] call BCT_assertEqual;
		};
		_via
	};
	// Use the same active command on both attempts. The first loses COVER
	// after validation and must leave the next, unlocked request free.
	private _boundary = {
		params ["_u","_case"];
		[[_u] call bcombat_fnc_in_engine_attack, "ATTACK visible at probe return"] call BCT_assertTrue;
		[[_u,"move"] call bcombat_fnc_owner_holds, "no early moveTo claim"] call BCT_assertFalse;
		if (_case == "lock") then { _u disableAI "COVER"; };
	};
	[[_actor,"ordinary","lock",_boundary,true] call BCT_submitCoverLaunch,"admitted pending moveTo"] call BCT_assertTrue;
	[[{ !([_actor] call bcombat_fnc_has_task) },4] call BCT_waitUntil, "late lock ended launch"] call BCT_assertTrue;
	[isNil { _actor getVariable "BCT_firstNative" } && { !(_actor checkAIFeature "COVER") }
		&& { !([_actor,"move"] call bcombat_fnc_owner_holds) } && { (_g getVariable ["bcombat_cover_blacklist",[]]) isEqualTo [] },
		"late lock blocks moveTo and frees its reservation"] call BCT_assertTrue;
	[isNil { _actor getVariable "bcombat_move_to_cover_checktime" }, "locked moveTo consumes no deadline"] call BCT_assertTrue;
	_actor enableAI "COVER";
	private _x0 = getPosATL _actor select 0;
	[[_actor,"ordinary","clear",_boundary,true] call BCT_submitCoverLaunch,"fresh unlocked moveTo"] call BCT_assertTrue;
	[{ (getPosATL _actor select 0) > _x0 + 3 },8] call BCT_waitUntil;
	bcombat_fnc_cover_travel = BCT_beforeTravel;
	BCT_beforeTravel = nil;
	call BCT_endCoverLaunch;
	diag_log format ["[BCOMBAT_TEST] INFO first moveTo east %1 m, log %2", (getPosATL _actor select 0) - _x0, [_actor] call BCT_ownerEntries];
	[_actor getVariable ["BCT_firstNative",[]],["moveTo",false],"uninterrupted unscheduled moveTo"] call BCT_assertEqual;
	[_actor] call bcombat_fnc_task_clear;
};
[_team + [_v]] call BCT_cleanup;
bcombat_allow_halt_cover = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_driven_movement = _saved select 2;
bcombat_danger_max_distance = _saved select 3;
bcombat_degradation_distance = _saved select 4;
