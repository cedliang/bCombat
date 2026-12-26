// A private shortlist, never the mod's mutable options. Keep the original
// order for ties. Halt tests travel AFTER picking its top finalist, so a
// rejected top can leave legal runners-up with no chosen place.
TC_queue = {
	params ["_mode","_man","_who","_at","_base","_point","_opts","_chosen"];
	private _started = diag_tickTime;
	private _rank = [];
	{
		if ((_x select 0) != "cover") then { continue };
		(_x select 2) params ["_pos","","_type"];
		private _d = _pos distance2D _base;
		private _ok = _mode == "fire" || { _d >= bcombat_halt_min_travel && { _d <= bcombat_halt_max_travel }
			&& { _d <= (bcombat_cover_radius select (_type == 1)) } && { [_man,_pos] call bcombat_fnc_can_move_to_cover } };
		_rank pushBack [-(_x select 1),_forEachIndex,AGLToASL _pos,_ok];
	} forEach _opts;
	_rank sort true;
	private _top = _rank isNotEqualTo [] && { (_rank select 0) select 3 };
	private _eligible = _rank select { _x select 3 };
	private _places = [];
	{ _places pushBackUnique (_x select 2); } forEach _eligible;
	private _pick = if (_mode == "replay") then { [-1,0] select _top } else { _places find (AGLToASL _chosen) };
	private _status = if (_mode == "replay") then { ["rejected","offered"] select _top } else {
		if (_pick < 0) then { _places insert [0,[AGLToASL _chosen]]; _pick = 0; "missing" } else { ["other","agreed"] select (_pick == 0 && _top) }
	};
	private _head = [_mode,_who,_at,_status,count _rank,count _eligible,count _places,_pick,time - _at];
	if (_places isEqualTo [] || { _point isEqualTo [] }) then {
		["search",_head,[],0,0] call TC_log;
	} else {
		private _six = _places select [0,6];
		if (_pick >= 6) then { _six set [5,_places select _pick]; _head set [7,5]; };
		TC_jobs pushBack [_head,_man,+_base,+_point,_six,diag_frameNo];
	};
	if (_mode == "fire") then { TC_capture = TC_capture + (diag_tickTime - _started); };
};

// Halt offers expose a destination but not the rest of the pool. Re-evaluate
// the same search on scratch arrays before the caller reserves his choice.
TC_pool = {
	params ["_man","_target","_base","_point"];
	private _area = [_man,"hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo []) exitWith { [] };
	private _reach = (((_base distance2D (_area select 0)) + (_area select 1)) min bcombat_halt_max_travel) + 5;
	private _radii = bcombat_cover_radius apply { _x min _reach };
	private _pool = [_man,_target,_radii select 0,_radii select 1,_area,[],[_base,[true,_point],[]]] call TC_cover_collect;
	if (_pool isEqualTo []) exitWith { [] };
	private _fight = [_man] call bcombat_fnc_may_open_fire && { !([_man] call bcombat_fnc_fire_locked_by_mission) };
	private _stances = if (_fight) then { [_man] call bcombat_fnc_cover_peek_stances } else { [] };
	private _opts = [];
	[_man,_target,["evade","hold"] select _fight,_pool,_opts,_stances] call bcombat_fnc_cover_evaluate;
	_opts
};

// OPEN is synchronous. Read the comparison's situation and chosen option
// while in voluntary_commit. A free positioning walk can also be named halt.
TC_opened = {
	private _what = _this select 5;
	if !(_what in ["halt","corner turn","corner seat"]) exitWith {};
	private _man = objectFromNetId (_this select 3);
	private _who = _man getVariable ["BTF_uid",-1];
	if (_who < 0) exitWith {};
	if (_what != "halt") exitWith {
		private _routine = _man getVariable ["bcombat_corner",createHashMap];
		if ("hold" in _routine) then {
			private _track = [_man,_who,_routine get "hold"] call TC_begin;
			["cornerAction",_this select 1,_track get "id",_who,_routine getOrDefault ["kind",""]] call TC_log;
		};
	};
	if (isNil "_s" || { !(_s isEqualType createHashMap) } || { !("haltSearch" in _s) }
		|| { isNil "_chosen" } || { !(_chosen isEqualType []) } || { (_chosen param [0,""]) != "halt" }) exitWith {
		["otherHalt",_who,time] call TC_log;
	};
	private _startCost = diag_tickTime;
	TC_charged set [_who,_s get "haltSearch"];
	private _places = [_man,_s get "target",_s get "from",_s get "point"] call TC_pool;
	["halt",_man,_who,time,_s get "from",_s get "point",_places,(_chosen select 2) select 0] call TC_queue;
	TC_capture = TC_capture + (diag_tickTime - _startCost);
};

// No action event for a fruitless search or a losing alternative. Date it
// by its actual charge and mark the following frame's reconstruction apart.
TC_replay = {
	params ["_man","_who","_at"];
	private _target = getAttackTarget _man;
	if (isNull _target || { !alive _target } || { !([_man,_target] call bcombat_fnc_is_enemy) }) then { _target = _man findNearestEnemy _man; };
	if (isNull _target || { !alive _man }) exitWith { ["gap",_who,_at] call TC_log; };
	private _raw = _man targetKnowledge _target;
	private _k = [_man,_target,_raw,time] call bcombat_fnc_halt_knowledge;
	private _a = [_man,_k] call bcombat_fnc_anchor_from_knowledge;
	if (!(_a select 0) || { _raw select 7 }) exitWith { ["gap",_who,_at] call TC_log; };
	private _age = ([_raw,time] call bcombat_fnc_knowledge_from_raw) select 1;
	private _point = _a select 1;
	if (_age >= 0 && { _age < bcombat_initiative_memory_seconds }) then {
		_point = ([_man,_target,_raw,_point] call bcombat_fnc_position_evidence) select 1;
	};
	private _base = getPosASL _man;
	private _opts = [_man,_target,_base,_point] call TC_pool;
	["replay",_man,_who,_at,_base,_point,_opts,[]] call TC_queue;
};

// Test the place as a holder, before any approach offset. Keep the cheap
// sweep and full recogniser separate. A clear lane still needs a usable
// corner, shelter against the original point and no competing watcher.
TC_testPlace = {
	params ["_man","_place","_point"];
	private _hope = [_man,_place,_point] call bcombat_fnc_corner_hope;
	private _why = ([_man,_place,_point] call TC_corner_offer) select 1;
	private _lane = "off";
	if (bcombat_dev_body && { !_hope || { _why != "" } }) then {
		_lane = "none";
		if (_why != "off terrain") then {
			{
				private _at = _x;
				([_man,_place,_at] call TC_corner_offer) params ["_offer","_fail"];
				_lane = _fail;
				if (_lane == "" && { !([_offer get "anchor",_point,_man] call bcombat_fnc_corner_covered) }) then { _lane = "not covered"; };
				if (_lane == "" && { [_man,_offer,_at] call bcombat_fnc_corner_lane_taken }) then { _lane = "taken"; };
				if (_lane == "") exitWith {};
			} forEach ([_man,_place,_point] call bcombat_fnc_corner_lanes);
		};
	};
	[_hope,_why,_lane]
};

TC_scan = {
	params ["_head","_man","_base","_point","_places","_frame"];
	private _at = diag_tickTime;
	private _rows = _places apply { [_x call TC_xyz] + ([_man,_x,_point] call TC_testPlace) };
	private _ms = 1000 * (diag_tickTime - _at);
	["search",_head,_rows,diag_frameNo - _frame,_ms,_base call TC_xyz,_point call TC_xyz] call TC_log;
};

TC_panelStart = {
	TC_jobs = [];
	TC_charged = TC_men apply { -1 };
	TC_frames = 0;
	TC_capture = 0;
	TC_work = 0;
	TC_maxWork = 0;
};

TC_charges = {
	{
		private _next = _x getVariable ["bcombat_halt_next",-1];
		if (_next > (TC_charged select _forEachIndex)) then {
			TC_charged set [_forEachIndex,_next];
			[_x,_forEachIndex,_next - bcombat_halt_retry] call TC_replay;
		};
	} forEach TC_men;
};

TC_panelFrame = {
	private _startWork = diag_tickTime;
	call TC_charges;
	if (TC_jobs isNotEqualTo []) then { (TC_jobs deleteAt 0) call TC_scan; };
	private _cost = 1000 * (TC_capture + (diag_tickTime - _startWork));
	TC_capture = 0;
	TC_frames = TC_frames + 1;
	TC_work = TC_work + _cost;
	TC_maxWork = TC_maxWork max _cost;
};

TC_panelStop = {
	call TC_charges;
	["panel",TC_frames,TC_work,TC_maxWork,count TC_jobs] call TC_log;
	{ ["pending",_x select 0] call TC_log; } forEach TC_jobs;
};
