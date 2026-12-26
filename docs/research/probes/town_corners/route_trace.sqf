// Extra evidence on the ordinary wall panel. No order or mutable mod data
// is issued from these observations. All coordinates in the trace are ASL.
WR_log = { diag_log text ("[WAY] " + str _this); };
WR_get = {
	private _id = (_this getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""];
	WR_live getOrDefault [_id,createHashMap]
};

WR_open = {
	params ["_id","_u","_ret"];
	if (_ret isEqualTo []) exitWith {};
	private _point = (_ret select 3) getOrDefault ["threatASL",[]];
	private _pos = getPosASL _u;
	private _goal = AGLToASL (_ret select 0);
	private _r = createHashMapFromArray [
		["id",_id],["u",_u],["goal",_goal],["origin",_pos],["point",_point],["pos",_pos],
		["at",time],["start",time],["ordered",false],["path",0],["paths",0],["planAt",-99],
		["samples",[]],["stats",[0,0,0,0,0,0,0,0,0]],["peak",0],["since",-1],
		["min",_pos distance2D _goal],["request",createHashMap],["pending",false],["seq",0],
		["asked",false],["tested",false],["expire",[]]
	];
	WR_live set [_id,_r];
	if (WR_diagnose) then {
		private _gap = 999;
		if (!isNil "_options" && { _options isEqualType [] } && { !isNil "_best" && { _best isEqualType [] && { _best param [0,""] == "cover" } } }) then {
			{
				if (_x select 0 == "cover" && { !((_x select 2) isEqualRef _ret) } && { (_x select 2 select 2) == 2 }
					&& { !([_pos,AGLToASL (_x select 2 select 0),_u] call bcombat_fnc_corner_shut) }) then {
					_gap = _gap min ((_best select 1) - (_x select 1));
				};
			} forEach _options;
		};
		["goal",_id,_gap,_point isNotEqualTo [],_pos distance2D _goal] call WR_log;
	};
};

// A conservative test of a different side. Reflect the planned path
// across its chord. Reject even one obstructed leg. This cannot find
// every possible detour. The passed paths are geometric alternatives.
WR_compare = {
	params ["_r","_points","_boxes"];
	private _man = _r get "u";
	private _point = _r get "point";
	if (_point isEqualTo [] || { count _points < 3 || { count _points > 16 } }) exitWith {};
	private _a = _points select 0;
	private _b = _points select -1;
	private _d = _b vectorDiff _a;
	private _side = vectorNormalized [_d select 1,-(_d select 0),0];
	private _other = [_a];
	private _wide = 0;
	private _possible = true;
	{
		if (_forEachIndex == 0) then { continue };
		private _lat = (_x vectorDiff _a) vectorDotProduct _side;
		_wide = _wide max abs _lat;
		private _opposite = _x vectorDiff (_side vectorMultiply (2*_lat));
		_opposite set [2,getTerrainHeightASL _opposite];
		if !([_man,_other select -1,_opposite,_boxes] call bcombat_fnc_route_lane_clear) exitWith { _possible = false; };
		_other pushBack _opposite;
	} forEach _points;
	private _exposed = {
		private _way = _this;
		private _open = 0;
		for "_i" from 1 to (count _way - 1) do {
			_open = _open + (([_way select (_i-1),_way select _i,_point,_man,objNull,true] call bcombat_fnc_cover_path_term) select 1);
		};
		_open
	};
	if (_possible && { _wide >= 1 }) then {
		["mirror",_r get "id",_points call _exposed,_other call _exposed] call WR_log;
	};
};

WR_answer = {
	params ["_r",["_end",false]];
	if !(_r get "pending") exitWith {};
	private _q = _r get "request";
	private _points = _q get "points";
	private _why = _q get "why";
	if (_points isEqualTo [] && { _why == "" }) then {
		if (isNull (_q get "planner")) then { _why = "gone"; } else { if (_end) then { _why = "superseded"; }; };
	};
	if (_points isEqualTo [] && { _why == "" }) exitWith {};
	_r set ["pending",false];
	private _length = 0;
	private _sharp = 0;
	private _cross = 0;
	for "_i" from 1 to (count _points - 1) do {
		private _a = _points select (_i-1);
		private _b = _points select _i;
		_length = _length + (_a distance2D _b);
		if (_i < count _points - 1) then {
			_sharp = _sharp max abs ((((_b getDir (_points select (_i+1))) - (_a getDir _b) + 540) mod 360) - 180);
		};
		if (_cross == 0 && { !([_r get "u",_a,_b,0.25,_q get "boxes",true] call bcombat_fnc_hop_boxes_clear) }) then { _cross = _i; };
	};
	["answer",_r get "id",_r get "seq",time - (_q get "at"),_why,count _points,
		(_q get "from") distance2D (_q get "pos"),_length,_sharp,_cross] call WR_log;
	if (!(_r get "tested") && { count _points > 2 }) then {
		_r set ["tested",true];
		[_r,_points,_q get "boxes"] call WR_compare;
	};
};

// Integrate from first order. Stationary clocks overlap. A fresh native
// PathCalculated is evidence of a plan, never proof that Arma caused a stop.
WR_sample = {
	params ["_r",["_finish",false]];
	if (WR_diagnose) then { [_r] call WR_answer; };
	private _id = _r get "id";
	private _u = _r get "u";
	private _now = time;
	if (!(_r get "ordered") && { (HW_runs getOrDefault [_id,[]]) param [2,false] }) then {
		_r set ["ordered",true];
		_r set ["pos",getPosASL _u];
		_r set ["at",_now];
	};
	private _dt = _now - (_r get "at");
	if (!(_r get "ordered") || { !_finish && { _dt < 0.1 } } || { _dt <= 0 || { !alive _u } }) exitWith {};
	private _at = getPosASL _u;
	private _stats = _r get "stats";
	private _goal = _r get "goal";
	private _point = _r get "point";
	private _d = _at distance2D _goal;
	private _v = velocity _u;
	private _speed = vectorMagnitude [_v select 0,_v select 1,0];
	_r set ["min",(_r get "min") min _d];
	_r set ["path",(_r get "path") + (_at distance2D (_r get "pos"))];
	_r set ["pos",_at];
	_r set ["at",_now];
	private _list = _r get "samples";
	_list pushBack [_now,_d];
	while { count _list > 1 && { (_list select 1 select 0) <= _now - 1 } } do { _list deleteAt 0; };
	private _add = { _stats set [_this,(_stats select _this) + _dt]; };
	0 call _add;
	if (_point isNotEqualTo []) then {
		1 call _add;
		if !([_point,_at vectorAdd [0,0,1.2],_u] call bcombat_fnc_is_hard_occluded) then { 2 call _add; };
	};
	if (_speed >= 0.5) exitWith { _r set ["since",-1]; };
	3 call _add;
	if (_r get "since" < 0) then { _r set ["since",_now-_dt]; };
	_r set ["peak",(_r get "peak") max (_now - (_r get "since"))];
	if ([_u] call bcombat_fnc_in_engine_attack) then { 4 call _add; };
	if (_r get "pending") then { 5 call _add; };
	if ([_u] call bcombat_fnc_hop_active) then { 6 call _add; };
	if (_now - (_r get "planAt") <= 1) then { 7 call _add; };
	if (time - (_u getVariable ["bcombat_suppression_time",-1e6]) < 2) then { 8 call _add; };
};
WR_tick = {
	{ [_y] call WR_sample; } forEach WR_live;
};
WR_motion = {
	private _u = _this get "u";
	private _at = getPosASL _u;
	private _v = velocity _u;
	_v set [2,0];
	private _to = (_this get "goal") vectorDiff _at;
	_to set [2,0];
	private _d = vectorMagnitude _to;
	private _first = (_this get "samples") param [0,[time,_d]];
	[time,vectorMagnitude _v,_v vectorDotProduct (vectorNormalized _to),_d,(_first select 1) - _d,
		currentCommand _u,[_u] call bcombat_fnc_hop_active]
};

WR_close = {
	private _r = WR_live get _this;
	if (isNil "_r") exitWith {};
	[_r,true] call WR_sample;
	if (WR_diagnose) then { [_r,true] call WR_answer; };
	private _man = _r get "u";
	private _point = _r get "point";
	private _here = getPosASL _man;
	private _covered = if (_point isEqualTo []) then { -1 } else {
		parseNumber (([_here,0.6,_point,_man,objNull] call bcombat_fnc_close_cover_probe) select 0)
	};
	["finish",_this,_r get "stats",_r get "peak",_r get "path",_r get "min",_r get "paths",
		_r call WR_motion,_r get "expire",_covered,[_man,_here] call bcombat_fnc_cover_house_roof,
		[_here,_r get "goal",_man] call bcombat_fnc_corner_shut,
		if (isNil "_travelUntil") then { -1 } else { _travelUntil }] call WR_log;
	WR_live deleteAt _this;
};

WR_install = {
	WR_live = createHashMap;
	WR_soldiers = +HW_men;
	WR_handlers = WR_soldiers apply {
		_x addEventHandler ["PathCalculated",{
			private _wrTrip = (_this select 0) call WR_get;
			if (count _wrTrip > 0) then {
				_wrTrip set ["paths",1 + (_wrTrip get "paths")];
				_wrTrip set ["planAt",time];
			};
		}]
	};
	if (!WR_diagnose) exitWith {
		["flags","panel",bcombat_dev_body,bcombat_dev_cover,bcombat_route_bypass] call WR_log;
		WR_oldShort = bcombat_fnc_route_shorten;
		WR_oldBypass = bcombat_fnc_route_bypass;
		WR_oldStart = bcombat_fnc_hop_start;
		// Both arms see the same inspection of the original answer.
		bcombat_fnc_route_shorten = {
			private _wrPath = _this call WR_oldShort;
			_this params ["_wrU","","_wrBoxes"];
			private _wrR = _wrU call WR_get;
			if (count _wrR > 0) then {
				private _wrCross = 0;
				for "_i" from 1 to ((count _wrPath - 1) min 6) do {
					if !([_wrU,_wrPath select (_i-1),_wrPath select _i,0.25,_wrBoxes,true] call bcombat_fnc_hop_boxes_clear)
						exitWith { _wrCross = _i; };
				};
				private _wrEnds = [_wrPath select 0,_wrPath select -1] apply {
					!([_wrU,_x,_x,0.4,_wrBoxes,true] call bcombat_fnc_hop_boxes_clear)
				};
				["short",_wrR get "id",_wrCross,_wrEnds] call WR_log;
			};
			_wrPath
		};
		bcombat_fnc_route_bypass = {
			private _wrTime = diag_tickTime;
			private _wrWay = _this call WR_oldBypass;
			private _wrMs = 1000 * (diag_tickTime - _wrTime);
			private _wrR = (_this select 0) call WR_get;
			if (count _wrR > 0) then {
				["bypass",_wrR get "id",_wrMs,count _wrWay] call WR_log;
				if (_wrWay isNotEqualTo []) then { _wrR set ["chosen",_wrWay]; };
			};
			_wrWay
		};
		bcombat_fnc_hop_start = {
			private _wrHop = _this call WR_oldStart;
			// A scheduled caller can re-enter this function unscheduled.
			if (!canSuspend && { "route" in _wrHop }) then {
				private _wrR = (_this select 0) call WR_get;
				if ("chosen" in _wrR && { ((_this select 1 get "request") get "points") isEqualRef (_wrR get "chosen") }) then {
					["used",_wrR get "id",count (_wrHop get "route")] call WR_log;
				};
			};
			_wrHop
		};
	};
	WR_oldProbe = bcombat_fnc_hop_probe;
	WR_oldCorner = bcombat_fnc_hop_corner;
	WR_oldCheck = bcombat_fnc_hop_check;
	WR_oldAsk = bcombat_fnc_route_request;
	WR_oldLimit = bcombat_fnc_cover_wounded_until;
	WR_oldLaunch = bcombat_fnc_hop_launch_probe;
	bcombat_fnc_hop_corner = WR_corner;
	bcombat_fnc_hop_probe = {
		if (!isNil "_wrBends") exitWith { _this call WR_oldProbe };
		private _wrBends = [0,0,0,0,0,0];
		private _wrR = (_this select 0) call WR_get;
		private _wrPlan = _this call WR_oldProbe;
		if (count _wrR > 0 && { !(_this param [5,false]) }) then {
			private _wrMode = if (count (_this param [6,createHashMap]) > 0) then { "route" } else {
				["later","first"] select !(_wrR get "asked")
			};
			_wrR set ["asked",true];
			["probe",_wrR get "id",time,_wrMode,_wrPlan get "why",_wrBends] call WR_log;
		};
		_wrPlan
	};
	bcombat_fnc_hop_launch_probe = {
		private _wrLaunch = _this call WR_oldLaunch;
		private _wrR = (_this select 0) call WR_get;
		if (count _wrR > 0) then { ["launch",_wrR get "id",_wrLaunch get "why"] call WR_log; };
		_wrLaunch
	};
	bcombat_fnc_route_request = {
		private _wrQ = _this call WR_oldAsk;
		private _wrR = (_this select 0) call WR_get;
		if (count _wrR > 0 && { !((_wrR get "request") isEqualRef _wrQ) }) then {
			[_wrR,true] call WR_answer;
			_wrR set ["seq",1 + (_wrR get "seq")];
			_wrR set ["request",_wrQ];
			_wrR set ["pending",true];
			[_wrR] call WR_answer;
		};
		_wrQ
	};
	bcombat_fnc_hop_check = {
		private _wrWhy = _this call WR_oldCheck;
		if (_wrWhy == "blocked") then {
			private _wrR = (_this select 0) call WR_get;
			if (count _wrR > 0) then {
				private _wrH = _this select 1;
				private _wrAt = getPosASL (_this select 0);
				["brake",_wrR get "id",time,_this call WR_lane,"route" in _wrH,
					_wrAt distance2D (_wrR get "goal"),_wrH get "leg",
					[_this select 0,_wrAt,_wrAt,0.25,_wrH get "boxes",true] call bcombat_fnc_hop_boxes_clear] call WR_log;
			};
		};
		_wrWhy
	};
	bcombat_fnc_cover_wounded_until = {
		private _wrTime = _this call WR_oldLimit;
		if (_wrTime <= time) then {
			private _wrR = (_this select 0) call WR_get;
			if (count _wrR > 0 && { (_wrR get "expire") isEqualTo [] }) then { _wrR set ["expire",_wrR call WR_motion]; };
		};
		_wrTime
	};
};
WR_restore = {
	{ _x removeEventHandler ["PathCalculated",WR_handlers select _forEachIndex]; } forEach WR_soldiers;
	if (!WR_diagnose) exitWith {
		bcombat_fnc_route_shorten = WR_oldShort;
		bcombat_fnc_route_bypass = WR_oldBypass;
		bcombat_fnc_hop_start = WR_oldStart;
		["flags","panel",bcombat_dev_body,bcombat_dev_cover,bcombat_route_bypass] call WR_log;
	};
	bcombat_fnc_hop_corner = WR_oldCorner;
	bcombat_fnc_hop_probe = WR_oldProbe;
	bcombat_fnc_hop_launch_probe = WR_oldLaunch;
	bcombat_fnc_hop_check = WR_oldCheck;
	bcombat_fnc_route_request = WR_oldAsk;
	bcombat_fnc_cover_wounded_until = WR_oldLimit;
};
