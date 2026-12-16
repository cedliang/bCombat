// Isolate the lifetime of the previous cover claim. As in test_cover_hold,
// prepare that one hold through the owner. Only the next movement is a real request.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _scenarios = [
	["earlyLull", 61, 9, 0.65],
	["laterLull", 66, 9, 4]
];
private _saved = [bcombat_degradation_distance,bcombat_allow_halt_cover,bcombat_allow_initiative,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_debug_enable = true;
{
	_x params ["_name","","","_lull"];
	if !([_name] call BCB_runScenario) then { continue };
	private _people = [];
	private _lanes = [];
	call BCB_beginIsolationCheck;
	{
		private _id = _forEachIndex;
		private _base = [920 + 3100 * (_id mod 3),850 + 3100 * floor (_id/3),0];
		private _lead = [west,_base] call BCT_spawnUnit;
		private _unit = (group _lead) createUnit ["B_Soldier_F",_base vectorAdd [4,0,0],[],0,"NONE"];
		private _enemy = [east,_base vectorAdd [4,80,0]] call BCT_spawnUnit;
		[_enemy] call BCB_prepUnarmed;
		_enemy disableAI "ALL";
		if (_x=="quiet") then { _enemy setCaptive true; };
		private _all = [_lead,_unit,_enemy];
		{ _x allowDamage false; _x allowFleeing 0; [_x,_id] call BCB_watchTrialUnit; } forEach _all;
		_people append _all;
		group _lead setBehaviour "COMBAT";
		group _lead setCombatMode "RED";
		_lead disableAI "PATH";
		_lanes pushBack [_lead,_unit,_enemy,_x,_base vectorAdd [0,480,0],_base vectorAdd [-380,65,0],
			_base vectorAdd [430,90,0],createHashMap];
	} forEach ["repeat","repeat","repeat","original","fresh","quiet","stop","point","lock"];
	{ [[_x] call BCT_waitUnitInit,"prior hold initialized"] call BCT_assertTrue; } forEach _people;
	isNil {
		{
			_x params ["_lead","_u","_v","_role"];
			if (_role=="fresh") then { continue };
			[_u,_lead,getPosATL _u,[]] call bcombat_fnc_cover_claim_move;
			doStop _u;
			[_u,"move",["STOP",getPosATL _u]] call bcombat_fnc_owner_note_issued;
			[_u,time+25,time+25,1,_v] call bcombat_fnc_cover_hold_begin;
		} forEach _lanes;
	};
	sleep 0.3;
	{
		_x params ["_lead","_u","_v","_role"];
		if (_role!="quiet") then { group _u reveal [_v,4]; };
	} forEach _lanes;
	private _since = time;
	[{
		time - _since > 1 && { _lanes findIf { (_x select 3)!="quiet"
			&& { !([_x select 1] call bcombat_fnc_in_engine_attack) } } < 0 }
	},8,0.05] call BCT_waitUntil;
	private _state = {
		params ["_u","_tag"];
		[currentCommand _u,[_u] call bcombat_fnc_cover_owns_stop,count ([_u] call bcombat_fnc_cover_hold),
			[_u] call bcombat_fnc_cover_moving,[_u,"move"] call bcombat_fnc_owner_holds,
			_tag,getPosATL _u,expectedDestination _u]
	};
	call BCB_launchObserve;
	private _at = time;
	isNil {
		_at = time;
		{
			_x params ["","_u","","_role","","","","_r"];
			if (_role=="lock") then { _u disableAI "PATH"; };
			_r set ["before",[_u,"before"] call _state];
			_r set ["busy",[_u] call bcombat_fnc_in_engine_attack];
			_r set ["permission",[_u] call bcombat_fnc_can_move_to_cover];
			_r set ["admitted",_role!="original" && { [_u,"ordinary","control",{},true] call BCT_submitCoverLaunch }];
			_r set ["change",false];
		} forEach _lanes;
	};
	waitUntil {
		sleep 0.1;
		private _elapsed = time - _at;
		_people call BCB_sampleTrialTargets;
		{
			_x params ["_lead","_u","_v","_role","_north","_turn","_point","_r"];
			if (_elapsed>=_lull && { !("end" in _r) }) then {
				_r set ["end",[_u,"withdraw"] call _state];
				if (!isNull _v) then { deleteVehicle _v; };
				_lead enableAI "PATH";
				group _lead addWaypoint [_north,0];
				if (_role=="lock") then { _u enableAI "PATH"; };
			};
			if (_elapsed>=_lull+4 && { !("after" in _r) }) then {
				_r set ["after",[_u,"later"] call _state];
				if (_role=="stop") then { doStop _u; };
				if (_role=="point") then { _u doMove _point; };
			};
			if (_elapsed>=_lull+5 && { !("given" in _r) }) then {
				_r set ["given",[_u,"given"] call _state];
				private _seen = switch (_role) do {
					case "stop": { currentCommand _u=="STOP" && { !([_u] call bcombat_fnc_cover_owns_stop) } };
					case "point": { [_u,_point] call BCT_routePlan };
					default { false };
				};
				_r set ["change",_seen];
			};
			if (_elapsed>=_lull+8 && { !("due" in _r) }) then {
				// Advance the original scripted expiry only. A new cover
				// claim or an observed mission command keeps its own policy.
				if ([_u,"move"] call bcombat_fnc_owner_holds && { !(_r get "admitted") }) then {
					[_u,time,time,1,objNull] call bcombat_fnc_cover_hold_begin;
					[_u] call bcombat_fnc_task_rejoin;
				};
				_r set ["due",true];
			};
			if (_elapsed>=_lull+21 && { !("turn" in _r) }) then {
				_r set ["turn",[_u,"turn"] call _state];
				_r set ["origin",[getPosATL _lead,getPosATL _u]];
				[group _lead,currentWaypoint group _lead] setWaypointPosition [_turn,0];
			};
		} forEach _lanes;
		_elapsed >= _lull+41
	};
	call BCB_launchRestore;
	{
		_x params ["_lead","_u","","_role","","_turn","_point","_r"];
		private _old = _r get "before";
		private _origin = _r get "origin";
		private _from = _origin select 1;
		private _spot = [_turn,_point] select (_role=="point");
		private _parent = [_lead,_u] select (_role=="point");
		private _gain = (_from distance2D _spot) - (_u distance2D _spot);
		private _advance = ((_origin select 0) distance2D _turn) - (_lead distance2D _turn);
		private _away = _u distance2D _from;
		private _arrived = (_gain>10 && { [_parent,_spot] call BCT_routePlan }
			&& { formLeader _u==_parent && { formationLeader _u==_parent } });
		if (_role=="stop") then { _arrived = currentCommand _u=="STOP" && { _away<1.5 }; };
		private _active = (_old select 1) && { (_old select 2)>3 };
		private _matched = (_r get "busy") && _active;
		private _leaderOK = _advance>10 && { [_lead,_turn] call BCT_routePlan };
		private _ok = _arrived && _leaderOK;
		private _free = !([_u,"move"] call bcombat_fnc_owner_holds) && { !([_u] call bcombat_fnc_cover_moving) }
			&& { ([_u] call bcombat_fnc_cover_hold) isEqualTo [] } && { isNil { _u getVariable "bcombat_hop" } };
		private _issue = (_u getVariable ["BCB_issues",[]]) param [0,[]];
		diag_log format ["[HANDOVER] %1",[_forEachIndex,_role,_old,_r get "end",_r get "after",_r get "given"]];
		diag_log format ["[HANDOVER_END] %1",[_forEachIndex,_role,_r get "turn",[_u,"end"] call _state,
			[_lead,"leader"] call _state,[_lead,_u] apply { [_x] call BCT_routeClean },_origin,_turn,_point,_issue]];
		diag_log format ["[HANDOVER_PARENTS] %1",[_forEachIndex,[[_lead,_u]] call BCT_routeRoster]];
		private _lane = _forEachIndex;
		{ diag_log format ["[HANDOVER_LOG] %1",[_lane,_forEachIndex,_x]]; } forEach ([_u] call BCT_ownerEntries);
		[_name,_forEachIndex,[["role",_role],["busy",parseNumber (_r get "busy")],["owned",parseNumber _active],
			["former",parseNumber _matched],["mayMove",parseNumber (_r get "permission")],
			["admitted",parseNumber (_r get "admitted")],["issue",parseNumber (_issue isNotEqualTo [])],
			["visible",parseNumber (_r get "change")],["stopped",parseNumber (currentCommand _u=="STOP")],
			["leader",parseNumber _leaderOK],["follower",parseNumber _arrived],["both",parseNumber _ok],
			["free",parseNumber _free],["gain",_gain],["leaderGain",_advance],["drift",_away],
			["turnDistance",_u distance2D _turn]]] call BCB_emit;
	} forEach _lanes;
	[_name] call BCB_endIsolationCheck;
	[_people] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_debug_enable = _saved select 3;
