// Read the hold directly. A soldier who stops where he is has no travel
// action to join to, and a transfer can keep the same halt epoch.
TC_halt = {
	private _h = [_this] call bcombat_fnc_cover_hold;
	if (count _h >= 9 && { (_h select 3) >= 0 } && { ([_this] call bcombat_fnc_cover_halt_epoch) >= 0 }) then { _h } else { [] }
};
TC_combatFlags = {
	["flags", bcombat_dev_body, bcombat_dev_cover, bcombat_halt_combat, bcombat_halt_quiet_seconds,
		bcombat_halt_hold_max, bcombat_halt_radius, bcombat_halt_max_travel] call TC_log;
};

// A break by the same rules as group_halt_state, without advancing its
// epoch from the observer. A personal halt can start during a march.
TC_break = {
	params ["_man","_h"];
	private _g = group _man;
	private _ldr = leader _g;
	(_g getVariable ["bcombat_halt",[-1,-1,[]]]) params ["_since","_epoch","_wp"];
	if (_epoch != ([_man] call bcombat_fnc_cover_halt_epoch)) exitWith { "epoch" };
	private _index = currentWaypoint _g;
	private _count = count waypoints _g;
	if ((_wp select 0) != _index || { (_wp select 1) != _count }
		|| { _index >= 0 && { _index < _count } && { (_wp select 2) isNotEqualTo waypointPosition [_g,_index] } }) exitWith { "waypoint" };
	if (_since >= 0 && { alive _ldr } && { !([_ldr,"move"] call bcombat_fnc_owner_holds) }
		&& { !([_ldr] call bcombat_fnc_cover_moving) }
		&& { vectorMagnitude velocity _ldr >= 0.5 || { !(unitReady _ldr || { currentCommand _ldr in ["STOP","JOIN"] }
			|| { [_ldr] call bcombat_fnc_in_engine_attack }) } }) exitWith { "leader" };
	private _anchor = _h select 0;
	if ((_h select 7) >= 0 && { alive _anchor } && { (_man distance2D _anchor) - (_h select 7) >= 5 }) exitWith { "gap" };
	""
};

TC_combatFrame = {
	if (isNil "BTF_t0" || { time - BTF_t0 >= 150 } || { time < TC_nextRead }) exitWith {};
	TC_nextRead = time + 0.1;
	{
		private _man = _x;
		private _id = _forEachIndex;
		private _old = TC_last select _id;
		private _h = if (alive _man) then { _man call TC_halt } else { [] };
		if (_old isNotEqualTo [] && { !((_old select 0) isEqualRef _h) }) then {
			["endHalt",_id,time,alive _man,[_man,"retained",""] call bcombat_fnc_cover_field] call TC_log;
			_old = [];
			TC_last set [_id,_old];
		};
		if (_h isEqualTo []) then { continue };
		if (_old isEqualTo []) then {
			["startHalt",_id,time,_h select 4] call TC_log;
			_old = [_h,"","","",-1];
			TC_last set [_id,_old];
		};
		private _pose = stance _man;
		if (_pose != (_old select 1)) then {
			["pose",_id,time,_pose] call TC_log;
			_old set [1,_pose];
		};
		private _break = [_man,_h] call TC_break;
		if (_break != (_old select 2)) then {
			["break",_id,time,_break,_man getVariable ["bcombat_suppression_level",0],
				[_man] call bcombat_fnc_task_get_name,[_man,"retained",""] call bcombat_fnc_cover_field] call TC_log;
			_old set [2,_break];
		};
		private _state = [_man] call bcombat_fnc_corner_state;
		if (_state == "look" && { (_old select 3) != "look" }) then { ["laneLook",_id,time] call TC_log; };
		_old set [3,_state];
		private _look = (_man getVariable ["bcombat_look_record",createHashMap]) getOrDefault ["from",-1];
		if (_look >= 0 && { _look != (_old select 4) }) then { ["opening",_id,time] call TC_log; };
		_old set [4,_look];
	} forEach TC_men;
};

TC_combatStart = TC_start;
TC_start = {
	_this call TC_combatStart;
	call TC_combatFlags;
	TC_nextRead = -1;
	TC_last = TC_men apply { [] };
	TC_hits = TC_men apply {
		_x addEventHandler ["Hit", {
			private _man = _this select 0;
			if (!isNil "BTF_t0" && { time - BTF_t0 < 150 } && { (_man call TC_halt) isNotEqualTo [] }) then {
				["hurt",_man getVariable ["BTF_uid",-1],time,stance _man] call TC_log;
			};
		}]
	};
	TC_turns = ["bcombat_actionLine",{
		if (_this select 0 == "OPEN" && { _this select 5 == "corner turn" } && { time - BTF_t0 < 150 }) then {
			private _man = objectFromNetId (_this select 3);
			if ((_man call TC_halt) isNotEqualTo []) then { ["turn",_man getVariable ["BTF_uid",-1],time] call TC_log; };
		};
	}] call CBA_fnc_addEventHandler;
	TC_combatHandler = addMissionEventHandler ["EachFrame", TC_combatFrame];
};
TC_combatStop = TC_stop;
TC_stop = {
	removeMissionEventHandler ["EachFrame",TC_combatHandler];
	["bcombat_actionLine",TC_turns] call CBA_fnc_removeEventHandler;
	{ _x removeEventHandler ["Hit",TC_hits select _forEachIndex]; } forEach TC_men;
	call TC_combatFlags;
	call TC_combatStop;
};
