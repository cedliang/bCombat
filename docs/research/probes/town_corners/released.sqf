// The shadow check samples the actual boxes and velocity at each
// disabled call site. No decision depends on the return value.
SR_judge = {
	params ["_actor","_spot","_cache","_v"];
	private _frame = diag_frameNo;
	private _at = time;
	private _ok = _this call bcombat_fnc_hop_stride_clear;
	private _object = "";
	if (!_ok) then {
		private _index = _cache findIf {
			!([_actor,_spot,[_x],_v] call bcombat_fnc_hop_stride_clear)
		};
		if (_index >= 0) then {
			private _o = _cache select _index select 0;
			_object = (getModelInfo _o) param [0,typeOf _o];
		};
	};
	[_ok,_frame,_at,_object]
};

// Both angles in degrees. The leg is fixed between the original
// vertices. The bearing from his feet to the target can differ on
// a turn and when the stride carries him past the point.
SR_motion = {
	_this params ["","_actor","_move","","","","","","_info"];
	private _leg = _move get "leg";
	private _path = _move get "path";
	private _a = if (_leg == 0) then { _info get "from" } else { _path select (_leg-1) };
	private _b = _path select _leg;
	private _v = velocity _actor;
	_v set [2,0];
	private _speed = vectorMagnitude _v;
	private _dir = [0,0,0] getDir _v;
	private _gap = { if (_speed < 0.01) exitWith { -1 }; abs (((_dir - _this + 540) mod 360)-180) };
	[diag_frameNo,time,_leg,_speed,(_a getDir _b) call _gap,(_actor getDir _b) call _gap,
		getDir _actor,_dir,_move get "braking",_move getOrDefault ["takeover",""]]
};
SR_contact = {
	params ["_record","_step","_object","_layer"];
	private _info = _record select 8;
	["motion",_record select 0,_step,_layer,(getModelInfo _object) param [0,""],
		_record call SR_motion,_info get "prev"] call HE_log;
};
SR_lookup = {
	private _seq = SR_units getOrDefault [hashValue (_this get "unit"),-1];
	private _rec = HE_live getOrDefault [_seq,[]];
	if (_rec isEqualTo [] || { !((_rec select 2) isEqualRef _this) }) exitWith { [] };
	_rec
};
SR_watch = {
	params ["_move","_judge"];
	private _record = _move call SR_lookup;
	if (_record isEqualTo []) exitWith {};
	private _info = _record select 8;
	_info set ["checks",1 + (_info get "checks")];
	if (!(_judge select 0) && { (_info get "first") isEqualTo [] }) then {
		_info set ["first",_judge];
		["veto",_record select 0,_judge,_record call SR_motion] call HE_log;
	};
};
SR_block = {
	params ["_move","_cause",["_ahead",[]]];
	private _record = _move call SR_lookup;
	if (_record isEqualTo []) exitWith {};
	private _actor = _move get "unit";
	private _name = "";
	if (_ahead isNotEqualTo []) then {
		private _boxes = _move get "boxes";
		private _i = _boxes findIf {
			!([_actor,getPosASL _actor,_ahead,0.25,[_x],true,"route" in _move] call bcombat_fnc_hop_boxes_clear)
		};
		if (_i >= 0) then { _name = (getModelInfo (_boxes select _i select 0)) param [0,""]; };
	};
	(_record select 8) set ["cause",[_cause,_name]];
};
SR_begin = {
	params ["_actor","_proposal","_move","_startTest"];
	private _match = SR_probes getOrDefault [hashValue _actor,[]];
	private _dry = if (_match isNotEqualTo [] && { (_match select 0) isEqualRef _proposal }) then {
		_match select 1
	} else { [] };
	private _thin = [];
	{
		private _w = (_x select 2) vectorDiff (_x select 1);
		if (((_w select 0) min (_w select 1)) <= 1.25 && { ((_w select 0) max (_w select 1)) >= 1.5 }) then {
			_thin pushBack (_x + [parseNumber ((_w select 1) < (_w select 0))]);
		};
	} forEach (_move get "boxes");
	HE_seq = HE_seq + 1;
	private _from = getPosASL _actor;
	private _info = createHashMapFromArray [["from",_from],["first",[]],["cause",[]],["checks",0]];
	private _record = [HE_seq,_actor,_move,_from,0,0,[],_thin,_info];
	_info set ["prev",_record call SR_motion];
	HE_live set [HE_seq,_record];
	SR_units set [hashValue _actor,HE_seq];
	private _id = (_actor getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""];
	private _kind = switch (true) do {
		case ("route" in _move): { "route" };
		case (_proposal get "launch"): { "launch" };
		case (count (_move get "path") > 1): { "corner" };
		default { "straight" };
	};
	["start",HE_seq,_id,"","route" in _move] call HE_log;
	["admission",HE_seq,_kind,_dry,_startTest,_info get "prev"] call HE_log;
};
SR_finish = {
	private _info = _this select 8;
	["watch",_this select 0,_info get "checks",_info get "first",_info get "cause"] call HE_log;
	_this call HE_finish;
};
SR_flags = {
	["flags",bcombat_dev_body,bcombat_dev_cover,bcombat_allow_driven_movement,bcombat_allow_steady_travel] call HE_log;
};
TC_start = {
	call SR_flags;
	SR_units = createHashMap;
	SR_probes = createHashMap;
	HE_seq = 0;
	HE_live = createHashMap;
	SR_original = [bcombat_fnc_hop_probe,bcombat_fnc_hop_start,bcombat_fnc_hop_check];
	SR_end = bcombat_fnc_hop_end;
	bcombat_fnc_hop_probe = SR_probe;
	bcombat_fnc_hop_start = SR_start;
	bcombat_fnc_hop_check = SR_check;
	bcombat_fnc_hop_end = {
		private _srMove = _this select 1;
		private _srRecord = _srMove call SR_lookup;
		if (_srRecord isNotEqualTo []) then {
			// Close the last chord while the original brake state is
			// still available, even on a release between frame samples.
			[_srRecord] call HE_step;
			if (_srMove get "braking" == "") then {
				["stop",_srRecord select 0,_this select 2,_srRecord call SR_motion] call HE_log;
			};
		};
		private _srReply = _this call SR_end;
		if (_srRecord isNotEqualTo [] && { _srMove get "result" != "" }) then { _srRecord call SR_finish; };
		if (!isNil "_srReply") then { _srReply }
	};
	HE_frame = addMissionEventHandler ["EachFrame", { { [_y] call HE_step; } forEach HE_live; }];
};
TC_stop = {
	removeMissionEventHandler ["EachFrame",HE_frame];
	{
		private _record = HE_live get _x;
		[_record] call HE_step;
		_record call SR_finish;
	} forEach keys HE_live;
	["end",HE_seq] call HE_log;
	call SR_flags;
	bcombat_fnc_hop_probe = SR_original select 0;
	bcombat_fnc_hop_start = SR_original select 1;
	bcombat_fnc_hop_check = SR_original select 2;
	bcombat_fnc_hop_end = SR_end;
};
