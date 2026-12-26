
// Follow each actual animation from the first order to the end of its
// brake, including the last sample before hand-back. A passage would
// have to cross an object's surface. Keep even a single centre hit for
// inspection. The other LODs can see glass and foliage as well as walls.
HE_log = { diag_log text ("[ENDS] " + str _this); };
HE_step = {
	params ["_record"];
	_record params ["_seq","_unit","_hop","_last","_count","_distance","_seen","_thin"];
	if (isNull _unit) exitWith {};
	private _now = getPosASL _unit;
	private _travel = _last distance2D _now;
	if (_travel < 0.001) exitWith {};
	_record set [3,_now];
	_record set [4,_count + 1];
	_record set [5,_distance + _travel];
	private _report = {
		params ["_o","_layer","_h"];
		private _key = [hashValue _o,_layer];
		if (_key in _seen) exitWith {};
		_seen pushBack _key;
		private _shape = boundingBoxReal [_o,"Geometry"];
		["hit",_seq,_count,typeOf _o,(getModelInfo _o) param [0,""],_layer,_h,_last,_now,_hop get "braking",
			_o worldToModel (ASLToAGL _last),_o worldToModel (ASLToAGL _now),_shape select 0,_shape select 1] call HE_log;
	};
	{
		private _lod = _x;
		{
			private _z = [0,0,_x];
			private _a = _last vectorAdd _z;
			private _b = _now vectorAdd _z;
			private _height = _x;
			{
				{
					private _o = _x select 2;
					if (isNull _o) then { _o = _x select 3; };
					if (!isNull _o && { !(_o isKindOf "CAManBase") }) then { [_o,_lod,_height] call _report; };
				} forEach (lineIntersectsSurfaces (_x + [_unit,objNull,true,4,_lod,"NONE"]));
			} forEach [[_a,_b],[_b,_a]];
		} forEach [0.30,0.8,1.3,1.7];
	} forEach ["GEOM","FIRE","VIEW"];
	// Independent of rays: crossing the middle plane of a thin
	// footprint within its physical length and at body height.
	{
		_x params ["_o","_lo","_hi","_bottom","_top","_across"];
		if (isNull _o || { _top < (_now select 2)+0.35 } || { _bottom > (_now select 2)+1.8 }) then { continue };
		private _a = _o worldToModel (ASLToAGL _last);
		private _b = _o worldToModel (ASLToAGL _now);
		private _mid = ((_lo select _across) + (_hi select _across))/2;
		private _da = (_a select _across) - _mid;
		private _db = (_b select _across) - _mid;
		if ((_da < 0) != (_db < 0)) then {
			private _along = 1-_across;
			private _p = (_a select _along) + ((_b select _along)-(_a select _along)) * _da/(_da-_db);
			if (_p >= (_lo select _along) && { _p <= (_hi select _along) }) then { [_o,"plane",0] call _report; };
		};
	} forEach _thin;
};
HE_finish = {
	_this params ["_seq","","_hop","","_samples","_length"];
	["finish",_seq,_samples,_length,_hop get "result"] call HE_log;
	HE_live deleteAt _seq;
};
HE_flags = {
	private _flags = ["flags",bcombat_dev_body,bcombat_dev_cover,bcombat_route_bypass,bcombat_hop_house_ends];
	if (!isNil "HE_strides") then { _flags pushBack bcombat_hop_stride_check; };
	_flags call HE_log;
};
// Retain the trip and exposure clock only. The earlier comparison's
// extra box probes would otherwise enter the live cost measurements.
WR_install = { WR_live = createHashMap; };
WR_restore = {};
HE_start = TC_start;
HE_stop = TC_stop;
TC_start = {
	_this call HE_start;
	call HE_flags;
	HE_live = createHashMap;
	HE_answers = createHashMap;
	HE_seq = 0;
	HE_cost = createHashMap;
	HE_check = bcombat_fnc_hop_house_clear;
	HE_stride = bcombat_fnc_hop_stride_clear;
	HE_probe = bcombat_fnc_hop_probe;
	HE_launch = bcombat_fnc_hop_start;
	HE_end = bcombat_fnc_hop_end;
	HE_limit = bcombat_fnc_cover_wounded_until;
	bcombat_fnc_hop_house_clear = {
		// Within the dry replay only, the rectangle always stands.
		if (!isNil "_heReplay") exitWith { false };
		private _heFrame = diag_frameNo;
		private _heAt = diag_tickTime;
		private _heOk = _this call HE_check;
		private _heMs = (diag_tickTime - _heAt)*1000;
		private _heKey = [round (1000 * _heMs),diag_frameNo-_heFrame,_heOk];
		HE_cost set [_heKey,1 + (HE_cost getOrDefault [_heKey,0])];
		_heOk
	};
	bcombat_fnc_hop_stride_clear = {
		if (!isNil "_heReplay") exitWith { true };
		private _heAt = diag_tickTime;
		private _heFrame = diag_frameNo;
		private _heOk = _this call HE_stride;
		private _heKey = [round (1000000 * (diag_tickTime - _heAt)),diag_frameNo-_heFrame,_heOk,
			["stride","velocity"] select (!isNil "_heWatch")];
		HE_cost set [_heKey,1 + (HE_cost getOrDefault [_heKey,0])];
		_heOk
	};
	if (!isNil "HE_strides") then {
		HE_watch = bcombat_fnc_hop_check;
		HE_turn = bcombat_fnc_hop_turn_clear;
		bcombat_fnc_hop_check = {
			private _heWatch = true;
			_this call HE_watch
		};
		bcombat_fnc_hop_turn_clear = {
			private _heAt = diag_tickTime;
			private _heFrame = diag_frameNo;
			private _heOk = _this call HE_turn;
			private _heKey = [round (1000000 * (diag_tickTime - _heAt)),diag_frameNo-_heFrame,_heOk,"turn"];
			HE_cost set [_heKey,1 + (HE_cost getOrDefault [_heKey,0])];
			_heOk
		};
	};
	// Recheck the exact request with the same points. This cannot
	// tell us which points the other planner would have offered.
	bcombat_fnc_hop_probe = {
		if (!isNil "HE_strides" || { !isNil "_heProbeCall" }) exitWith { _this call HE_probe };
		private _heProbeCall = true;
		private _heResult = _this call HE_probe;
		if (_heResult get "why" == "") then {
			private _heArgs = _this;
			isNil {
				private _heReplay = true;
				private _heOld = _heArgs call HE_probe;
				HE_answers set [hashValue (_heArgs select 0),[_heResult,_heOld get "why"]];
			};
		};
		_heResult
	};
	bcombat_fnc_hop_start = {
		private _heHop = _this call HE_launch;
		if (!canSuspend && { "start" in _heHop }) then {
			private _heMan = _this select 0;
			private _heAnswer = HE_answers getOrDefault [hashValue _heMan,[]];
			private _heWhy = if (_heAnswer isNotEqualTo [] && { (_this select 1) isEqualRef (_heAnswer select 0) }) then {
				_heAnswer select 1
			} else { ["unmatched",""] select (!isNil "HE_strides") };
			HE_seq = HE_seq + 1;
			private _heId = (_heMan getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""];
			private _heThin = [];
			{
				_x params ["_o","_lo","_hi"];
				private _w = _hi vectorDiff _lo;
				if (((_w select 0) min (_w select 1)) <= 1.25 && { ((_w select 0) max (_w select 1)) >= 1.5 }) then {
					_heThin pushBack (_x + [parseNumber ((_w select 1) < (_w select 0))]);
				};
			} forEach (_heHop get "boxes");
			HE_live set [HE_seq,[HE_seq,_heMan,_heHop,getPosASL _heMan,0,0,[],_heThin]];
			["start",HE_seq,_heId,_heWhy,"route" in _heHop] call HE_log;
		};
		_heHop
	};
	bcombat_fnc_hop_end = {
		private _heHop = _this select 1;
		if (!isNil "HE_strides" && { (_heHop get "braking") == "" }) then {
			{
				if ((_y select 2) isEqualRef _heHop) then {
					["brake",_x,_this select 2,_heHop getOrDefault ["turnBlocked",false],time] call HE_log;
				};
			} forEach HE_live;
		};
		private _heAnswer = _this call HE_end;
		if (_heHop get "result" != "") then {
			{
				private _record = HE_live get _x;
				if ((_record select 2) isEqualRef _heHop) exitWith {
					[_record] call HE_step;
					_record call HE_finish;
				};
			} forEach keys HE_live;
		};
		if (!isNil "_heAnswer") then { _heAnswer }
	};
	bcombat_fnc_cover_wounded_until = {
		private _heUntil = _this call HE_limit;
		if (_heUntil <= time) then {
			private _heTrip = (_this select 0) call WR_get;
			if (count _heTrip > 0 && { (_heTrip get "expire") isEqualTo [] }) then {
				_heTrip set ["expire",_heTrip call WR_motion];
			};
		};
		_heUntil
	};
	HE_frame = addMissionEventHandler ["EachFrame", { { [_y] call HE_step; } forEach HE_live; }];
};
TC_stop = {
	removeMissionEventHandler ["EachFrame",HE_frame];
	{ (HE_live get _x) call HE_finish; } forEach keys HE_live;
	{ ["cost",_x,_y] call HE_log; } forEach HE_cost;
	["end",HE_seq] call HE_log;
	call HE_flags;
	bcombat_fnc_cover_wounded_until = HE_limit;
	bcombat_fnc_hop_end = HE_end;
	bcombat_fnc_hop_start = HE_launch;
	bcombat_fnc_hop_probe = HE_probe;
	bcombat_fnc_hop_house_clear = HE_check;
	bcombat_fnc_hop_stride_clear = HE_stride;
	if (!isNil "HE_strides") then {
		bcombat_fnc_hop_check = HE_watch;
		bcombat_fnc_hop_turn_clear = HE_turn;
	};
	call HE_stop;
};
