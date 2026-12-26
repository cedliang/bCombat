// The live calls below are only forwarded. Additional geometry runs against
// the search's own base, point, constraints and reservations in private data.
HP_log = { diag_log text ("[EDGES] " + str _this); };
HP_settings = {
	["settings", bcombat_dev_body, bcombat_dev_cover, bcombat_cover_corner_worth,
		bcombat_cover_end_spots, bcombat_cover_corner_fire] call HP_log;
};

// The first returned edge is the nearer side (right first for ties).
// With no answer and everything else passed, only the free test remains.
HP_reason = {
	params ["_answer","_trace","_man","_foot"];
	if (_answer != "") exitWith { _answer };
	if (_trace isEqualTo []) exitWith {
		if (abs ((_foot select 2) - getTerrainHeightASL _foot) > 0.35) exitWith { "off terrain" };
		if !([_man,ASLToAGL _foot] call bcombat_fnc_can_move_to_cover) exitWith { "out of bounds" };
		"not permitted"
	};
	if ((_trace select 0) isEqualTo []) exitWith { "no edge" };
	private _edge = _trace select 0 select 0;
	if ((_edge get "why") != "") exitWith { _edge get "why" };
	if ((_edge get "reach") > bcombat_corner_catchment ||
		{ ["anchor","out"] findIf { (_edge get _x) distance2D _foot > bcombat_corner_place } >= 0 }) exitWith { "too far" };
	if !([_man,_edge] call bcombat_fnc_corner_in_bounds) exitWith { "out of bounds" };
	"taken"
};

// Project back to the nearer physical end of the same long box. Sample
// other solid objects within a metre of its centre, excluding men and soil.
HP_edge = {
	params ["_man","_foot","_point","_object","_refined"];
	private _box = boundingBoxReal [_object,"FireGeometry"];
	_box params ["_lo","_hi"];
	if ((_hi vectorDiff _lo) findIf { _x <= 0.01 } >= 0) then {
		_box = boundingBoxReal _object;
		_lo = _box select 0;
		_hi = _box select 1;
	};
	private _span = _hi vectorDiff _lo;
	private _axis = [0,1] select ((_span select 1) > (_span select 0));
	private _end = (_lo vectorAdd _hi) vectorMultiply 0.5;
	private _local = _object worldToModel (ASLToAGL _foot);
	_end set [_axis,(_box select ((_local select _axis) > (_end select _axis))) select _axis];
	private _tip = _object modelToWorldWorld _end;
	_tip set [2,getTerrainHeightASL _tip];
	private _adjoins = false;
	{
		private _a = _tip vectorAdd [0,0,_x];
		for "_dir" from 0 to 165 step 15 do {
			private _offset = [sin _dir,cos _dir,0];
			private _hits = lineIntersectsSurfaces [_a vectorDiff _offset,_a vectorAdd _offset,_object,_man,true,6,"GEOM","FIRE"];
			if (_hits findIf {
				private _o = _x select 2;
				!isNull _o && { _o != _object && { (_x select 3) != _object } && { !(_o isKindOf "CAManBase") } }
			} >= 0) exitWith { _adjoins = true; };
		};
		if (_adjoins) exitWith {};
	} forEach bcombat_corner_heights;
	private _heights = bcombat_corner_heights apply {
		private _a = _foot vectorAdd [0,0,_x];
		private _hit = [_a,_a vectorAdd ((vectorNormalized (_point vectorDiff _a)) vectorMultiply 6),_man] call bcombat_fnc_corner_ray;
		if (_hit isEqualTo []) then { -1 } else { _hit select 2 }
	};
	([_man,_foot,_point,0.3] call HP_corner_find) params ["_grid","_edges"];
	([_man,_foot,_point,0.15] call HP_corner_find) params ["_fine","_closer"];
	private _depth = if (_edges isEqualTo []) then { [] } else { (_edges select 0) getOrDefault ["bracket",[]] };
	[_adjoins,_refined,_heights,_grid,_fine,_depth,_closer apply { _x get "why" }]
};

// Raw samples and the object winner(s) are distinct denominators. A roof
// overhead can mean a porch. A clear straight chord is no route guarantee.
HP_house = {
	params ["_building","_man","_enemy","_base","_point","_area","_taken","_limit","_ctx","_halt"];
	private _args = [_building,true,_man,_enemy,_base,_point,true,_area,group _man,_taken,_limit,_ctx,false,true];
	private _raw = _args call HP_cover_eval_outdoor;
	private _results = _args call bcombat_fnc_cover_eval_outdoor;
	private _inside = 0;
	private _under = 0;
	private _enclosed = 0;
	private _classify = {
		private _pos = _this;
		private _agl = ASLToAGL _pos;
		private _trip = _base distance2D _pos;
		if (surfaceIsWater _pos || { (surfaceNormal _pos) select 2 < 0.70 }) exitWith { "ground" };
		if (_area isNotEqualTo [] && { !(_agl inArea _area) }) exitWith { "area" };
		if (_trip < 1.2 || { _limit > 0 && { _base distance _pos > _limit } } ||
			{ _halt && { _trip < bcombat_halt_min_travel || { _trip > (bcombat_halt_max_travel min (bcombat_cover_radius select 0)) } } }) exitWith { "travel" };
		if !([_man,_agl] call bcombat_fnc_can_move_to_cover) exitWith { "orders" };
		if ([group _man,_pos,_taken] call bcombat_fnc_cover_is_reserved) exitWith { "reserved" };
		if ([_pos,_man] call bcombat_fnc_cover_is_occupied) exitWith { "occupied" };
		private _over = lineIntersectsSurfaces [_pos vectorAdd [0,0,1.65],_pos vectorAdd [0,0,10],_man,objNull,true,4,"GEOM","NONE"];
		private _roof = _over findIf { (_x select 2) == _building || { (_x select 3) == _building } } >= 0;
		if (_roof) then {
			_under = _under + 1;
			private _a = _pos vectorAdd [0,0,1];
			if ([0,90,180,270] findIf {
				private _b = _a vectorAdd [14 * sin _x,14 * cos _x,0];
				(lineIntersectsSurfaces [_a,_b,_man,objNull,true,10,"GEOM","NONE"]) findIf {
					(_x select 2) == _building || { (_x select 3) == _building }
				} < 0
			} < 0) then { _enclosed = _enclosed + 1; };
		};
		if !([_pos,_man] call bcombat_fnc_cover_pos_clear) exitWith {
			if (_roof) then { _inside = _inside + 1; };
			"clearance"
		};
		if !([_pos,0.60,_point,_man,_enemy,!_halt] call bcombat_fnc_cover_destination_protected) exitWith { "protection" };
		"pass"
	};
	private _causes = _raw apply { _x call _classify };
	private _passes = [];
	{
		(_x select 1) params ["_agl","","","_meta"];
		private _pos = AGLToASL _agl;
		private _trip = _base distance2D _pos;
		if ((_meta get "class") != "hard" || { !([_man,_agl] call bcombat_fnc_can_move_to_cover) }) then { continue };
		if (_halt && { _trip < bcombat_halt_min_travel || { _trip > (bcombat_halt_max_travel min (bcombat_cover_radius select 0)) } }) then { continue };
		private _answer = [_man,_pos,_point] call HP_corner_place;
		private _above = lineIntersectsSurfaces [_pos vectorAdd [0,0,8],_pos vectorAdd [0,0,0.02],_man,objNull,true,12,"GEOM","NONE"];
		private _roof = _above findIf { ((_x select 2) == _building || { (_x select 3) == _building }) && { (_x select 0 select 2) > (_pos select 2) + 1.7 } } >= 0;
		private _step = _above findIf {
			private _z = (_x select 0 select 2) - (_pos select 2);
			_z > 0.35 && { _z <= 1.7 && { (_x select 1 select 2) > 0.65 } && { !((_x select 2) isKindOf "CAManBase") } }
		} >= 0;
		private _blocked = [_base,_pos,_man] call bcombat_fnc_corner_shut;
		_passes pushBack [_answer,_trip,_roof,_step,_blocked,_meta getOrDefault ["endSpot",false]];
	} forEach _results;
	// Supplementary ceiling, before the cheap per-object score. Reuse
	// the returned places and inspect the other surviving samples once.
	private _others = [];
	{
		private _pos = _x;
		if ((_causes select _forEachIndex) == "pass" &&
			{ _results findIf { (_x select 1 select 0) distance2D _pos < 0.001 } < 0 }) then {
			_others pushBack [[_man,_pos,_point] call HP_corner_place,_base distance2D _pos];
		};
	} forEach _raw;
	["house",_hpId,_causes,_passes,_under,_inside,_enclosed,_others] call HP_log;
};

// Repeat the earlier six-place question in pre-credit order. Record the
// rank of the live challenger even if it fell outside the first six.
HP_compare = {
	params ["_man","_point","_ranked","_looks","_winner"];
	private _positions = [];
	{ _positions pushBackUnique (AGLToASL (_x select 2 select 0)); } forEach _ranked;
	private _top = _positions select [0,6];
	private _hits = [];
	{
		([_man,_x,_point] call TC_testPlace) params ["_hope","_why","_lane"];
		if ((_hope && { _why == "" }) || { _lane == "" }) then { _hits pushBack _forEachIndex; };
	} forEach _top;
	private _look = if (_looks isEqualTo []) then { -1 } else { _positions find (AGLToASL (_looks select 0 select 0 select 0)) };
	["six",_hpId,count _positions,_hits,_look,_positions find (AGLToASL (_winner select 0))] call HP_log;
};

HP_scan = {
	params ["_hpId","_frame","_kind","_args","_pool","_winner","_looks","_gate","_trigger"];
	private _started = diag_tickTime;
	_args params ["_man","_enemy","_radius","","_area","_incoming","_snapshot"];
	_snapshot params ["_base","_anchor"];
	_anchor params ["_known","_point"];
	private _halt = _kind == "halt";
	private _ranked = [];
	private _chosen = -1;
	private _end = false;
	private _status = "";
	if (_winner isNotEqualTo []) then {
		_chosen = _base distance2D (_winner select 0);
		_end = (_winner select 3) getOrDefault ["endSpot",false];
		_status = (_winner select 3) get "engageStatus";
	};
	{
		private _ret = _x select 1;
		_ret params ["_agl","","_type","_meta"];
		private _d = _base distance2D _agl;
		if (_halt && { _d < bcombat_halt_min_travel || { _d > (bcombat_halt_max_travel min (bcombat_cover_radius select (_type == 1))) }
			|| { !([_man,_agl] call bcombat_fnc_can_move_to_cover) } }) then { continue };
		private _score = (_meta get "score") - ((_meta get "terms") getOrDefault ["corner",0]);
		_ranked pushBack [-_score,_forEachIndex,_ret];
	} forEach (_pool param [4,[]]);
	_ranked sort true;
	if (_halt && { _ranked findIf { (_x select 2) isEqualRef _winner } < 0 }) then { _chosen = -1; };
	{
		_x params ["_ret","_reason","_refined","_gap"];
		private _extra = [];
		private _isEnd = (_ret select 3) getOrDefault ["endSpot",false];
		if (_isEnd && { _reason == "no edge" }) then {
			_extra = [_man,AGLToASL (_ret select 0),_point,_ret select 1,_refined] call HP_edge;
		};
		["look",_hpId,_isEnd,_ret isEqualRef _winner,_reason,_gap,_extra] call HP_log;
	} forEach _looks;
	private _houses = [];
	private _current = "unknown";
	if (_known && { _point isNotEqualTo [] } && { alive _man }) then {
		if (bcombat_cover_corner_fire) then {
			if (!_halt && { _winner isNotEqualTo [] }) then { [_man,_point,_ranked,_looks,_winner] call HP_compare; };
		} else {
			_current = "";
			{
				_current = [_man,AGLToASL (_x select 2 select 0),_point] call HP_corner_place;
				if (_current != "") exitWith {};
			} forEach _ranked;
			_houses = (nearestObjects [ASLToAGL _base,["House"],_radius]) select {
				alive _x && { ((_x buildingPos 0) select 0) != 0 }
			};
			private _taken = _pool param [3,[_man,false] call bcombat_fnc_cover_blacklist_purge];
			private _limit = _radius min (_incoming param [1,0]);
			private _ctx = _incoming param [2,[]];
			{ [_x,_man,_enemy,_base,_point,_area,_taken,_limit,_ctx,_halt] call HP_house; } forEach _houses;
		};
	};
	["scan",_hpId,_kind,diag_frameNo - _frame,count _ranked,_chosen,_end,_status,_gate,count _looks,
		_known,alive _man,_pool isEqualTo [],_current,count _houses,1000 * (diag_tickTime - _started),_trigger] call HP_log;
};

HP_drain = {
	if (HP_jobs isNotEqualTo [] && { HP_frame != diag_frameNo }) then {
		HP_frame = diag_frameNo;
		(HP_jobs deleteAt 0) call HP_scan;
	};
};
HP_record = {
	params ["_kind","_winner",["_trigger","halt"]];
	if (_hpCapture isEqualTo []) exitWith { ["missing",_kind] call HP_log; };
	HP_count = HP_count + 1;
	HP_jobs pushBack ([HP_count,diag_frameNo,_kind] + _hpCapture + [_winner,_hpLooks,_hpGate,_trigger]);
	call HP_drain;
};

TC_start = {
	call HP_settings;
	["supplement"] call HP_log;
	HP_live = false;
	HP_count = 0;
	HP_jobs = [];
	HP_frame = -1;
	HP_tap = ["bcombat_actionLine",{
		if (_this select 0 == "DEF") then { HP_live = true; };
		if (_this select 0 == "END") then { HP_live = false; };
	}] call CBA_fnc_addEventHandler;
	HP_handler = addMissionEventHandler ["EachFrame",HP_drain];
	HP_find = bcombat_fnc_find_cover_pos;
	HP_choose = bcombat_fnc_cover_choose;
	HP_collect = bcombat_fnc_cover_collect;
	bcombat_fnc_find_cover_pos = {
		private _hpCapture = [];
		private _hpLooks = [];
		private _hpGate = "not priced";
		private _hpRet = _this call HP_find;
		if (HP_live) then { ["halt",if (isNil "_hpRet") then { [] } else { _hpRet }] call HP_record; };
		if (isNil "_hpRet") exitWith { nil };
		_hpRet
	};
	bcombat_fnc_cover_choose = {
		private _hpCapture = [];
		private _hpLooks = [];
		private _hpGate = "not priced";
		private _hpRet = _this call HP_choose;
		private _hpS = _this select 0;
		if (HP_live && { _hpS get "incoming" } && { (_hpS get "search") == "ready" }) then {
			private _hpBest = _hpRet select 0;
			[_hpS get "intent",if (_hpBest select 0 == "cover") then { _hpBest select 2 } else { [] },_hpS get "trigger"] call HP_record;
		};
		_hpRet
	};
	bcombat_fnc_cover_collect = {
		private _hpResult = _this call HP_collect;
		if (!isNil "_hpCapture") then { _hpCapture = [_this,_hpResult]; };
		_hpResult
	};
	if (!bcombat_cover_corner_fire) exitWith {};
	HP_price = bcombat_fnc_cover_price_corners;
	HP_place = bcombat_fnc_corner_place;
	HP_edges = bcombat_fnc_corner_find;
	bcombat_fnc_cover_price_corners = {
		if (!isNil "_hpGate") then { _hpGate = ["available","busy"] select (bcombat_corner_frame == diag_frameNo); };
		_this call HP_price
	};
	bcombat_fnc_corner_place = {
		private _hpTrace = [];
		private _hpAnswer = _this call HP_place;
		if (!isNil "_hpLooks") then {
			private _hpReason = [_hpAnswer,_hpTrace,_this select 0,_this select 1] call HP_reason;
			_hpLooks pushBack [_cover,_hpReason,(_hpTrace param [0,[]]) isNotEqualTo [],(_best select 1) - (_option select 1)];
		};
		_hpAnswer
	};
	bcombat_fnc_corner_find = {
		private _hpFound = _this call HP_edges;
		if (!isNil "_hpTrace" && { _hpTrace isEqualTo [] }) then { _hpTrace pushBack _hpFound; };
		_hpFound
	};
};
TC_stop = {
	removeMissionEventHandler ["EachFrame",HP_handler];
	["bcombat_actionLine",HP_tap] call CBA_fnc_removeEventHandler;
	bcombat_fnc_find_cover_pos = HP_find;
	bcombat_fnc_cover_choose = HP_choose;
	bcombat_fnc_cover_collect = HP_collect;
	if (bcombat_cover_corner_fire) then {
		bcombat_fnc_cover_price_corners = HP_price;
		bcombat_fnc_corner_place = HP_place;
		bcombat_fnc_corner_find = HP_edges;
	};
	["done",HP_count,count HP_jobs] call HP_log;
	call HP_settings;
};
