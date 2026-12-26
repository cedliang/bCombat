// All clocks are mission time. Read-only: all arrays we edit belong to this mission.
QS_log = { diag_log text ("[QS] " + str _this); };
QS_flags = {
	if (!isNil "bcombat_halt_keep") then { ["keep",time,bcombat_halt_keep,bcombat_halt_memory] call QS_log; };
	if (!isNil "QS_quiet") then { ["look",time,bcombat_look_again,bcombat_look_memory,bcombat_look_corner] call QS_log; };
	["flags",time,bcombat_dev_body,bcombat_dev_cover,bcombat_halt_combat,bcombat_halt_hold_max,
		bcombat_halt_quiet_seconds,bcombat_memory_seconds,bcombat_initiative_memory_seconds,
		bcombat_degradation_distance,bcombat_allow_halt_cover,bcombat_allow_initiative] call QS_log;
};
QS_age = { if (_this < 0) then { -1 } else { time - _this } };

// First refusing clause of halt_renew, observed just BEFORE the review.
// No call to the live timer, shared cache, grenade clock or dispatcher.
QS_refusal = {
	params ["_u","_h"];
	private _epoch = [_u] call bcombat_fnc_cover_halt_epoch;
	if (_epoch < 0) exitWith { "ordinary hold" };
	if (!bcombat_halt_combat) exitWith { "off" };
	if !([_u] call bcombat_fnc_halt_combat_allowed) exitWith { "not allowed" };
	if (!local group _u) exitWith { "group remote" };
	private _block = [_u,true] call QS_halt_block;
	if (_block != "") exitWith { _block };
	if ((_h select 8) >= 0) exitWith { "waiting for cover" };
	if ((_h select 2) isNotEqualTo []) exitWith { "prior move" };
	if (([group _u] call QS_group_halt_state) isNotEqualTo [true,_epoch]) exitWith { "halt changed" };
	if !([_u,getPosATL _u] call bcombat_fnc_can_move_to_cover) exitWith { "movement forbidden" };
	if (_u == leader _u && { ((group _u call bcombat_fnc_group_get_waypoint) select 2) in ["MOVE","SAD","DESTROY"] }) exitWith { "march" };
	private _area = [_u,"hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo [] || { !(_u inArea _area) }) exitWith { "outside slot" };
	private _e = _h select 6;
	if !([_u,_e] call bcombat_fnc_search_source_allowed) then { _e = [_u] call bcombat_fnc_halt_enemy; };
	if (isNull _e) exitWith { "no enemy" };
	private _k = [_u,_e,_u targetKnowledge _e,time] call bcombat_fnc_halt_knowledge;
	([_u,_k,true] call bcombat_fnc_anchor_from_knowledge) params ["_known","_point"];
	if (!_known) exitWith { "no usable estimate" };
	if (_u distance2D _point < bcombat_halt_min_distance) exitWith { "too near" };
	if (_u distance2D _point > ([_u] call QS_weapon_max_range)) exitWith { "out of range" };
	if !(([_u,_point,_e] call bcombat_fnc_unit_in_cover) select 0) exitWith { "no close screen" };
	"eligible"
};

// Poll identities every frame. Also drain the small owner log, including
// trips that finish and are released within a single frame.
QS_follow = {
	params ["_u","_i"];
	private _state = QS_tracks select _i;
	private _log = _u getVariable ["bcombat_owner_log",[]];
	private _last = _state get "last";
	private _reason = "";
	private _started = "";
	private _origin = "here";
	if (count _log > 0 && { !((_log select -1) isEqualRef _last) }) then {
		private _index = _log findIf { _x isEqualRef _last };
		if (_index < 0 && { count _last > 0 }) then { ["lostLog",time,_i] call QS_log; };
		{
			_x params ["_at","_activity","_phase","_trigger","_command","_why"];
			if (_activity != "cover") then { continue };
			["owner",_at,_i,_phase,_trigger,_command,_why] call QS_log;
			switch (_phase) do {
				case "ended": { _reason = _why; };
				case "requested": { _state set ["trip",true]; };
				case "abandoned";
				case "arrived";
				case "released": {
					if (_phase == "released") then { _reason = _why; };
					_state set ["trip",false];
				};
				case "holding": {
					_origin = ["here","trip"] select (_state get "trip");
					_started = _trigger;
					_state set ["trip",false];
				};
			};
		} forEach (_log select [_index + 1]);
		_state set ["last",_log select -1];
	};
	private _h = [_u] call bcombat_fnc_cover_hold;
	private _holding = alive _u && { count _h >= 9 && { (_h select 3) >= 0 } };
	private _id = _state get "id";
	if (_id > 0 && { !_holding || { !((_state get "hold") isEqualRef _h) } }) then {
		if (_reason == "") then { _reason = ["death","superseded"] select alive _u; };
		["end",time,_id,_reason,_state get "refusal",_state get "check"] call QS_log;
		_state set ["id",0];
		_id = 0;
	};
	if (!_holding) exitWith {};
	if (_id == 0) then {
		QS_count = QS_count + 1;
		_id = QS_count;
		if (_started == "") then { _started = [_u,"trigger","unknown"] call bcombat_fnc_cover_field; _origin = "unseen"; };
		_state set ["hold",_h];
		_state set ["id",_id];
		_state set ["refusal",""];
		_state set ["check",-1];
		_state set ["cap",_h select 4];
		_state set ["kind",_started];
		_state set ["origin",_origin];
		private _point = [_u,"haltPoint",[]] call bcombat_fnc_cover_field;
		if (_point isEqualTo []) then { _point = (_u getVariable ["bcombat_cover_meta",[]]) param [4,[]]; };
		_state set ["point",+_point];
		["begin",time,_id,_i,_started,_origin,QS_red find (_h select 6),_h select 4,[_u] call bcombat_fnc_cover_halt_epoch,_u == leader _u] call QS_log;
	};
	if ((_state get "cap") != (_h select 4)) then {
		["cap",time,_id,_h select 4,[_u,"trigger",""] call bcombat_fnc_cover_field,QS_red find (_h select 6)] call QS_log;
		_state set ["cap",_h select 4];
		_state set ["refusal",""];
		_state set ["check",-1];
	};
	if (time + 0.15 >= (_h select 4)) then {
		private _why = [_u,_h] call QS_refusal;
		if (_why != _state get "refusal") then {
			["review",time,_id,_why,currentCommand _u,[_u,"retained",""] call bcombat_fnc_cover_field] call QS_log;
			_state set ["refusal",_why];
		};
		_state set ["check",time];
	};
};

// Last personal sight time corroborated by a line to the estimate
// and the man. Record possible sight independently of knowledge.
QS_eyes = {
	QS_looking = false;
	private _possible = false;
	private _standing = false;
	{
		private _u = _x;
		if (!alive _u || { lifeState _u == "INCAPACITATED" }) then { continue };
		private _i = _forEachIndex;
		{
			private _e = _x;
			if (!alive _e) then { continue };
			private _j = _forEachIndex;
			private _view = [_u,eyePos _u,_e] call QS_clear;
			if (_view) then { _possible = true; };
			if (QS_after >= 0 && { !_standing }) then {
				_standing = [_u,(getPosASL _u) vectorAdd [0,0,1.53],_e] call QS_clear;
			};
			if (!_view) then { continue };
			private _raw = _u targetKnowledge _e;
			private _seen = _raw select 2;
			if (!(_raw select 1) || { _seen <= 0 } || { time - _seen > 1 } || { _raw select 7 }) then { continue };
			if (([_u,"VIEW",_e] checkVisibility [eyePos _u,_raw select 6]) <= bcombat_visibility_threshold) then { continue };
			QS_looking = true;
			if (_seen > ((QS_last select _j) select 0)) then {
				QS_last set [_j,[_seen,+(_raw select 6)]];
				QS_young = QS_young max _seen;
				["sight",time,_i,_j,_seen,(_raw select 6) distance2D _e] call QS_log;
			};
		} forEach QS_red;
	} forEach QS_men;
	if (QS_possible != _possible || { QS_standing != _standing } || { QS_restart }) then {
		["line",time,_possible,_standing] call QS_log;
		QS_possible = _possible;
		QS_standing = _standing;
		QS_restart = false;
	};
};

// A panel for every attacker, followed even after a hold ends. Keep
// an absent or undated reading separate from a large reported error.
QS_knowledge = {
	params ["_u","_i","_sec","_target"];
	private _best = [];
	private _dist = 1e6;
	private _n = 0;
	{
		private _e = _x;
		private _j = _forEachIndex;
		private _raw = _u targetKnowledge _e;
		private _k = [_raw,time] call bcombat_fnc_knowledge_from_raw;
		_k params ["_known","_age","","_pos"];
		private _place = _known && { count _pos >= 3 && { _pos isNotEqualTo [0,0,0] } };
		([_u,_k,true] call bcombat_fnc_anchor_from_knowledge) params ["_ok","_point"];
		(QS_last select _j) params ["_at","_seen"];
		private _drift = if (_place && { _at >= 0 }) then { _pos distance2D _seen } else { -1 };
		if (_ok && { alive _e } && { !(_raw select 7) }) then {
			_n = _n + 1;
			if (_u distance2D _point < _dist) then { _best = _point; _dist = _u distance2D _point; };
		};
		if (_at >= 0 || { _j == _target } || { _known }) then {
			["tk",_sec,_i,_j,alive _e,_known,_place,_age,_raw select 5,_ok,_at call QS_age,_drift,
				(_raw select 2) call QS_age,_raw select 1,_raw select 7,if (_place) then { _pos distance2D _e } else { -1 }] call QS_log;
		};
	} forEach QS_red;
	[_best,_n]
};

QS_sample = {
	params ["_i","_sec"];
	private _u = QS_men select _i;
	private _state = QS_tracks select _i;
	if (!alive _u) exitWith { ["absent",_sec,_i] call QS_log; };
	private _id = _state get "id";
	private _h = [_u] call bcombat_fnc_cover_hold;
	private _e = _h param [6,objNull];
	private _target = QS_red find _e;
	private _onSpot = _id > 0 && { [_u] call bcombat_fnc_cover_at_hold };
	([_u,_i,_sec,_target] call QS_knowledge) params ["_point","_known"];
	private _basis = "estimate";
	if (_id > 0) then {
		private _held = [_u,"haltPoint",_state get "point"] call bcombat_fnc_cover_field;
		if (_held isNotEqualTo []) then { _basis = "held"; _point = _held; };
	};
	if (_point isEqualTo [] && { QS_young > 0 }) then {
		_point = (QS_last select (QS_last findIf { _x select 0 == QS_young })) select 1;
		_basis = "last";
	};
	if (_point isEqualTo []) then { _basis = "column"; _point = AGLToASL ((QS_config select 0) vectorAdd [0,0,1.5]); };
	private _screen = ([_u,_point,_e] call bcombat_fnc_unit_in_cover) select 0;
	private _eye = [_u,_point,1.05,_e,3] call bcombat_fnc_muzzle_probe_clear;
	private _prone = [_u,_point,0.38,_e,3] call bcombat_fnc_muzzle_probe_clear;
	private _view = ([_u,"VIEW",_e] checkVisibility [eyePos _u,_point]) > bcombat_visibility_threshold;
	private _memory = [0,0];
	if (bcombat_halt_combat && { _id > 0 }) then {
		_memory = [_u,_sec,_id,_onSpot] call QS_memories;
	};
	["man",_sec,_i,time,_id,[_u] call bcombat_fnc_cover_halt_epoch,_onSpot,_target,
		[_u] call bcombat_fnc_task_get_name,behaviour _u,currentCommand _u,stance _u,unitPos _u,
		vectorMagnitude velocity _u,_basis,_screen,_prone,_eye,_view,_known,QS_young call QS_age,
		QS_looking,_memory,_u getVariable ["bcombat_suppression_level",0],
		time - (_u getVariable ["bcombat_suppression_time",-1e6]),[_u,"retained",""] call bcombat_fnc_cover_field,
		[_u] call bcombat_fnc_corner_state] call QS_log;
};

// Lock the denominator immediately before the intervention. Track the
// original hold, the first cleared order and displacement independently.
QS_snapshot = {
	QS_restart = true;
	QS_nextEye = 0;
	{
		private _i = _forEachIndex;
		if (!alive _x) then { continue };
		private _state = QS_tracks select _i;
		private _id = _state get "id";
		_state set ["at",getPosATL _x];
		_state set ["original",_id];
		["snapshot",time,_i,_id,_x == leader _x,stance _x,currentCommand _x,vectorMagnitude velocity _x,
			behaviour _x,QS_young call QS_age,[_x,"retained",""] call bcombat_fnc_cover_field] call QS_log;
	} forEach QS_men;
};
QS_leave = {
	params ["_u","_i"];
	private _s = QS_tracks select _i;
	if (!("at" in _s) || { !alive _u }) exitWith {};
	private _dist = _u distance2D (_s get "at");
	private _speed = vectorMagnitude velocity _u;
	if (_dist >= 2 && { !("gone" in _s) }) then {
		_s set ["gone",time];
		["gone",time,_i,_dist,currentCommand _u] call QS_log;
	};
	if (_speed >= 0.5 && { !("moving" in _s) }) then {
		private _from = _s getOrDefault ["going",time,true];
		if (time - _from >= 0.5) then { _s set ["moving",_from]; ["moving",_from,_i] call QS_log; };
	};
	if (_speed < 0.5) then { _s deleteAt "going"; };
	if (time - QS_after >= 10 && { !("ten" in _s) }) then {
		_s set ["ten",true];
		["ten",time,_i,_s get "id",currentCommand _u,[_u] call bcombat_fnc_task_get_name,
			[_u,"retained",""] call bcombat_fnc_cover_field,_u getVariable ["bcombat_suppression_level",0],
			_dist,alive leader _u,[_u] call bcombat_fnc_corner_state] call QS_log;
	};
};

// Each look from a hold, over his cover or round its corner: what it was chosen on, and whether it showed him a man. Where the enemy
// it was about really is goes into the record alone.
QS_looks = {
	params ["_u","_i"];
	private _s = QS_tracks select _i;
	private _about = {
		params ["_e","_place"];
		private _j = QS_red find _e;
		[_j,_j >= 0 && { alive _e },if (_j < 0) then { -1 } else { _e distance2D _place }]
	};
	private _fire = _u getVariable ["bcombat_fire_state",QS_none];
	private _rise = _s getOrDefault ["rise",QS_none];
	if (!(_rise isEqualRef QS_none) && { !(_rise isEqualRef _fire) || { !alive _u } }) then {
		["riseEnd",time,_i,"sawAt" in _rise,QS_red find (_rise get "enemy")] call QS_log;
		_s set ["rise",QS_none];
	};
	if ("raisedAt" in _fire && { !(_rise isEqualRef _fire) } && { alive _u }) then {
		_s set ["rise",_fire];
		(_fire getOrDefault ["opening",[]]) params [["_pose",""],"",["_at",[0,0,0]],["_trigger",""],["_since",-1],["_share",-1]];
		(["rise",time,_i,_trigger,[-1,time - _since] select (_since >= 0),_share,_pose,_s get "id"]
			+ ([_fire get "enemy",_at] call _about)) call QS_log;
	};
	private _r = _u getVariable ["bcombat_corner",QS_none];
	private _step = _r getOrDefault ["state",""];
	private _out = _step in ["out","look","fire"] && { alive _u };
	private _lane = _s getOrDefault ["lane",QS_none];
	if (!(_lane isEqualRef QS_none) && { !_out || { !(_lane isEqualRef _r) } }) then {
		["laneEnd",time,_i,_lane getOrDefault ["kind",""],_lane getOrDefault ["backWhy",""],_lane get "rounds"] call QS_log;
		_s set ["lane",QS_none];
		_lane = QS_none;
	};
	if (_out && { _lane isEqualRef QS_none }) then {
		_s set ["lane",_r];
		private _cue = if (_r call bcombat_fnc_corner_is_watch) then { _r getOrDefault ["cue",[]] } else { [] };
		(["lane",time,_i,_r getOrDefault ["kind",""],if (_cue isEqualTo []) then { -1 } else { time - (_cue select 2) },_r get "method",_s get "id"]
			+ (if (_cue isEqualTo []) then { [-1,false,-1] } else { [_cue select 0,_cue select 1] call _about })) call QS_log;
	};
};

QS_none = createHashMap;
QS_frame = {
	private _t = diag_tickTime;
	{
		[_x,_forEachIndex] call QS_follow;
		if (!isNil "QS_quiet") then { [_x,_forEachIndex] call QS_looks; };
		if (QS_after >= 0 && { QS_config select 5 }) then { [_x,_forEachIndex] call QS_leave; };
	} forEach QS_men;
	if (time >= QS_nextEye) then {
		call QS_eyes;
		QS_nextEye = time + ([0.2,0.05] select (QS_after >= 0 && { !(QS_config select 5) }));
	};
	if (QS_lull >= 0) then {
		while { QS_next < 8 * QS_length && { time - QS_lull >= (QS_next + 0.5) / 8 } } do {
			private _sec = floor (QS_next / 8);
			private _i = QS_next mod 8;
			if (_i == 0) then {
				["second",_sec,time,QS_young call QS_age,QS_looking,QS_possible,
					{ alive _x } count QS_men,{ alive _x } count QS_red,QS_men find leader (QS_men select 0)] call QS_log;
			};
			[_i,_sec] call QS_sample;
			QS_next = QS_next + 1;
		};
	};
	private _ms = 1000 * (diag_tickTime - _t);
	QS_cost = QS_cost + _ms;
	QS_peak = QS_peak max _ms;
	QS_frames = QS_frames + 1;
};
QS_start = {
	params ["_guards","_attackers"];
	QS_men = +_guards;
	QS_red = +_attackers;
	QS_all = QS_men + QS_red;
	QS_zero = time;
	QS_wall = diag_tickTime;
	QS_young = -1;
	QS_looking = false;
	QS_possible = false;
	QS_standing = false;
	QS_restart = true;
	QS_lull = -1;
	QS_after = -1;
	QS_length = 0;
	QS_next = 0;
	QS_nextEye = 0;
	QS_cost = 0;
	QS_peak = 0;
	QS_frames = 0;
	QS_count = 0;
	QS_tracks = QS_men apply { createHashMapFromArray [["id",0],["last",[]],["trip",false]] };
	QS_last = QS_red apply { [-1,[]] };
	["start",time,worldName,productVersion select [2,3],QS_config] call QS_log;
	call QS_flags;
	{
		_x addEventHandler ["FiredMan",{
			params ["_u","_weapon"];
			if (_weapon == primaryWeapon _u) then { ["shot",time,QS_all find _u] call QS_log; };
		}];
		_x addEventHandler ["Killed",{
			private _u = _this select 0;
			private _i = QS_all find _u;
			["death",time,_i] call QS_log;
			if (_i < 8) then {
				["fatal",time,_i,stance _u,(QS_tracks select _i) get "id"] call QS_log;
			};
		}];
	} forEach QS_all;
	{
		_x addEventHandler ["Suppressed",{
			params ["_u","_dist","_shooter","_source","_projectile","_ammo"];
			if (_ammo == "") then { _ammo = typeOf _projectile; };
			if (toLower (getText (configFile >> "CfgAmmo" >> _ammo >> "simulation")) == "shotbullet"
				|| { _ammo isKindOf ["BulletCore",configFile >> "CfgAmmo"] }) then {
				["near",time,QS_men find _u,_dist,QS_all find ([_source,_shooter] select isNull _source)] call QS_log;
			};
		}];
		_x addEventHandler ["Hit",{
			private _u = _this select 0;
			["hit",time,QS_men find _u,stance _u,count ([_u] call bcombat_fnc_cover_hold) >= 9] call QS_log;
		}];
	} forEach QS_men;
	QS_handler = addMissionEventHandler ["EachFrame",QS_frame];
};
QS_finish = {
	removeMissionEventHandler ["EachFrame",QS_handler];
	call QS_flags;
	["done",time,QS_next,QS_count,QS_frames,QS_cost,QS_peak,diag_tickTime - QS_wall] call QS_log;
	[QS_next == 8*QS_length && { bcombat_dev_body && { bcombat_dev_cover } } && { bcombat_degradation_distance < 0 },
		"quiet clock or settings changed"] call BCT_assertTrue;
};
