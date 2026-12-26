// The dry probe and the live sweep beside raised Altis houses. Inspect
// the actual position through the last braking stride, independently of
// the game's route or choice of stance.
private _saved = [bcombat_dev_body,bcombat_hop_house_ends,bcombat_allow_driven_movement,
	bcombat_allow_steady_travel,bcombat_degradation_distance,bcombat_allow_halt_cover,bcombat_allow_initiative,
	bcombat_hop_stride_check];
bcombat_hop_stride_check = true;
bcombat_dev_body = true;
bcombat_hop_house_ends = true;
bcombat_allow_driven_movement = true;
bcombat_allow_steady_travel = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _home = [5600,7850,0];
private _small = "Land_i_House_Small_02_V1_F";
private _big = "Land_i_House_Big_01_V1_F";
private _shop = "Land_i_Shop_02_V1_F";
private _put = {
	params ["_type","_at"];
	private _h = createVehicle [_type,_at,[],0,"CAN_COLLIDE"];
	_h setVectorDir [0,1,0];
	_h setPosATL _at;
	_h
};
private _man = {
	params ["_start","_goal"];
	private _u = [west,_start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setVectorDir (vectorNormalized (_goal vectorDiff _start));
	_u allowFleeing 0;
	(group _u) setCombatMode "BLUE";
	[[_u,8] call BCT_waitUnitInit, "house run ready"] call BCT_assertTrue;
	_u
};
// At every change of position test the swept centre and the occupied
// width at his feet, chest and head. Neither the probe nor its box
// exceptions are involved. Include reverse rays for back-facing walls.
private _sample = {
	params ["_r"];
	_r params ["_u","_objects","_last","_n","_contacts","_distance"];
	private _foot = getPosASL _u;
	if (_foot distance2D _last < 0.001) exitWith {};
	(_r select 6) pushBack _foot;
	_r set [2,_foot];
	_r set [3,_n+1];
	_r set [5,_distance + (_foot distance2D _last)];
	private _lines = [[_last,_foot]];
	{ _lines pushBack [_foot vectorDiff _x,_foot vectorAdd _x]; } forEach [[0.25,0,0],[0,0.25,0]];
	{
		_x params ["_a","_b"];
		{
			private _z = [0,0,_x];
			private _p = _a vectorAdd _z;
			private _q = _b vectorAdd _z;
			{
				private _lod = _x;
				{
					private _hits = lineIntersectsSurfaces (_x + [_u,objNull,true,4,_lod,"NONE"]);
					if (_hits findIf { (_x select 2) in _objects || { (_x select 3) in _objects } } >= 0) then {
						_contacts pushBackUnique [_n,_lod,_foot];
					};
				} forEach [[_p,_q],[_q,_p]];
			} forEach ["GEOM","FIRE","VIEW"];
		} forEach [0.30,0.8,1.3,1.7];
	} forEach _lines;
};

{
	_x params ["_name","_type","_from","_to","_mode"];
	private _at = _home vectorAdd [0,0,0.1];
	private _house = [_type,_at] call _put;
	private _objects = [_house];
	private _start = _home vectorAdd _from;
	private _goal = _home vectorAdd _to;
	if (_name == "past steps") then { _objects pushBack ([_type,_at vectorAdd [0,10,0]] call _put); };
	if (_name == "next") then {
		private _second = [_type,_at vectorAdd [-16,0,0]] call _put;
		_second setVectorDir [0,-1,0];
		_objects pushBack _second;
	};
	if (_name == "door") then { _house animate ["Door_1_rot",1,true]; };
	private _turn = _mode == "turn";
	private _upright = _turn || { _mode == "straight" };
	private _via = _home vectorAdd [-8,8,0];
	private _u = [_start,[_goal,_via] select _turn] call _man;
	private _probe = { [_u,_goal,"crouch",-1,false] call bcombat_fnc_hop_probe };
	private _boxes = [_u,_home,23] call bcombat_fnc_hop_boxes_collect;
	private _dry = call _probe;
	private _against = _mode == "brake";
	private _cover = _mode == "task";
	private _order = {
		[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_goal,_objects select -1,2,createHashMap],objNull,"incoming fire"]] call bcombat_fnc_task_set
	};
	if (_name == "along") then {
		{
			_u disableAI _x;
			[call _order,_x + " prevents the cover move"] call BCT_assertFalse;
			_u enableAI _x;
		} forEach ["PATH","MOVE"];
		isNil {
			private _led = bcombat_fnc_is_player_led;
			private _permission = bcombat_allow_player_group_cover;
			bcombat_fnc_is_player_led = { true };
			bcombat_allow_player_group_cover = false;
			[call _order,"no player permission"] call BCT_assertFalse;
			bcombat_allow_player_group_cover = _permission;
			bcombat_fnc_is_player_led = _led;
		};
		[[_u,AGLToASL (_home vectorAdd [-4.92,-3.1,0]),AGLToASL _goal,0.4,_boxes,true] call bcombat_fnc_hop_boxes_clear,
			"the low doorstep in FIRE and VIEW still blocks a start"] call BCT_assertFalse;
		private _mid = (_goal vectorAdd _start) vectorMultiply 0.5;
		private _other = [west,_mid] call BCT_spawnUnit;
		_other disableAI "PATH";
		_other setPosATL _mid;
		[(call _probe) get "why","man in the way","a man still blocks the lane"] call BCT_assertEqual;
		[[_other]] call BCT_cleanup;
		private _wall = ["Land_CncWall4_F",_mid] call _put;
		[(call _probe) get "why" != "","a thin wall still blocks the lane"] call BCT_assertTrue;
		[[_wall]] call BCT_cleanup;
		// The observed 3.58 m/s diagonal runs into a fence that
		// the new heading clears. Use the measured velocity as an
		// input to the guard, never as a change to the soldier.
		private _fence = ["Land_Net_Fence_8m_F",_start vectorAdd [4.7,2.1,0]] call _put;
		private _thin = ([_u,_start,10] call bcombat_fnc_hop_boxes_collect) select { _x select 0 == _fence };
		private _end = AGLToASL (_start vectorAdd [0,8,0]);
		[count _thin,1,"the fence has a footprint"] call BCT_assertEqual;
		[[_u,getPosASL _u,_end,0.4,_thin,true] call bcombat_fnc_hop_boxes_clear,"new heading misses the fence"] call BCT_assertTrue;
		[[_u,_end,_thin,[0,3.58,0]] call bcombat_fnc_hop_stride_clear,"aligned stride clears the fence"] call BCT_assertTrue;
		[[_u,_end,_thin,[1.79,3.1,0]] call bcombat_fnc_hop_stride_clear,"carried stride hits the fence"] call BCT_assertFalse;
		// The measured turn into the wire, rotated to an incoming
		// bearing of zero. Only the fixture supplies a velocity.
		_fence setVectorDir [1,0,0];
		_fence setPosATL (_start vectorAdd [0.69,0,0]);
		private _v = [0,3.93191,0];
		[[_u,_end,_thin,_v] call bcombat_fnc_hop_stride_clear,"carried line clears parallel fence"] call BCT_assertTrue;
		[[_u,_v,33.969,_end,0.85,_thin] call bcombat_fnc_hop_turn_clear,"new facing enters wire"] call BCT_assertFalse;
		[[_u,_v,-33.969,_end,0.85,_thin] call bcombat_fnc_hop_turn_clear,"away from wire"] call BCT_assertTrue;
		private _east = AGLToASL (_start vectorAdd [8,0,0]);
		[[_u,_v,5,_end,0.85,_thin] call bcombat_fnc_hop_turn_clear,"near alignment keeps the narrow sweep"] call BCT_assertTrue;
		[[_u,_v,5,_east,0.85,_thin] call bcombat_fnc_hop_turn_clear,"bend includes the next turn"] call BCT_assertFalse;
		// Exercise the real steering gate without running a man into wire.
		isNil {
			private _check = bcombat_fnc_hop_turn_clear;
			bcombat_fnc_hop_turn_clear = {
				private _args = +_this;
				_args set [1,_v];
				_args call _check
			};
			{
				_x params ["_dev","_ends","_stride"];
				bcombat_dev_body = _dev;
				bcombat_hop_house_ends = _ends;
				bcombat_hop_stride_check = _stride;
				_u setVectorDir [0,1,0];
				private _h = createHashMapFromArray [["animAt",time],["runAt",time],["stepAt",time],["stepTime",0.2],
					["moveOff",0],["path",[_east]],["leg",0],["slide",0.85],["boxes",_thin],["nextCheck",time+1]];
				[_u,_h,_east,8,false,time] call bcombat_fnc_hop_steer;
				private _brake = _dev && _stride;
				[_h getOrDefault ["turnBlocked",false],_brake,"only the active turn guard vetoes"] call BCT_assertEqual;
				[(_h get "nextCheck") == time,_brake,"blocked turn wakes the watch now"] call BCT_assertEqual;
				[getDir _u,[34,0] select _brake,0.1,"unsafe facing withheld before the command"] call BCT_assertNear;
			} forEach [[false,true,true],[true,true,false],[true,false,true],[true,true,true]];
			bcombat_fnc_hop_turn_clear = _check;
		};
		[[_fence]] call BCT_cleanup;
	};
	if (_against) then {
		[_dry get "why" != "",_name + " refuses the unsafe destination"] call BCT_assertTrue;
		{
			[[_u,getPosASL _u,AGLToASL _goal,_x,_boxes,true] call bcombat_fnc_hop_boxes_clear,
				_name + " unsafe with either width"] call BCT_assertFalse;
		} forEach [0.25,0.4];
		// A house is moved into the way only after he has set off.
		// It is in the original box collection. No position of the
		// soldier is set during the test.
		_house setPosATL (_at vectorAdd [4,0,0]);
		sleep 0.1;
	};
	if (!_against && !_upright) then {
		isNil {
			bcombat_dev_body = false;
			[(call _probe) get "why" != "",_name + " original box with dev off"] call BCT_assertTrue;
			bcombat_dev_body = true;
			bcombat_hop_house_ends = false;
			[(call _probe) get "why" != "",_name + " original box in comparison arm"] call BCT_assertTrue;
			bcombat_hop_house_ends = true;
		};
	};
	private _track = [_u,_objects,getPosASL _u,0,[],0,[]];
	private _handler = [_sample,0,_track] call CBA_fnc_addPerFrameHandler;
	private _began = time;
	private _done = false;
	private _method = "";
	if (_cover) then {
		[call _order,_name + " accepted"] call BCT_assertTrue;
		_done = [{
			if ([_u] call bcombat_fnc_hop_active) then { _method = "driven"; };
			([_u,"arrived"] call BCT_ownerLastEntry) isNotEqualTo []
		},11,0.03] call BCT_waitUntil;
		[_method == "driven",_name + " uses a hop"] call BCT_assertTrue;
	} else {
		private _request = createHashMap;
		if (_turn) then {
			private _points = [getPosASL _u,AGLToASL _via,AGLToASL _goal];
			for "_i" from 1 to 2 do {
				[[_u,_points select (_i-1),_points select _i,_boxes] call bcombat_fnc_route_lane_clear,
					"clear leg around the house"] call BCT_assertTrue;
			};
			_request = createHashMapFromArray [["points",_points],["boxes",_boxes]];
		};
		private _plan = [_u,_goal,["crouch","upright"] select _upright,-1,true,false,_request] call bcombat_fnc_hop_probe;
		private _hop = [_u,_plan] call bcombat_fnc_hop_start;
		["start" in _hop,_name + " launched"] call BCT_assertTrue;
		if (_against) then {
			[{ _u distance2D _start > 0.4 || { _hop get "result" != "" } },3,0.01] call BCT_waitUntil;
			_house setPosATL _at;
		};
		_done = [{ _hop get "result" != "" },[7,12] select _turn,0.01] call BCT_waitUntil;
		_method = _hop get "result";
		[_method,["arrived","blocked"] select _against,_name + " live check"] call BCT_assertEqual;
	};
	[_handler] call CBA_fnc_removePerFrameHandler;
	[_track] call _sample;
	diag_log format ["[BCOMBAT_TEST] INFO clearance %1 dry=%2 end=%3 seconds=%4 travelled=%5 left=%6 samples=%7 contacts=%8 log=%9",
		_name,_dry get "why",_method,time-_began,_track select 5,_u distance2D _goal,_track select 3,
		(_track select 4) select [0,2],[_u] call BCT_ownerEntries];
	if (!_done || { (_track select 4) isNotEqualTo [] }) then {
		diag_log format ["[BCOMBAT_TEST] INFO clearance trace %1 %2",_name,(_track select 6) select [(_track select 3) - (15 min (_track select 3))]];
	};
	// The unplaced threat in this fixture gives the cover task its
	// ordinary 2 m arrival, including after a hand-back.
	[_done && { (_track select 3) > 1 } && { _against || { _u distance2D _goal <= ([1.2,2] select _cover) } },_name + " ran and settled"] call BCT_assertTrue;
	[_track select 4 isEqualTo [],_name + " no body contact or passage"] call BCT_assertTrue;
	[_u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" },_name + " movement restored"] call BCT_assertTrue;
	[[_u] + _objects] call BCT_cleanup;
} forEach [
	["along",_small,[-4.92,-0.55,0],[-4.92,3.1,0],"task"],
	["same",_small,[-4.92,-0.5,0],[-1,-4.64,0],"task"],
	["next",_small,[-4.92,0,0],[-11.08,0,0],"task"],
	["past steps",_small,[-4.92,1,0],[-4.92,10,0],"task"],
	["recess",_shop,[-12,3.75,0],[-6.96,3.75,0],"task"],
	["past porch",_big,[-5.8,-8.7,0],[-5.8,-2.1,0],"run"],
	["square",_small,[-10,-0.5,0],[-3.6,-0.5,0],"brake"],
	["shallow",_small,[-6,-5.5,0],[-3.6,2.7,0],"brake"],
	["corner",_small,[-9,-7,0],[-3.65,-3.2,0],"brake"],
	["door",_small,[-10,-2.12,0],[-3,-2.12,0],"brake"],
	["post",_big,[-10,-4.9,0],[-4.1,-4.9,0],"brake"],
	["window",_small,[-10,1,0],[-3.55,1,0],"brake"],
	["inset",_shop,[-12,3.75,0],[-5.8,3.75,0],"brake"],
	["house turn",_small,[-8,-6,0],[4,8,0],"turn"],
	["straight stop","Land_CncWall4_F",[0,-9,0],[0,-1.3,0],"straight"]
];
_saved params ["_dev","_enabled","_drive","_steady","_detail","_halt","_initiative","_stride"];
bcombat_hop_stride_check = _stride;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _halt;
bcombat_degradation_distance = _detail;
bcombat_allow_steady_travel = _steady;
bcombat_allow_driven_movement = _drive;
bcombat_hop_house_ends = _enabled;
bcombat_dev_body = _dev;
