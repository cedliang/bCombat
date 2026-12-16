// One scenario per worker. End all timings before printing the samples.
// Intrusive membership and repeated read probes run after the travel checks
// or on dedicated, inactive groups. They never feed a cover decision.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _scenarios = [
	["light",56,9,false],
	["timed",56,9,true],
	["changed",56,9,true],
	["dispatch",19,9,false]
];
private _saved = [bcombat_degradation_distance,bcombat_allow_initiative,bcombat_allow_halt_cover,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_debug_enable = false;

{
	_x params ["_name","","","_timed"];
	if !([_name] call BCB_runScenario) then { continue };
	private _bench = _name == "dispatch";
	private _changed = _name == "changed";
	private _actors = [];
	private _trash = [];
	private _lanes = [];
	call BCB_beginIsolationCheck;
	for "_i" from 0 to 8 do {
		private _n = [2,6,12] select (_i mod 3);
		private _base = [910+3100*(_i mod 3),880+3060*floor (_i/3),0];
		private _u = [west,_base] call BCT_spawnUnit;
		private _g = group _u;
		private _team = [_u];
		_g setVariable ["CPR_id",[_i,-1]];
		for "_k" from 1 to (_n-1) do {
			private _d = 5 * ceil (_k/2);
			_team pushBack (_g createUnit ["B_Soldier_F",_base vectorAdd [[-_d,_d] select (_k mod 2),-_d,0],[],0,"NONE"]);
		};
		{
			[_x] call BCB_prepPassive;
			_x setDir 0;
			_x setVariable ["CPR_id",[_i,_forEachIndex]];
			[_x,_i] call BCB_watchTrialUnit;
		} forEach _team;
		_g setBehaviour "AWARE";
		_actors append _team;
		private _v = objNull;
		if (!_bench) then {
			_v = [east,_base vectorAdd [0,165,0]] call BCT_spawnUnit;
			[_v] call BCB_prepUnarmed;
			_v disableAI "ALL";
			[_v,_i] call BCB_watchTrialUnit;
			_trash pushBack _v;
		};
		_lanes pushBack [_team,_v,_base vectorAdd [0,460,0],_base vectorAdd [-430,120,0],floor (_i/3)];
	};
	{ [[_x] call BCT_waitUnitInit,"runtime member initialized"] call BCT_assertTrue; } forEach _actors;
	{
		_x params ["_team","_v","_goal"];
		private _u = _team select 0;
		if (!_bench) then { _u reveal [_v,4]; };
		group _u addWaypoint [_goal,0];
	} forEach _lanes;
	[[{ _lanes findIf { !([(_x select 0) select 0,_x select 2] call BCT_routePlan) } < 0 },
		7,0.1] call BCT_waitUntil,"all initial plans visible"] call BCT_assertTrue;
	sleep 3;
	if (_bench) then {
		{
			_x params ["_team","","_north","","_mode"];
			private _u = _team select 0;
			if (_mode >= 1) then { _u doMove _north; };
			if (_mode == 2) then { { doStop _x; } forEach (_team - [_u]); };
		} forEach _lanes;
		sleep 1;
		{
			_x params ["_team","","_north","","_mode"];
			private _i = _forEachIndex;
			private _u = _team select 0;
			private _g = group _u;
			{ [_x] call bcombat_fnc_owner_record; } forEach _team;
			[[_u,_north] call BCT_routePlan,"leader kept the nominal destination"] call BCT_assertTrue;
			[_team findIf { [_x] call bcombat_fnc_has_task || { [_x,"move"] call bcombat_fnc_owner_holds } },-1,
				"no tasks or movement claims in dispatch calibration"] call BCT_assertEqual;
			private _assign = [_g,true];
			_assign call bcombat_fnc_owner_watch_group;
			private _ids = [_g getVariable ["bcombat_owner_watch",-1],_g getVariable ["bcombat_owner_leave",-1]];
			private _batch = {
				params ["_fn","_args"];
				private _total = 0;
				isNil {
					private _at = diag_tickTime;
					for "_j" from 1 to 256 do { _args call _fn; };
					_total = (diag_tickTime - _at) * 1000000 / 256;
				};
				_total
			};
			private _alignment = [_u,expectedDestination _u,_g call bcombat_fnc_group_get_waypoint];
			private _value = _alignment call bcombat_fnc_cover_waypoint_alignment;
			private _count = count formationMembers _u;
			private _cost = [0,0,0,0];
			private _cases = [[{},_alignment],[bcombat_fnc_cover_waypoint_alignment,_alignment],
				[bcombat_fnc_owner_on_command_changed,[_g,"MOVE"]],[bcombat_fnc_owner_watch_group,_assign]];
			for "_round" from 0 to 3 do {
				for "_slot" from 0 to 3 do {
					private _k = (_round + _slot) mod 4;
					private _us = (_cases select _k) call _batch;
					_cost set [_k,(_cost select _k) + _us/4];
					diag_log format ["[COST_BATCH] %1",[_i,_round,_k,_us,_count,count formationMembers _u]];
				};
				sleep 0.02;
			};
			[[_g getVariable ["bcombat_owner_watch",-1],_g getVariable ["bcombat_owner_leave",-1]],_ids,
				"one registration per group"] call BCT_assertEqual;
			[(count formationMembers _u),_count,"unchanged formation during batches"] call BCT_assertEqual;
			[_team findIf { [_x] call bcombat_fnc_has_task || { [_x,"move"] call bcombat_fnc_owner_holds } },-1,
				"dispatch did not start an action"] call BCT_assertEqual;
			[_name,_i,[["size",count _team],["kind",_mode],["attached",_count],["aligned",parseNumber (_value param [1,false])],
				["shared",parseNumber (_value param [2,false])],["emptyUS",_cost select 0],["matchUS",_cost select 1],
				["commandUS",_cost select 2],["installUS",_cost select 3],["watch",_ids select 0],["leave",_ids select 1]]] call BCB_emit;
		} forEach _lanes;
	} else {
		CPR_calls = [];
		CPR_zero = time;
		private _original = [];
		if (_timed) then {
			// A nested timer includes the time of the child. Only the
			// outer measurement is used for total reaction work.
			{
				_x params ["_fn","_key"];
				private _symbol = "bcombat_fnc_" + _fn;
				if (isNil _symbol) then { continue };
				private _savedFn = "CPR_original_" + _fn;
				missionNamespace setVariable [_savedFn,missionNamespace getVariable _symbol];
				_original pushBack [_symbol,_savedFn];
				missionNamespace setVariable [_symbol,compile format ['
					private _cpSubject = _this select 0;
					private _cpTag = _cpSubject getVariable ["CPR_id",[]];
					if (_cpTag isEqualTo []) exitWith { _this call %1 };
					if ("%2" == "gate" && { count _this >= 4 } && { _cpSubject getVariable ["CPR_edit",false] }) then {
						_cpSubject setVariable ["CPR_edit",false];
						private _cpGroup = group _cpSubject;
						[_cpGroup,currentWaypoint _cpGroup] setWaypointPosition [_cpSubject getVariable "CPR_next",0];
					};
					private _cpFrame = diag_frameNo;
					private _cpClock = time;
					private _cpBegin = diag_tickTime;
					private "_cpReturn";
					if ("%2" == "replan") then {
						_this call %1;
					} else {
						_cpReturn = _this call %1;
					};
					private _cpEnd = diag_tickTime;
					private _cpMark = if ("%2" == "gate" && { count _this >= 4 } && { !isNil "_cpReturn" } && { _cpReturn }) then { count _this } else { 0 };
					CPR_calls pushBack [_cpTag select 0,_cpTag select 1,"%2",(_cpEnd-_cpBegin)*1000000,
						diag_frameNo - _cpFrame,_cpFrame,_cpClock - CPR_zero,time - _cpClock,canSuspend,_cpMark];
					if (isNil "_cpReturn") exitWith {};
					_cpReturn
				',_savedFn,_key]];
			} forEach [
				["owner_on_command_changed","command"],["owner_watch_group","watch"],["cover_peer_left","left"],
				["cover_waypoint_alignment","match"],["cover_route_peer","peer"],["cover_confirm_peer","confirm"],
				["cover_wait_followers","yield"],["cover_launch","gate"],["cover_collect","search"],
				["evasive_cover","choice"],["cover_replan","replan"]
			];
		};
		{
			_x params ["_team","_v","_north"];
			private _u = _team select 0;
			_u reveal [_v,4];
			if (_changed) then {
				_u setVariable ["CPR_edit",true];
				_u setVariable ["CPR_next",_north vectorAdd [-190,-225,0]];
			};
			{
				_x params ["_member","_dx","_dy"];
				if (_member >= count _team) then { continue };
				private _p = (getPosATL (_team select _member)) vectorAdd [_dx,_dy,0];
				private _wall = createVehicle ["Land_Stone_8m_F",_p,[],0,"CAN_COLLIDE"];
				_wall setDir 0;
				_wall setPosATL _p;
				_trash pushBack _wall;
			} forEach [[0,8,9],[1,12,0],[2,-12,0],[3,12,-3],[4,-12,-3]];
		} forEach _lanes;
		private _burst = 0;
		private _clock = [];
		isNil {
			CPR_zero = time;
			private _start = diag_tickTime;
			{
				_x params ["_team","_v","","","_mode"];
				private _order = if (_changed) then { [_team select 0] } else {
					if (_mode == 2) then { +_team } else { _team select [0,3 min (count _team)] }
				};
				if (_mode == 1) then { reverse _order; };
				private _accepted = 0;
				private _before = diag_tickTime;
				{
					_x setVariable ["bcombat_suppression_level",100];
					private _at = diag_tickTime;
					[_x,_v,getPosATL _v,1] call bcombat_fnc_bullet_incoming;
					private _end = diag_tickTime;
					_clock pushBack [(_x getVariable "CPR_id"),(_end-_at)*1000000];
					if (([_x] call bcombat_fnc_cover_target) isNotEqualTo []) then { _accepted = _accepted + 1; };
				} forEach _order;
				_x append [count _order,_accepted,(diag_tickTime - _before)*1000];
			} forEach _lanes;
			_burst = (diag_tickTime - _start)*1000;
		};
		private _dt = [];
		private _last = time;
		private _withdraw = false;
		private _turned = false;
		waitUntil {
			sleep 0.1;
			private _t = time - CPR_zero;
			_dt pushBack (time - _last);
			_last = time;
			_actors call BCB_sampleTrialTargets;
			if (_t <= 16) then {
				{
					if (isNil { _x getVariable "CPR_first" } && { [_x,"move"] call bcombat_fnc_owner_holds }) then {
						_x setVariable ["CPR_first",_t];
					};
				} forEach _actors;
			};
			if (!_withdraw && { _t >= 12 }) then {
				_withdraw = true;
				{ deleteVehicle (_x select 1); } forEach _lanes;
			};
			if (!_turned && { _t >= 26 }) then {
				_turned = true;
				{
					_x params ["_team","","","_turn"];
					private _g = group (_team select 0);
					_x pushBack (_team apply { getPosATL _x });
					[_g,currentWaypoint _g] setWaypointPosition [_turn,0];
				} forEach _lanes;
			};
			_t >= 46
		};
		private _snap = [];
		{
			_x params ["_team","","","_turn","_mode","_cues","_admitted","_ms","_before"];
			private _idx = _forEachIndex;
			private _leader = _team select 0;
			private _g = group _leader;
			private _watch = _g getVariable ["bcombat_owner_watch",-1];
			private _leave = _g getVariable ["bcombat_owner_leave",-1];
			private _members = [];
			private _progress = 0;
			private _started = 0;
			private _residual = 0;
			{
				private _gain = ((_before select _forEachIndex) distance2D _turn) - (_x distance2D _turn);
				private _clean = !([_x] call bcombat_fnc_has_task) && { !([_x,"move"] call bcombat_fnc_owner_holds) }
					&& { ([_x,"routePeer",[]] call bcombat_fnc_cover_field) isEqualTo [] }
					&& { ([_x,"anchorMove",[]] call bcombat_fnc_cover_field) isEqualTo [] }
					&& { isNil { _x getVariable "bcombat_cover_replan" } };
				private _kept = _gain > 10 && { formationLeader _x == _leader } && { formLeader _x == _leader }
					&& { [_leader,_turn] call BCT_routePlan };
				private _first = _x getVariable ["CPR_first",-1];
				_started = _started + parseNumber (_first >= 0);
				_progress = _progress + parseNumber _kept;
				_residual = _residual + parseNumber (!_clean);
				_members pushBack [_idx,_forEachIndex,_gain,_kept,_clean,_first,currentCommand _x,expectedDestination _x];
			} forEach _team;
			_snap pushBack [_members,[["size",count _team],["kind",_mode],["cues",_cues],["admitted",_admitted],["seen",_started],
				["turn",_progress],["groupOK",parseNumber (_progress == count _team)],["residual",_residual],
				["watch",_watch],["leave",_leave],["laneMS",_ms],["burstMS",_burst],["tickMax",selectMax _dt]]];
		} forEach _lanes;
		// One real departure after all outcomes, to count registrations.
		isNil {
			{ [(_x select 0) select 1] joinSilent grpNull; } forEach _lanes;
		};
		{
			_x params ["_symbol","_savedFn"];
			missionNamespace setVariable [_symbol,missionNamespace getVariable _savedFn];
			missionNamespace setVariable [_savedFn,nil];
		} forEach _original;
		{
			_x params ["_members","_metrics"];
			private _i = _forEachIndex;
			private _rows = CPR_calls select { (_x select 0) == _i };
			_metrics pushBack ["samples",count _rows];
			{ diag_log format ["[COST_MEMBER] %1",_x]; } forEach _members;
			[_name,_i,_metrics] call BCB_emit;
		} forEach _snap;
		{ diag_log format ["[COST_CLOCK] %1",_x]; } forEach _clock;
		{ diag_log format ["[COST_CALL] %1",_x]; } forEach CPR_calls;
		CPR_zero = nil;
		CPR_calls = nil;
	};
	[_name] call BCB_endIsolationCheck;
	[_actors + (_trash select { !isNull _x })] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_debug_enable = _saved select 3;
