// Dedicated server, one fresh fight. All observer state belongs to TC_*.
// No calls of corner_offer (purges reservations), grenade_evading (writes its clock)
// or the normal threat list (caches weapons). run.py prefixes three private copies.
TC_log = { diag_log text ("[TC] " + str _this); };
TC_xyz = { _this apply { _x toFixed 3 } };

// First failure in tick_ask order. Its raise_in_cover_free call passes walking=true,
// so even his last moving step may look. The detail distance is -1 in this scene.
TC_gate = {
	params ["_man", "_h"];
	private _evade = _man getVariable ["bcombat_grenade_evade", []];
	switch (true) do {
		case ([_man] call bcombat_fnc_has_task): { "busy" };
		case !([_man] call bcombat_fnc_cover_at_hold): { "away from cover" };
		case (!bcombat_allow_initiative): { "initiative off" };
		case (!bcombat_allow_cover): { "cover off" };
		case !([_man] call bcombat_fnc_is_ai_unit): { "AI ineligible" };
		case (!local group _man): { "group remote" };
		case ([_man] call bcombat_fnc_is_player_led): { "player led" };
		case (behaviour _man != "COMBAT"): { "behaviour" };
		case !(currentCommand _man in ["STOP","ATTACK"]): { "command" };
		case ((_h param [3,-1]) < 0): { "before hold" };
		case (time >= (_h select 4) && { currentCommand _man != "STOP" || { !([_man,_h] call bcombat_fnc_cover_extra_time) } }): { "expired" };
		case ((_h param [8,-1]) >= 0): { "waiting for cover" };
		case !([_man] call bcombat_fnc_cover_owns_stop): { "STOP unowned" };
		case ((isNil "TC_bodyPanel" || { !bcombat_dev_body }) && { ([_man,"retained",""] call bcombat_fnc_cover_field) == "squad stopped" }): { "squad stopped" };
		case !([_man] call bcombat_fnc_can_reposition): { "cannot reposition" };
		case !([_man] call bcombat_fnc_may_open_fire): { "hold fire" };
		case (_evade isNotEqualTo [] && { time < (_evade select 1) } && { _evade select 2 < 0 || { time - (_evade select 2) < bcombat_grenade_evade_after } }): { "grenade" };
		case !(_man checkAIFeature "COVER"): { "COVER" };
		case !(_man checkAIFeature "FIREWEAPON"): { "FIREWEAPON" };
		case !(_man checkAIFeature "TARGET"): { "TARGET" };
		case (!(_man checkAIFeature "AUTOTARGET") && { !("AUTOTARGET" in ((_man getVariable ["bcombat_task_ai_state",[[]]]) select 0)) }): { "AUTOTARGET" };
		case !(toUpper unitPos _man in ["AUTO", toUpper (_man getVariable ["bcombat_stance",""])]): { "stance" };
		default { "" };
	}
};

// Prioritise his opponents as the routine does. Keep the nearest known place or
// a perceived incoming bearing even if it is too uncertain for a corner offer.
TC_point = {
	params ["_man", "_h"];
	private _point = [];
	private _raw = [];
	{
		if (isNull _x || { !([_man,_x] call bcombat_fnc_is_enemy) }) then { continue };
		private _tk = _man targetKnowledge _x;
		if (_tk select 7) then { continue };
		private _k = [_tk,time] call bcombat_fnc_knowledge_from_raw;
		if (!(_k select 0) || { (_k select 1) > 30 } || { (_k select 3) isEqualTo [0,0,0] }) then { continue };
		if (_raw isEqualTo []) then { _raw = +(_k select 3); };
		private _a = [_man,_k] call bcombat_fnc_anchor_from_knowledge;
		if (_a select 0) exitWith { _point = ([_man,_x,_tk,_a select 1] call bcombat_fnc_position_evidence) select 1; };
	} forEach (([_man,_h] call bcombat_fnc_corner_enemies) + (_man targets [true,0,[],30]));
	if (_point isNotEqualTo []) exitWith { _point };
	if (_raw isNotEqualTo []) exitWith { _raw };
	([_man] call bcombat_fnc_get_fire_bearing) select 1
};

// The low hard-cover ray of unit_in_cover, shortened to two metres horizontally
// so a distant terrain hit cannot be reported as cover at his feet.
TC_screen = {
	params ["_man", "_point"];
	if (_point isEqualTo []) exitWith { -1 };
	private _a = (getPosASL _man) vectorAdd [0,0,0.6];
	private _b = _a vectorAdd ((_point vectorDiff _a) vectorMultiply (1 min (2 / ((_point distance2D _a) max 0.01))));
	parseNumber ([_b,_a,_man] call bcombat_fnc_is_hard_occluded)
};

// Revisit a failed sweep once. A queued look has one specific last opponent.
// If hope rejected every place, the first pass saw all of them and asks did
// not advance. Find the hard edge even when no long ray was possible.
TC_end = {
	params ["_man","_h","_queued"];
	private _points = if (_queued isNotEqualTo []) then { [_queued] } else { ([_man,_h] call TC_asks) apply { _x select 1 } };
	private _here = getPosASL _man;
	private _end = 0;
	{
		private _edges = [_man,_here,_x,0.3] call bcombat_fnc_corner_find;
		{
			if ((_x getOrDefault ["reach",99]) > bcombat_corner_catchment) then { continue };
			private _why = _x get "why";
			if (_why == "no line past the edge") then { _end = 1; };
			if ("out" in _x) then { TC_reopened = TC_reopened + 1; };
		} forEach _edges;
	} forEach _points;
	if (_points isEqualTo []) then { TC_unplaced = TC_unplaced + 1; };
	_end
};

// One event and the actual offered destinations. Chunk separately to avoid RPT truncation.
TC_event = {
	params ["_kind","_who","_here","_point","_source","_spots","_held"];
	TC_count = TC_count + 1;
	["event",TC_count,_kind,_who,time,_here call TC_xyz,_point call TC_xyz,_source,count _spots,_held] call TC_log;
	for "_i" from 0 to (count _spots - 1) step 8 do {
		["spots",TC_count,(_spots select [_i,8]) apply { _x call TC_xyz }] call TC_log;
	};
	TC_count
};

TC_begin = {
	params ["_man","_who","_h"];
	private _old = TC_tracks select _who;
	if ((_old get "hold") isEqualRef _h) exitWith { _old };
	private _search = TC_moves select _who;
	_search params ["_source","_spots","_threat"];
	private _point = [_man,_h] call TC_point;
	if (_point isEqualTo []) then { _point = _threat; };
	private _id = ["hold",_who,getPosASL _man,_point,_source,_spots,false] call TC_event;
	private _track = createHashMapFromArray [
		["hold",_h],["id",_id],["barred",[0,0,0]],["failed",0],["why",""],["edge",-1],["queued",[]]
	];
	TC_tracks set [_who,_track];
	TC_moves set [_who,["unknown",[],[]]];
	_track
};

// action_write publishes its arrays synchronously. For the one press option in
// every reactive comparison, read action_offer's caller locals while they exist.
// Copy positions, never retain an editable reference to an option or its metadata.
TC_line = {
	private _tag = _this select 0;
	if (_tag == "OPEN" && { !isNil "TC_bodyPanel" }) then { _this call TC_opened; };
	if (_tag == "LEG" && { !isNil "TC_bodyPanel" } && { (_this select 4) in ["out","sees"] }
		&& { !isNil "_r" } && { _r isEqualType createHashMap } && { "act" in _r }) then {
		["edgeLeg",_this select 1,_this select 4,_r getOrDefault ["kind",""]] call TC_log;
	};
	if (_tag == "OPT" && { _this select 5 == "press" }) exitWith {
		if (isNil "_options" || { isNil "_s" } || { isNil "_best" } || { !(_s isEqualType createHashMap) }) exitWith { TC_missed = TC_missed + 1; };
		private _man = _s get "unit";
		private _who = _man getVariable ["BTF_uid",-1];
		if (_who < 0 || { netId _man != (_this select 3) }) exitWith { TC_missed = TC_missed + 1; };
		private _win = _best select 0;
		if !(_win in ["cover","stay"]) exitWith {};
		private _spots = (_options select { _x select 0 == "cover" }) apply { AGLToASL ((_x select 2) select 0) };
		private _point = +((_s get "anchor") select 1);
		private _source = _s get "search";
		if (_win == "stay") exitWith {
			private _held = count ([_man] call bcombat_fnc_cover_hold) >= 9;
			["stay",_who,_s get "base",_point,_source,_spots,_held] call TC_event;
		};
		if (!isNil "TC_bodyPanel" && { _s getOrDefault ["incoming",false] }) then {
			["fire",_man,_who,time,_s get "base",_point,_options,(_best select 2) select 0] call TC_queue;
		};
		TC_pending set [_who,[time,_source,_spots,_point]];
	};
	if (_tag == "OPEN" && { !((_this select 5) in ["corner seat","corner turn"]) }) exitWith {
		private _who = (objectFromNetId (_this select 3)) getVariable ["BTF_uid",-1];
		if (_who < 0) exitWith {};
		private _pending = TC_pending select _who;
		private _data = if (_pending select 0 == time) then { _pending select [1,3] } else { ["unknown",[],[]] };
		TC_moves set [_who,_data];
		TC_pending set [_who,[-1]];
		TC_open set [_this select 1,_who];
	};
	if (_tag == "CLOSE") exitWith {
		private _who = TC_open deleteAt (_this select 1);
		if (isNil "_who" || { _this select 4 != "holding" }) exitWith {};
		private _man = TC_men select _who;
		private _h = [_man] call bcombat_fnc_cover_hold;
		if (count _h >= 9) then { [_man,_who,_h] call TC_begin; };
	};
};

// Read changes in the routine's stage counters. A new refusal supersedes the
// last one. A later reset of 'why' alone cannot erase the answer to a sweep.
TC_follow = {
	private _r = _this;
	private _man = _r get "unit";
	private _who = _man getVariable ["BTF_uid",-1];
	if (_who < 0) exitWith {};
	private _h = _r get "hold";
	private _track = [_man,_who,_h] call TC_begin;
	if ((_r get "state") != "ask") exitWith {};
	private _said = _r getOrDefault ["said",createHashMap];
	private _barred = _said getOrDefault ["not looked",createHashMap];
	private _counts = _track get "barred";
	{
		private _n = _barred getOrDefault [_x,0];
		if (_n > (_counts select _forEachIndex)) then {
			_counts set [_forEachIndex,_n];
			private _why = if (_x == "no threat placed") then { _x } else { [_man,_h] call TC_gate };
			if (_why == "") then { _why = "gate changed"; };
			_track set ["why",_why];
			_track set ["edge",-1];
		};
	} forEach ["busy or not at his cover","not permitted","no threat placed"];
	private _failed = 0;
	{ _failed = _failed + _x; } forEach (values (_said getOrDefault ["no corner",createHashMap]));
	if (_failed > (_track get "failed")) then {
		private _why = _r get "why";
		private _edge = if (_why == "no line past the edge") then { [_man,_h,_track get "queued"] call TC_end } else { -1 };
		_track set ["why",_why];
		_track set ["edge",_edge];
		_track set ["failed",_failed];
	};
	private _q = _r get "queue";
	_track set ["queued",if (_q isEqualTo []) then { [] } else { +(_q select 0 select 1) }];
};

// Sample one squad at a time, 150 offsets per squad. The latest corroborated
// personal sighting continues to count when the view closes or the witness dies.
TC_batch = {
	params ["_sec","_sq"];
	private _members = TC_men select [8 * _sq,8];
	private _live = _members select { alive _x && { !isPlayer _x } && { isNull objectParent _x } };
	private _seen = TC_seen select _sq;
	if (_live isNotEqualTo []) then {
		private _witness = _live select 0;
		{
			private _age = [_witness,_x] call bcombat_fnc_squad_view_age;
			if (_age >= 0) then { _seen = _seen max (time - _age); };
		} forEach (_witness targets [true,0,[],30]);
		TC_seen set [_sq,_seen];
	};
	private _ids = [];
	private _detail = !isNil "TC_activity";
	private _walking = if (_detail) then { { private _v = velocity _x; vectorMagnitude [_v select 0,_v select 1,0] >= 0.5 } count _live } else { 0 };
	{
		private _man = _x;
		private _who = _man getVariable "BTF_uid";
		_ids pushBack _who;
		if (!isNil "TC_watch") then { [_man,_who] call TC_watch; };
		private _hit = TC_incoming select _who;
		private _contact = time - _seen <= 30 || { time - _hit <= 15 };
		private _velocity = velocity _man;
		private _speed = vectorMagnitude [_velocity select 0,_velocity select 1,0];
		private _moving = _speed >= 0.5;
		private _screen = -2;
		private _id = 0;
		private _state = "";
		private _why = "";
		private _edge = -1;
		private _act = "";
		private _gate = "";
		private _h = [_man] call bcombat_fnc_cover_hold;
		if (count _h >= 9 && { (_h select 3) >= 0 }) then {
			private _track = [_man,_who,_h] call TC_begin;
			_id = _track get "id";
			private _r = _man getVariable ["bcombat_corner",createHashMap];
			_state = _r getOrDefault ["state","ended"];
			if (!isNil "TC_bodyPanel") then {
				["kind",_sec,_who,_id,_r getOrDefault ["kind",""],([_man,"retained",""] call bcombat_fnc_cover_field) == "squad stopped"] call TC_log;
			};
			if (_state in ["out","look","fire","back","fix"]) then {
				_act = (_r getOrDefault ["act",createHashMap]) getOrDefault ["id",""];
			};
			if (_state in ["ask","ended"]) then {
				_gate = [_man,_h] call TC_gate;
				_why = _track get "why";
				_edge = _track get "edge";
			};
		} else {
			if (_contact) then {
				private _point = [];
				if (!_moving) then {
					_point = [_man,_h] call TC_point;
					_screen = [_man,_point] call TC_screen;
				};
				if (_detail && { _screen != 1 }) then {
					[_man,_who,_sec,_moving,_point,_walking,count _live] call TC_activity;
					if (!_moving && { isNil "TC_bodyPanel" } && { !isNil "TC_funnel" }) then { [_man,_who,_sec] call TC_funnel; };
				};
			};
		};
		["second",_sec,_who,time - _seen <= 30,time - _hit <= 15,_moving,_screen,_id,_state,_why,_edge,_act,_gate] call TC_log;
	} forEach _live;
	["batch",_sec,_sq,time - BTF_t0,_ids] call TC_log;
};

TC_frame = {
	if (isNil "BTF_t0" || { time - BTF_t0 >= 150 }) exitWith {};
	private _start = diag_tickTime;
	if (!isNil "TC_bodyPanel") then { call TC_panelFrame; };
	{ _x call TC_follow; } forEach bcombat_corners;
	while { TC_next < 900 && { time - BTF_t0 >= (TC_next + 0.5) / 6 } } do {
		[floor (TC_next / 6),TC_next mod 6] call TC_batch;
		TC_next = TC_next + 1;
	};
	private _ms = (diag_tickTime - _start) * 1000;
	TC_ms = TC_ms + _ms;
	TC_peak = TC_peak max _ms;
};

TC_start = {
	params ["_roster"];
	TC_men = +_roster;
	if (!isNil "TC_bodyPanel") then { call TC_panelStart; };
	if (!isNil "TC_settings") then { call TC_settings; TC_clocks = TC_men apply { [] }; };
	if (!isNil "TC_activityStart") then { call TC_activityStart; };
	TC_open = createHashMap;
	TC_moves = TC_men apply { ["unknown",[],[]] };
	TC_pending = TC_men apply { [-1] };
	TC_tracks = TC_men apply { createHashMapFromArray [["hold",[]]] };
	TC_incoming = TC_men apply { -999 };
	TC_seen = [-999,-999,-999,-999,-999,-999];
	TC_next = 0;
	TC_count = 0;
	TC_ms = 0;
	TC_peak = 0;
	TC_missed = 0;
	TC_unplaced = 0;
	TC_reopened = 0;
	TC_handlers = TC_men apply {
		_x addEventHandler ["Suppressed", {
			params ["_man","","_gun","_instigator"];
			private _who = _man getVariable ["BTF_uid",-1];
			private _source = [_gun,_instigator] select (!isNull _instigator);
			if (_who >= 0 && { _source getVariable ["BTF_isAtk",false] != (_man getVariable "BTF_isAtk") } && { !isNull _source }) then { TC_incoming set [_who,time]; };
		}]
	};
	// A scheduled cover CLOSE can yield between the header and the last chunk,
	// letting EachFrame notice the very same hold. Record the event atomically.
	TC_tap = ["bcombat_actionLine",{ isNil { _this call TC_line; }; }] call CBA_fnc_addEventHandler;
	TC_handler = addMissionEventHandler ["EachFrame",TC_frame];
	[bcombat_degradation_distance < 0 && { call bcombat_fnc_corner_allowed }, "unexpected detail or routine settings"] call BCT_assertTrue;
};

TC_stop = {
	removeMissionEventHandler ["EachFrame",TC_handler];
	if (!isNil "TC_bodyPanel") then { call TC_panelStop; };
	if (!isNil "TC_settings") then {
		call TC_settings;
		{ [_x,_forEachIndex] call TC_watch; } forEach TC_men;
	};
	if (!isNil "TC_activityStop") then { call TC_activityStop; };
	["bcombat_actionLine",TC_tap] call CBA_fnc_removeEventHandler;
	{ _x removeEventHandler ["Suppressed",TC_handlers select _forEachIndex]; } forEach TC_men;
	["done",TC_next,TC_count,TC_missed,TC_unplaced,TC_reopened,TC_ms,TC_peak,BTF_t0] call TC_log;
	[TC_next == 900 && { TC_missed == 0 },"incomplete observations"] call BCT_assertTrue;
};
