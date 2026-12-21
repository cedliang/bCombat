// One independent routed fight per live row, twelve vs three (+ three in damage). Limit this comparison to
// one role at a time. The mission override can veto a grant, never add one.
// Separate three-lane controls supply a duty and cap, never a firing task.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["member_route", 145, 1, false, false],
	["leader_route", 145, 1, true, false],
	["member_damage", 145, 1, false, true],
	["leader_damage", 145, 1, true, true],
	["member_recovery", 35, 3, false, false],
	["leader_recovery", 35, 3, true, false],
	["member_opening", 35, 3, false, false],
	["leader_opening", 35, 3, true, false]
];
private _saved = [bcombat_degradation_distance,bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
BCB_R_live = false;
BCB_R_add = {
	params ["_s","_key",["_d",1]];
	_s set [_key, (_s getOrDefault [_key,0]) + _d];
};
BCB_R_review = missionNamespace getVariable ["bcombat_fnc_cover_reassess",{}];
private _candidate = !isNil "bcombat_fnc_cover_reassess";
if (_candidate) then {
	bcombat_fnc_cover_reassess = {
		_this params ["_u","_h","","_r"];
		if (isNil { _u getVariable "BCB_R_data" }) exitWith { _this call BCB_R_review };
		if ((_u == leader _u) != BCB_R_leader) exitWith { ["resume","other role"] };
		if (!BCB_R_live) exitWith { _this call BCB_R_review };
		private _s = _u getVariable "BCB_R_data";
		private _t = diag_tickTime;
		private _answer = _this call BCB_R_review;
		private _dt = 1000*(diag_tickTime - _t);
		private _new = _r select 1 == "";
		if (BCB_R_control && { _new }) then {
			private _e = (_u getVariable "BCB_R_opponents") select 0;
			private _raw = _u targetKnowledge _e;
			private _point = ([_u,_e] call bcombat_fnc_get_threat_anchor) select 1;
			private _height = (bcombat_stance_heights get ([_u] call bcombat_fnc_stance_get)) select 0;
			diag_log format ["[aperture] %1",[_u getVariable "BCB_R_index",_raw,_point,canFire _u,assignedTarget _u,
				[_u,"VIEW",_e] checkVisibility [eyePos _u,_point],
				[_u,_point,_height,_e,bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear,
				[_u,_point,false,_e] call bcombat_fnc_is_lof_clear,stance _u,
				[_u,_e,_point] call bcombat_fnc_torso_screen_hits]];
		};
		[_s,"checks"] call BCB_R_add;
		[_s,"costMs",_dt] call BCB_R_add;
		if (_new) then {
			[_s,"offers"] call BCB_R_add;
			if (_answer select 1 == "scored") then { [_s,"scored"] call BCB_R_add; };
			if (_answer select 0 != "resume") then {
				[_s,["recover","fight"] select (_answer select 0 == "screened opening")] call BCB_R_add;
			};
		};
		diag_log format ["[expiry] %1", [BCB_R_name,time-BCB_R_start,_u getVariable "BCB_R_index",_new,_answer,
			_u getVariable ["bcombat_suppression_level",0],time-(_h select 4),getPosATL _u,[_u] call bcombat_fnc_task_get_name,_dt]];
		_answer
	};
};
BCB_R_log = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	_this call BCB_R_log;
	_this params ["_u","_activity","_phase","","_why"];
	if (!BCB_R_live || { _activity != "cover" || { isNil { _u getVariable "BCB_R_data" } } }) exitWith {};
	private _s = _u getVariable "BCB_R_data";
	private _h = [_u] call bcombat_fnc_cover_hold;
	if (_phase == "holding") then {
		[_s,"holds"] call BCB_R_add;
		if ((_u == leader _u) == BCB_R_leader && { ([_u,"review",[]] call bcombat_fnc_cover_field) isNotEqualTo [] }) then {
			[_s,"tracked"] call BCB_R_add;
		};
	};
	if (_phase == "released" && { (_h param [3,-1]) >= 0 }) then {
		if (_why == "max hold reached" && { (_u == leader _u) == BCB_R_leader }) then { [_s,"caps"] call BCB_R_add; };
		_u setVariable ["BCB_R_release",[time,getPosATL _u,false]];
		if (BCB_R_control && { !("release" in _s) }) then { _s set ["release",time-BCB_R_start]; };
	};
};
BCB_R_claim = bcombat_fnc_cover_claim_move;
bcombat_fnc_cover_claim_move = {
	private _u = _this select 0;
	if (BCB_R_live && { !isNil { _u getVariable "BCB_R_data" } }) then {
		private _s = _u getVariable "BCB_R_data";
		[_s,"trips"] call BCB_R_add;
		private _from = _u getVariable ["BCB_R_release",[]];
		if (_from isNotEqualTo [] && { _from select 2 && { time - (_from select 0) < 20 } }) then {
			[_s,"again"] call BCB_R_add;
		};
		_u setVariable ["BCB_R_release",nil];
	};
	_this call BCB_R_claim
};
// Observer-only truth. An open bearing has three clear rays. A screen
// requires three first impacts on placed walls from the same opponent.
BCB_R_view = {
	params ["_u","_e"];
	private _mask = 0;
	private _open = true;
	private _eye = eyePos _e;
	{
		private _body = _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"]);
		private _hits = lineIntersectsSurfaces [_eye,_body,_u,_e,true,1,"FIRE","GEOM"];
		if (_hits isNotEqualTo []) then {
			_open = false;
			if (((_hits select 0) select [2,2]) findIf { _x in BCB_R_walls } >= 0) then { _mask = _mask + 1 };
		};
	} forEach ["pelvis","spine2","spine3"];
	[_open,_mask == 3]
};
BCB_R_watch = {
	params ["_u"];
	_u addEventHandler ["FiredMan",{
		params ["_u","_w","","","","","_p"];
		if (!BCB_R_live || { _w != primaryWeapon _u || { isNull _p } }) exitWith {};
		private _s = _u getVariable "BCB_R_data";
		if (isNil "_s") exitWith { _p setVariable ["BCB_R_enemy",true] };
		[_s,"shots"] call BCB_R_add;
		_u setVariable ["BCB_R_fired",true];
		private _screen = (_u getVariable "BCB_R_opponents") select { alive _x && { ([_u,_x] call BCB_R_view) select 1 } };
		private _extra = (([_u,"review",[]] call bcombat_fnc_cover_field) param [1,""]) != "";
		_p setVariable ["BCB_R_round",[_s,_screen,_extra]];
		if (_extra) then { [_s,"extraShots"] call BCB_R_add };
	}];
	_u addEventHandler ["HitPart",{
		if (!BCB_R_live) exitWith {};
		(_this select 0) params ["_victim","_source","_p"];
		private _round = _p getVariable ["BCB_R_round",[]];
		if (_round isNotEqualTo [] && { _victim in (_source getVariable ["BCB_R_opponents",[]]) }) then {
			_round params ["_s","_screen","_extra"];
			_p setVariable ["BCB_R_round",nil];
			[_s,"links"] call BCB_R_add;
			_source setVariable ["BCB_R_linked",true];
			if (_victim in _screen) then {
				[_s,"screenLinks"] call BCB_R_add;
				if (_extra) then { [_s,"extraLinks"] call BCB_R_add; };
			};
		};
		private _s = _victim getVariable "BCB_R_data";
		if (!isNil "_s" && { _p getVariable ["BCB_R_enemy",false] } && { _source in (_victim getVariable "BCB_R_opponents") }) then {
			_p setVariable ["BCB_R_enemy",nil];
			[_s,"hits"] call BCB_R_add;
		};
	}];
};
BCB_R_sample = {
	params ["_u","_dt","_elapsed"];
	private _s = _u getVariable "BCB_R_data";
	private _open = false;
	private _all = true;
	private _joint = false;
	private _saw = false;
	private _opponents = (_u getVariable "BCB_R_opponents") select { alive _x };
	if (_opponents isEqualTo []) exitWith {};
	{
		([_u,_x] call BCB_R_view) params ["_clear","_wall"];
		if (_clear) then { _open = true };
		if (!_wall) then { _all = false };
		private _raw = _u targetKnowledge _x;
		if (([_u,_raw,time] call bcombat_fnc_sight_fix) isNotEqualTo [] && { (_raw select 6) distance2D _x <= 2 }
			&& { ([_u,"VIEW",_x] checkVisibility [eyePos _u,eyePos _x]) > 0.5 || { ([_u,"VIEW",_x] checkVisibility [eyePos _u,aimPos _x]) > 0.5 } }) then {
			_saw = true;
			if (_wall) then { _joint = true };
		};
	} forEach _opponents;
	[_s,"observed",_dt] call BCB_R_add;
	if (_open) then {
		[_s,"open",_dt] call BCB_R_add;
		if (_elapsed < 10) then { [_s,"earlyOpen",_dt] call BCB_R_add; };
		if (_u == leader _u) then { [_s,"leaderOpen",_dt] call BCB_R_add; };
	};
	if ([_u,_opponents select 0] call BCB_isExposed) then { [_s,"chest",_dt] call BCB_R_add; };
	if (_all) then { [_s,"screen",_dt] call BCB_R_add; };
	if (_joint) then { [_s,"joint",_dt] call BCB_R_add; };
	if (_saw) then { [_s,"sight",_dt] call BCB_R_add; };
	private _level = _u getVariable ["bcombat_suppression_level",0];
	private _drop = ((_u getVariable ["BCB_R_level",_level]) - _level) max 0;
	if (_all) then { [_s,"recovered",_drop] call BCB_R_add; };
	if ((([_u,"review",[]] call bcombat_fnc_cover_field) param [1,""]) != "") then {
		[_s,"extra",_dt] call BCB_R_add;
		if (_all) then { [_s,"extraDrop",_drop] call BCB_R_add; };
		if (_joint) then { [_s,"extraJoint",_dt] call BCB_R_add; };
	};
	_u setVariable ["BCB_R_level",_level];
	private _from = _u getVariable ["BCB_R_release",[]];
	if (_from isNotEqualTo [] && { _u distance2D (_from select 1) > 3 }) then { _from set [2,true] };
	if (BCB_R_control) then {
		if (_elapsed >= 10 && { !("level10" in _s) }) then { _s set ["level10",_level] };
		if (!("cross" in _s) && { _u distance2D (_u getVariable "BCB_R_startPos") > 3 }) then {
			_s set ["cross",_elapsed];
			_s set ["crossLevel",_level];
		};
	};
};
{
	_x params ["_name","_window","_n","_leader","_damage"];
	if !([_name] call BCB_runScenario) then { continue };
	BCB_R_name = _name;
	BCB_R_leader = _leader;
	BCB_R_control = _n > 1;
	private _opening = (_name find "opening") >= 0;
	bcombat_allow_halt_cover = !BCB_R_control;
	BCB_R_walls = [];
	private _lanes = [];
	private _men = [];
	private _row = _forEachIndex;
	call BCB_beginIsolationCheck;
	for "_id" from 0 to (_n - 1) do {
		private _s = createHashMap;
		private _g = createGroup [west,true];
		private _base = if (BCB_R_control) then { [830 + 3100*_id,1000 + 750*(_row - 4),0] } else { [4020,3950 + 600*_row,0] };
		private _north = _base vectorAdd [0,510,0];
		private _blue = [];
		private _red = [];
		private _goal = _base vectorAdd [-400,55,0];
		private _private = _base vectorAdd [300,-55,0];
		if (BCB_R_control) then {
			if (!_leader) then {
				private _ldr = _g createUnit ["B_Soldier_F",_base vectorAdd [18,-1,0],[],0,"CAN_COLLIDE"];
				_ldr disableAI "PATH";
				_ldr disableAI "FIREWEAPON";
			};
			private _dx = 2.83;
			private _p = _base vectorAdd ([[0,-2.84,0],[_dx,-6.35,0]] select _opening);
			private _u = _g createUnit ["B_Soldier_F",_p,[],0,"CAN_COLLIDE"];
			_u setPosATL _p;
			_u setUnitPos "MIDDLE";
			_u setDir 0;
			private _wp = _g addWaypoint [_north,0];
			_wp setWaypointType "MOVE";
			_g setCurrentWaypoint _wp;
			doStop _u;
			_g setBehaviour "COMBAT";
			_g setCombatMode "BLUE";
			_blue pushBack _u;
			private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
			_e setUnitPos "UP";
			_e setDir 180;
			_e disableAI "PATH";
			(group _e) setCombatMode "BLUE";
			_red pushBack _e;
		} else {
			// Same offsets as the earlier routed departure probe. Use lowered barriers
			// and release one moving flank in the damage-enabled encounters.
			{
				_x params ["_dx","_dy",["_type","Land_Stone_8m_F"],["_z",0]];
				if (_damage && { _type == "Land_HBarrier_3_F" }) then { _z = [-0.38,-0.46,-0.16,-0.23] select (_forEachIndex - 4) };
				private _p = _base vectorAdd [_dx,_dy,_z];
				private _w = createVehicle [_type,_p,[],0,"CAN_COLLIDE"];
				_w setDir 0;
				_w setPosATL _p;
				BCB_R_walls pushBack _w;
			} forEach [[-11,6],[13,3],[10,35],[-10,50],[-20,-14,"Land_HBarrier_3_F",0.06],[20,-14,"Land_HBarrier_3_F",0.06],
				[-5,-1,"Land_HBarrier_3_F",0.06],[7.8,-1,"Land_HBarrier_3_F",0.06],[-29,-5,"Land_CncWall4_F"],[29,-5,"Land_CncWall4_F"]];
			{
				private _u = _g createUnit ["B_Soldier_F",_base vectorAdd [_x select 0,_x select 1,0],[],0,"NONE"];
				_u setDir 0;
				_blue pushBack _u;
			} forEach [[0,0],[5,-5],[-5,-5],[10,-10],[-10,-10],[15,-15],[-15,-15],[20,-20],[-20,-20],[25,-25],[-25,-25],[30,-30]];
			_g setBehaviour "AWARE";
			_g setCombatMode "YELLOW";
			{
				private _e = [east,_base vectorAdd [_x,120,0]] call BCT_spawnUnit;
				_e setDir 180;
				_e disableAI "PATH";
				(group _e) setBehaviour "COMBAT";
				(group _e) setCombatMode "YELLOW";
				_red pushBack _e;
			} forEach [-26,0,26];
		};
		{
			_x allowDamage _damage;
			_x allowFleeing 0;
			[_x,_id] call BCB_watchTrialUnit;
			[_x] call BCB_R_watch;
			_men pushBack _x;
		} forEach (units _g + _red);
		{
			_x setVariable ["BCB_R_index",_forEachIndex + 12*_id];
			_x setVariable ["BCB_R_data",_s];
			_x setVariable ["BCB_R_opponents",_red];
			_x setVariable ["BCB_R_startPos",getPosATL _x];
		} forEach _blue;
		_lanes pushBack [_s,_g,_blue,_red,_base,_north,_goal,_private];
	};
	{ [[_x,8] call BCT_waitUnitInit,"expiry fixture local initialisation"] call BCT_assertTrue } forEach _men;
	if (BCB_R_control) then {
		[{
			_lanes findIf {
				private _u = _x select 2 select 0;
				private _e = _x select 3 select 0;
				currentCommand _u != "STOP" || { stance _u != "CROUCH" || { ([_u,_u targetKnowledge _e,time] call bcombat_fnc_sight_fix) isEqualTo [] } }
			} < 0
		},8] call BCT_waitUntil;
	};
	isNil {
		BCB_R_start = time;
		{
			_x params ["_s","_g","_blue","_red","_base","_north"];
			if (!BCB_R_control) then {
				(_g addWaypoint [_north,0]) setWaypointType "MOVE";
				continue
			};
			private _u = _blue select 0;
			private _e = _red select 0;
			private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL _base;
			BCB_R_walls pushBack _wall;
			_s set ["acquired",parseNumber (([_u,_u targetKnowledge _e,time] call bcombat_fnc_sight_fix) isNotEqualTo [])];
			_s set ["screenStart",parseNumber (([_u,_e] call BCB_R_view) select 1)];
			// Supply only the history that ordinary launch would have saved.
			private _anchor = [leader _u,objNull] select _leader;
			private _prior = [[],_north] select _leader;
			private _at = getPosATL _u;
			private _duty = [_g,leader _u,_anchor,_leader,currentWaypoint _g,count waypoints _g,_g call bcombat_fnc_group_get_waypoint];
			[_u,_at,"incoming fire"] call bcombat_fnc_cover_begin;
			[_u,_anchor,_at,_prior,_leader,_duty] call bcombat_fnc_cover_claim_move;
			[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
			[_u,time,time + 0.35,5,_e] call bcombat_fnc_cover_hold_begin;
			[_u] call bcombat_fnc_cover_end_move;
		} forEach _lanes;
	};
	if (BCB_R_control) then { waitUntil { time - BCB_R_start >= 0.35 } };
	isNil {
		BCB_R_start = time;
		BCB_R_live = true;
		if (BCB_R_control) then {
			{
				_x params ["_s","_g","_blue","_red"];
				private _u = _blue select 0;
				_g setCombatMode "YELLOW";
				_u setUnitCombatMode "YELLOW";
				_u setUnitPos "AUTO";
				_u setVariable ["bcombat_suppression_time",time];
				[_u,[65,10] select _opening,time+2,time+4,time+35] call bcombat_fnc_suppression_accumulate;
				_u setVariable ["BCB_R_level",_u getVariable ["bcombat_suppression_level",0]];
				_s set ["settled",parseNumber (currentCommand _u == "STOP" && { [_u] call bcombat_fnc_cover_owns_stop })];
				[_u] call bcombat_fnc_task_rejoin;
			} forEach _lanes;
		};
	};
	private _last = 0;
	private _elapsed = 0;
	private _recipient = objNull;
	private _turn = objNull;
	private _flank = false;
	private _ordered = false;
	private _edited = false;
	private _gone = false;
	while { _elapsed < _window } do {
		sleep 0.2;
		_elapsed = time-BCB_R_start;
		private _dt = (_elapsed min _window) - _last;
		_last = _elapsed;
		_men call BCB_sampleTrialTargets;
		{
			_x params ["_s","_g","_blue","_red","_base","_north","_goal","_private"];
			if (!BCB_R_control && { !_ordered && { _elapsed > 100 } }) then { _dt = _dt - (_elapsed - 100) };
			if (BCB_R_control || { !_ordered }) then {
				{ if (alive _x) then { [_x,_dt,_elapsed] call BCB_R_sample; } } forEach _blue;
			};
			if (BCB_R_control) then { continue };
			if (_damage && { !_flank && { _elapsed >= 38 } }) then {
				// One fresh opposing wave. Earlier damage pilots could run
				// out of live opponents before the first follower cap.
				_flank = true;
				{
					private _v = [east,_base vectorAdd [_x,145,0]] call BCT_spawnUnit;
					_v allowFleeing 0;
					_v setDir 180;
					(group _v) setBehaviour "COMBAT";
					(group _v) setCombatMode "YELLOW";
					if (_forEachIndex == 0) then {
						_v doMove (_base vectorAdd [-68,60,0]);
						_s set ["flankOrder",1];
					} else { _v disableAI "PATH" };
					[_v,0] call BCB_watchTrialUnit;
					[_v] call BCB_R_watch;
					_men pushBack _v;
					_red pushBack _v;
				} forEach [-26,0,26];
				{ _x setVariable ["BCB_R_opponents",_red] } forEach _blue;
			};
			if (!_ordered && { _elapsed >= 100 }) then {
				_ordered = true;
				_s set ["blueDeaths",{ !alive _x } count _blue];
				_s set ["redDeaths",{ !alive _x } count _red];
				_s set ["shooters",{ _x getVariable ["BCB_R_fired",false] } count _blue];
				_s set ["contributors",{ _x getVariable ["BCB_R_linked",false] } count _blue];
				_s set ["flankMoved",parseNumber (_flank && { (_red select 3) distance2D (_base vectorAdd [-26,145,0]) > 3 })];
				{
					if (!alive _x) then { continue };
					[_s,"gain",((_x getVariable "BCB_R_startPos") distance2D _north) - (_x distance2D _north)] call BCB_R_add;
					[_s,"gap",_x distance2D leader _x] call BCB_R_add;
					if (_x == leader _x) then { _s set ["leaderGain",((_x getVariable "BCB_R_startPos") distance2D _north) - (_x distance2D _north)] };
				} forEach _blue;
				BCB_R_live = false;
				private _eligible = _blue select { alive _x && { _x != leader _x } };
				private _held = _eligible select { [_x] call bcombat_fnc_cover_owns_stop };
				_recipient = (_held + _eligible) param [0,objNull];
				if (!isNull _recipient) then {
					_s set ["ordered",1]; _s set ["private",1];
					_s set ["heldOrder",parseNumber (_held isNotEqualTo [])];
					_s set ["privateDist",_recipient distance2D _private];
					_recipient doMove _private;
				};
			};
			if (!_edited && { _elapsed >= 110 }) then {
				_edited = true;
				_turn = leader _g;
				if (alive _turn && { currentWaypoint _g < count waypoints _g }) then {
					_s set ["turn",1];
					_s set ["turnDist",_turn distance2D _goal];
					[_g,currentWaypoint _g] setWaypointPosition [_goal,0];
				};
			};
			if (!_gone && { _elapsed >= 116 }) then {
				_gone = true;
				{ deleteVehicle _x } forEach _red;
			};
			{
				_x params ["_u","_point","_key"];
				if (!alive _u || { !(_key in _s) }) then { continue };
				private _plan = expectedDestination _u;
				_s set [_key+"Plan",parseNumber ((_plan select 1) in ["LEADER PLANNED","LEADER DIRECT"] && { (_plan select 0) distance2D _point < 0.1 })];
				_s set [_key+"Gain",(_s get (_key+"Dist")) - (_u distance2D _point)];
			} forEach [[_recipient,_private,"private"],[_turn,_goal,"turn"]];
		} forEach _lanes;
	};
	BCB_R_live = false;
	{
		_x params ["_s","_g","_blue","_red","_base","_north"];
		_s set ["stops",{ alive _x && { currentCommand _x == "STOP" } } count _blue];
		if (BCB_R_control) then {
			private _u = _blue select 0;
			_s set ["finalLevel",_u getVariable ["bcombat_suppression_level",0]];
			_s set ["gain",((_u getVariable "BCB_R_startPos") distance2D _north) - (_u distance2D _north)];
		} else {
			_s set ["privateAlive",parseNumber (alive _recipient)];
			_s set ["turnAlive",parseNumber (alive _turn)];
			if (!alive _recipient) then { _s deleteAt "privatePlan"; _s deleteAt "privateGain" };
			if (!alive _turn) then { _s deleteAt "turnPlan"; _s deleteAt "turnGain" };
		};
		private _keys = ["caps","holds","tracked","offers","scored","checks","costMs","recover","fight","extra","extraDrop","extraJoint","extraLinks","extraShots",
			"trips","again","open","earlyOpen","leaderOpen","chest","screen","observed","joint","sight","recovered","shots","links","screenLinks","hits","gain","stops"];
		if (!BCB_R_control) then { _keys append ["blueDeaths","redDeaths","flankOrder","flankMoved","shooters","contributors","gap","heldOrder","ordered","turn","privateAlive","turnAlive"] };
		private _pairs = _keys apply { [_x,(_s getOrDefault [_x,0]) toFixed 3] };
		private _maybe = [["privatePlan","privateGain","turnPlan","turnGain","leaderGain"],["level10","release","finalLevel","acquired","settled","screenStart","cross","crossLevel"]] select BCB_R_control;
		{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]] } forEach _maybe;
		[_name,_forEachIndex,_pairs] call BCB_emit;
	} forEach _lanes;
	[_name] call BCB_endIsolationCheck;
	[_men + BCB_R_walls] call BCT_cleanup;
} forEach _scenarios;
if (_candidate) then { bcombat_fnc_cover_reassess = BCB_R_review };
bcombat_fnc_cover_claim_move = BCB_R_claim;
bcombat_fnc_owner_log = BCB_R_log;
bcombat_degradation_distance = _saved select 0;
bcombat_player_positions_until = -1;
bcombat_allow_halt_cover = _saved select 1;
{ missionNamespace setVariable [_x,nil] } forEach ["BCB_R_name","BCB_R_leader","BCB_R_control","BCB_R_live","BCB_R_walls","BCB_R_start",
	"BCB_R_review","BCB_R_claim","BCB_R_log","BCB_R_add","BCB_R_view","BCB_R_watch","BCB_R_sample"];
