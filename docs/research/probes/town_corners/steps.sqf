// Optional full recording after installing the passage observer. Keep
// each gate and every change of position, including settling. Store
// positions relative to a nearby 100 m grid point so the log does not
// round two successive positions to the same Altis coordinate.
ST_log = { diag_log text ("[STEP] " + str _this); };
ST_point = {
	_this params ["_x0","_y0","_z0"];
	private _i = floor (_x0 / 100);
	private _j = floor (_y0 / 100);
	[_i,_j,_x0 - _i * 100,_y0 - _j * 100,_z0]
};
ST_pose = {
	params ["_actor","_move"];
	private _leg = _move get "leg";
	private _target = (_move get "path") select _leg;
	[diag_frameNo,time,(getPosASL _actor) call ST_point,velocity _actor,getDir _actor,
		_leg,_target call ST_point,(_move getOrDefault ["aim",_target]) call ST_point,
		_move get "stepAt",_move get "stepTime",_move get "moveOff",_move get "slide",
		_move get "braking",_move getOrDefault ["takeover",""],animationState _actor]
};

// Observation only. One step on the facing already requested, then
// the stop after at most one more turn towards the current aim.
ST_clear = {
	params ["_u","_velocity","_heading","_aim","_slide","_boxes"];
	private _speed = vectorMagnitude [_velocity select 0,_velocity select 1,0];
	if (_speed < bcombat_hop_moving_speed) exitWith { true };
	private _carried = [0,0,0] getDir _velocity;
	if (abs (((_heading - _carried + 540) mod 360) - 180) < 1) exitWith { true };
	private _origin = getPosASL _u;
	private _limit = 0.2 * bcombat_hop_turn_rate;
	private _delta = ((_aim - _heading + 540) mod 360) - 180;
	private _next = _heading + ((_delta max -_limit) min _limit);
	private _knee = _origin vectorAdd ([sin _heading,cos _heading,0] vectorMultiply (0.2 * _speed));
	private _end = _knee vectorAdd ([sin _next,cos _next,0] vectorMultiply _slide);
	[_u,_origin,_knee,0.25,_boxes,true] call bcombat_fnc_hop_boxes_clear &&
		{ [_u,_knee,_end,0.25,_boxes,true] call bcombat_fnc_hop_boxes_clear }
};

// The dry plan and start diagnostics already follow the plan by identity.
ST_answer = SR_judge;
SR_judge = {
	_this params ["_actor","_spot","","_v"];
	private _pose = [(getPosASL _actor) call ST_point,_v,getDir _actor,_spot call ST_point];
	private _answer = _this call ST_answer;
	_answer pushBack _pose;
	_answer
};
ST_launch = SR_begin;
SR_begin = {
	_this call ST_launch;
	_this params ["_actor","","_move"];
	private _seq = (_move call SR_lookup) select 0;
	private _boxes = _move get "boxes";
	["path",_seq,count _boxes,[_actor,_move] call ST_pose,count (_move get "path"),
		bcombat_route_bypass,bcombat_hop_house_ends] call ST_log;
	{ ["vertex",_seq,_forEachIndex,_x call ST_point] call ST_log; } forEach (_move get "path");
	// One launch snapshot, including unclassed map objects. Moving
	// objects would have to be reobserved at the time of a new test.
	{
		_x params ["_o","_lo","_hi","_bottom","_top"];
		["box",_seq,_forEachIndex,(getModelInfo _o) param [0,""],(getPosWorld _o) call ST_point,
			vectorDir _o,vectorUp _o,_o vectorModelToWorld [1,0,0],_lo,_hi,_bottom,_top] call ST_log;
	} forEach _boxes;
};
ST_check = SR_watch;
SR_watch = {
	_this params ["_move","_answer"];
	private _record = _move call SR_lookup;
	_this call ST_check;
	if (_record isNotEqualTo []) then {
		private _actor = _record select 1;
		private _target = (_move get "path") select (_move get "leg");
		private _dir = (_actor getDir (_move getOrDefault ["aim",_target])) - (_move get "moveOff");
		private _clear = [_actor,velocity _actor,getDir _actor,_dir,_move get "slide",_move get "boxes"] call ST_clear;
		["watch",_record select 0,(_record select 8) get "checks",_answer,[_actor,_move] call ST_pose,_clear] call ST_log;
	};
};
ST_step = HE_step;
HE_step = {
	private _record = _this select 0;
	private _before = _record select 4;
	_this call ST_step;
	if (_before != (_record select 4)) then {
		["move",_record select 0,_before,[_record select 1,_record select 2] call ST_pose] call ST_log;
	};
};

// Log the proposed bearing before the one existing facing command.
// Compare a stop along that bearing with allowing a further turn
// towards the current aim. Neither answer changes the order.
ST_request = {
	params ["_actor","_move","_heading","_aim"];
	private _record = _move call SR_lookup;
	if (_record isEqualTo []) exitWith {};
	private _offset = _move get "moveOff";
	private _requested = _heading + _offset;
	private _course = _aim + _offset;
	private _slide = _move get "slide";
	private _boxes = _move get "boxes";
	private _v = velocity _actor;
	private _now = [_actor,_move] call ST_pose;
	private _along = [_actor,_v,_requested,_requested,_slide,_boxes] call ST_clear;
	private _bend = [_actor,_v,_requested,_course,_slide,_boxes] call ST_clear;
	["request",_record select 0,_now,_requested,_course,_along,_bend,_move get "animAt",_move get "runAt"] call ST_log;
};
ST_init = TC_start;
ST_stop = TC_stop;
TC_start = {
	_this call ST_init;
	ST_original = bcombat_fnc_hop_steer;
	bcombat_fnc_hop_steer = ST_steer;
};
TC_stop = {
	bcombat_fnc_hop_steer = ST_original;
	call ST_stop;
};
