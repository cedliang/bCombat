// Induced collision between return fire at a wall and a later personal Move.
// The fixture supplies a settled STOP and requests the task. No production code is replaced.
// Each scenario uses a fresh site. Keep every assignment even if acquisition or the task fails.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["withdraw", 16, 3, [0,-20,0]],
	["forward", 16, 3, [6,16,0]],
	["retarget", 16, 3, [0,-20,0]],
	["mission_zero", 16, 3, [0,-20,0]],
	["steady", 16, 3, []],
	["support_withdraw", 16, 3, [0,-20,0]],
	["attack_before", 16, 3, []],
	["attack_after", 16, 3, []]
];
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
private _fire = "bcombat_fnc_task_fire";
private _orderAt = 3;
{
	_x params ["_name", "_window", "_n", "_offset"];
	if !([_name] call BCB_runScenario) then { continue };
	private _order = _offset isNotEqualTo [];
	private _attack = _name in ["attack_before", "attack_after"];
	private _men = [];
	private _walls = [];
	private _lanes = [];
	call BCB_beginIsolationCheck;
	for "_id" from 0 to (_n - 1) do {
		private _base = [800 + 3100 * _id, 720 + 850 * _forEachIndex, 0];
		private _start = _base vectorAdd [2.72,-1.9,0];
		private _g = createGroup [west,true];
		if (_attack) then {
			private _leader = _g createUnit ["B_Soldier_F",_base vectorAdd [-7,2,0],[],0,"CAN_COLLIDE"];
			[_leader] call BCB_prepPassive;
			_leader disableAI "PATH";
			_leader disableAI "FIREWEAPON";
			[_leader,_id] call BCB_watchTrialUnit;
			_men pushBack _leader;
		};
		private _u = _g createUnit [["B_Soldier_F","B_Soldier_AR_F"] select (_name == "support_withdraw"),_start,[],0,"CAN_COLLIDE"];
		[_u] call BCB_prepPassive;
		[_u,_id] call BCB_watchTrialUnit;
		_men pushBack _u;
		_u setPosATL _start;
		_u setDir 0;
		_u setUnitPosWeak "Middle";
		_u setVariable ["bcombat_stance","Middle"];
		doStop _u;
		private _s = createHashMap;
		_u setVariable ["BCB_pause",_s];
		_u addEventHandler ["FiredMan",{
			params ["_u","_weapon","","","","","_bullet"];
			private _s = _u getVariable "BCB_pause";
			if (_weapon != primaryWeapon _u || { time <= (_s getOrDefault ["issue",1e9]) }) exitWith {};
			_s set ["shots",1 + (_s getOrDefault ["shots",0])];
			private _moving = vectorMagnitude velocity _u >= 1;
			_bullet setVariable ["BCB_round",[_u,_moving]];
		}];
		private _enemies = [];
		{
			private _e = [east,_base vectorAdd _x] call BCT_spawnUnit;
			[_e] call BCB_prepPassive;
			[_e,_id] call BCB_watchTrialUnit;
			_e setPosATL (_base vectorAdd _x);
			_e disableAI "PATH";
			_e setUnitPos "UP";
			_e setDir 180;
			_e addEventHandler ["HitPart",{
				(_this select 0) params ["","_from","_bullet"];
				(_bullet getVariable ["BCB_round",[objNull,false]]) params ["_u","_moving"];
				if (isNull _u || { _from != _u }) exitWith {};
				_bullet setVariable ["BCB_round",nil];
				private _s = _u getVariable "BCB_pause";
				_s set ["links",1 + (_s getOrDefault ["links",0])];
				if (_moving) then { _s set ["walkingLinks",1 + (_s getOrDefault ["walkingLinks",0])]; };
			}];
			_enemies pushBack _e;
			_men pushBack _e;
		} forEach ([[[0,75,0]],[[0,75,0],[9,80,0]]] select (_name == "retarget"));
		_lanes pushBack [_u,_enemies select 0,_base,_s,_enemies param [1,objNull]];
	};
	{ [[_x,8] call BCT_waitUnitInit,"fire pause actor initialized"] call BCT_assertTrue; } forEach _men;
	[{
		_lanes findIf {
			_x params ["_u","_e"];
			currentCommand _u != "STOP" || { animationState _u != "amovpknlmstpsraswrfldnon" } || { !((_u targetKnowledge _e) select 1) }
		} < 0
	}, 10] call BCT_waitUntil;
	{
		_x params ["_u","_e","_base","_s"];
		_s set ["acquired",parseNumber ((_u targetKnowledge _e) select 1)];
		private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_walls pushBack _wall;
		private _at = getPosATL _u;
		[_u,leader _u,_at,[],time + 40,time + 60] call BCT_fakeCoverHold;
		[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
		if (_name == "attack_before") then {
			(group _u) setCombatMode "RED";
			(group _u) reveal [_e,4];
		};
	} forEach _lanes;
	sleep 3;
	if (_name == "attack_before") then {
		[{ _lanes findIf { !([_x select 0] call bcombat_fnc_in_engine_attack) } < 0 }, 5] call BCT_waitUntil;
	};
	private _startTime = time;
	isNil {
		{
			_x params ["_u","_e","","_s"];
			if (_name != "attack_before") then { (group _u) setCombatMode "YELLOW"; _u setUnitCombatMode "YELLOW"; };
			_s set ["attackStart",parseNumber ([_u] call bcombat_fnc_in_engine_attack)];
			_s set ["settled",parseNumber (currentCommand _u == "STOP" && { [_u] call bcombat_fnc_cover_owns_stop } && { vectorMagnitude velocity _u < 0.5 })];
			_s set ["mg",parseNumber ([currentWeapon _u] call bcombat_fnc_is_mgun)];
			_s set ["sight",parseNumber ([_u,_e] call bcombat_fnc_is_visible)];
			_s set ["admitted",parseNumber ([_u,_fire,bcombat_task_prio_return_fire,[_e,1]] call bcombat_fnc_task_set)];
			_x pushBack (_u getVariable ["bcombat_fire_state",createHashMap]);
		} forEach _lanes;
	};
	private _refreshed = false;
	private _changed = false;
	private _issued = -1;
	while { _issued < 0 || { time - _issued < _window - _orderAt } } do {
		_men call BCB_sampleTrialTargets;
		if (_issued < 0 && { time >= _startTime + _orderAt }) then {
			_issued = time;
			isNil {
				{
					_x params ["_u","_e","_base","_s","","_first"];
					_s set ["issue",_issued];
					_s set ["from",getPosATL _u];
					_s set ["active",parseNumber ((_u getVariable ["bcombat_fire_state",createHashMap]) isEqualRef _first)];
					_s set ["direct",parseNumber (_first getOrDefault ["directActive",false])];
					_s set ["timed",parseNumber (_first getOrDefault ["coverTiming",false])];
					_s set ["overwatch",parseNumber (_first getOrDefault ["overwatch",false])];
					_s set ["paused",parseNumber ([_u] call bcombat_fnc_is_stopped)];
					_s set ["held",parseNumber ([_u] call bcombat_fnc_cover_owns_stop)];
					if (_name == "mission_zero") then { _u forceSpeed 0; };
					if (_order) then {
						private _goal = _base vectorAdd _offset;
						_s set ["goal",_goal];
						_u doMove _goal;
					};
					if (_name == "attack_after") then {
						(group _u) setCombatMode "RED";
						_u setUnitCombatMode "RED";
						(group _u) reveal [_e,4];
					};
				} forEach _lanes;
			};
		};
		if (_issued >= 0) then {
			private _t = time - _issued;
			if (_name == "retarget" && { _t >= 0.35 && { !_refreshed } }) then {
				_refreshed = true;
				{ [_x select 0,_fire,bcombat_task_prio_return_fire,[_x select 1,1]] call bcombat_fnc_task_set; } forEach _lanes;
			};
			if (_name == "retarget" && { _t >= 0.75 && { !_changed } }) then {
				_changed = true;
				{
					_x params ["_u","","","_s","_other","_first"];
					[_u,_fire,bcombat_task_prio_hit_return_fire,[_other,1]] call bcombat_fnc_task_set;
					_s set ["sameRetarget",parseNumber ((_u getVariable ["bcombat_fire_state",createHashMap]) isEqualRef _first
						&& { (_first getOrDefault ["enemy",objNull]) == _other })];
				} forEach _lanes;
			};
			{
				_x params ["_u","_e","","_s","","_first"];
				private _same = (_u getVariable ["bcombat_fire_state",createHashMap]) isEqualRef _first;
				private _stopped = [_u] call bcombat_fnc_is_stopped;
				private _speed = vectorMagnitude velocity _u;
				private _distance = _u distance2D (_s get "from");
				_s set ["drift",(_s getOrDefault ["drift",0]) max _distance];
				if (_distance >= 3 && { !("displace3" in _s) }) then { _s set ["displace3",_t]; };
				if (_speed >= 1 && { !("moving" in _s) }) then { _s set ["moving",_t]; };
				if ([_u] call bcombat_fnc_in_engine_attack) then { _s set ["attackSeen",1]; };
				if (!_same && { !("firstEnded" in _s) }) then { _s set ["firstEnded",_t]; };
				if (_stopped) then { _s set [["laterPause","originalPause"] select _same,1]; };
				if !(getForcedSpeed _u in [0, 0.01]) then { _s set ["free",1]; };
				if (_speed < 0.5 && { [_u,_e] call BCB_isExposed }) then { _s set ["exposed",1 + (_s getOrDefault ["exposed",0])]; };
				_s set ["samples",1 + (_s getOrDefault ["samples",0])];
				if (_order) then {
					private _goal = _s get "goal";
					private _gain = ((_s get "from") distance2D _goal) - (_u distance2D _goal);
					_s set ["gain",_gain];
					(expectedDestination _u) params ["_plan","_kind"];
					if (!("plan" in _s) && { _kind in ["LEADER PLANNED","LEADER DIRECT"] } && { _plan distance2D _goal < 0.1 }) then { _s set ["plan",_t]; };
					if (_gain >= 3 && { !("gain3" in _s) }) then { _s set ["gain3",_t]; };
					if (_gain >= 10 && { !("gain10" in _s) }) then { _s set ["gain10",_t]; };
				};
			} forEach _lanes;
		};
		sleep 0.1;
	};
	{
		_x params ["_u","","","_s"];
		private _samples = _s getOrDefault ["samples",0];
		[_samples > 0, "fire pause observations after reference"] call BCT_assertTrue;
		private _pairs = [
			["heldEnd",parseNumber ([_u] call bcombat_fnc_cover_owns_stop)],
			["zeroEnd",parseNumber (getForcedSpeed _u == 0)],
			["exposedStill",(_s getOrDefault ["exposed",0]) / (_samples max 1)]
		];
		{ _pairs pushBack [_x,_s getOrDefault [_x,0]]; } forEach [
			"acquired","settled","sight","mg","attackStart","admitted","active","direct","timed","paused","overwatch","held",
			"attackSeen","originalPause","laterPause","free","drift","shots","links","walkingLinks"
		];
		{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]]; } forEach ["displace3","moving","firstEnded"];
		if (_order) then {
			{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]]; } forEach ["plan","gain3","gain10","gain"];
		};
		if (_name == "retarget") then { _pairs pushBack ["sameRetarget",_s get "sameRetarget"]; };
		[_name,_forEachIndex,_pairs] call BCB_emit;
	} forEach _lanes;
	[_name] call BCB_endIsolationCheck;
	[_men + _walls] call BCT_cleanup;
} forEach _scenarios;
_saved params ["_detail","_initiative","_halt"];
bcombat_degradation_distance = _detail;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _halt;
