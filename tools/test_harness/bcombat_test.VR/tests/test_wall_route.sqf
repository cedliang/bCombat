// Crossing a footprint in a reply, then three real requests with the
// original boxes. Repeat the first lane with surface clearance. The
// house sits 10 cm up as in the house wall test. In the area
// case the destination stays legal while the second bend goes out of bounds.
private _saved = [bcombat_dev_body, bcombat_route_bypass, bcombat_allow_driven_movement,
	bcombat_allow_steady_travel, bcombat_degradation_distance, bcombat_danger_max_distance,
	bcombat_allow_smoke_grenades, bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_hop_house_ends];
bcombat_dev_body = true;
bcombat_route_bypass = true;
bcombat_allow_driven_movement = true;
bcombat_allow_steady_travel = true;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _mid = [6625,7850,0];
private _enemy = [east, _mid vectorAdd [-5,-29,0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
[[_enemy,8] call BCT_waitUnitInit, "route threat ready"] call BCT_assertTrue;

{
	_x params ["_case", "_from", "_to", "_bends"];
	private _fence = _case == "fence";
	private _surface = _case == "free end";
	bcombat_hop_house_ends = _surface;
	private _at = _mid vectorAdd [0,0,[0.1,0] select _fence];
	private _object = createVehicle [["Land_i_House_Small_02_V1_F","Land_Net_Fence_8m_F"] select _fence,_at,[],0,"CAN_COLLIDE"];
	_object setDir 0;
	_object setPosATL _at;
	private _start = _mid vectorAdd _from;
	private _goal = _mid vectorAdd _to;
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir 0;
	_u allowDamage false;
	_u allowFleeing 0;
	(group _u) setCombatMode "BLUE";
	(group _u) setBehaviour "COMBAT";
	private _areaWP = [];
	if (_case == "area") then {
		_areaWP = (group _u) addWaypoint [_start,0];
		_areaWP setWaypointPosition [AGLToASL _start,-1];
		_areaWP setWaypointType "HOLD";
		_areaWP setWaypointCompletionRadius 30;
		(group _u) setCurrentWaypoint _areaWP;
	};
	[[_u,8] call BCT_waitUnitInit, _case + " ready"] call BCT_assertTrue;
	if (_case == "area") then {
		// Begin under an owned STOP. A new waypoint otherwise gives
		// him a MOVE during the first stride and the order wins first.
		isNil {
			[_u,_goal,"incoming fire"] call bcombat_fnc_cover_begin;
			[_u,_u,_start,[]] call bcombat_fnc_cover_claim_move;
			[_u,_start,"STOP"] call bcombat_fnc_owner_move_order;
		};
		[{ currentCommand _u == "STOP" && { vectorMagnitude velocity _u < 0.1 } },3,0.02] call BCT_waitUntil;
		[currentCommand _u,"STOP","stable order before the route"] call BCT_assertEqual;
	};
	_u reveal [_enemy,4];
	private _anchor = [_u,_enemy] call bcombat_fnc_get_threat_anchor;
	[_anchor select 0, _case + " threat known"] call BCT_assertTrue;
	private _point = _anchor select 1;
	private _fromASL = getPosASL _u;
	private _toASL = AGLToASL _goal;
	private _boxes = [_u,_mid,20] call bcombat_fnc_hop_boxes_collect;
	[[_u,_fromASL,_toASL,0.25,_boxes,true] call bcombat_fnc_hop_boxes_clear, _case + " obstructed chord"] call BCT_assertFalse;

	// A known bad pair of consecutive native points. Test the request
	// handler independently of which cells this run's planner picks.
	private _answered = createHashMap;
	private _answer = {
		private _agent = createVehicleLocal ["Land_HelipadEmpty_F", _mid, [], 0, "CAN_COLLIDE"];
		private _req = createHashMapFromArray [["pos", _goal], ["from", _fromASL], ["points", []],
			["boxes", _boxes], ["bypass", [_point,_enemy,[]]]];
		_agent setVariable ["bcombat_route_for", [_u,_req]];
		[_agent, [_start,_goal]] call bcombat_fnc_route_on_path;
		_answered = _req;
		_req get "points"
	};
	private _bad = [_fromASL,_toASL];
	private _way = call _answer;
	diag_log format ["[BCOMBAT_TEST] INFO route %1 box=%2 way=%3",_case,boundingBoxReal [_object,"Geometry"],_way];
	[count _way, 2 + _bends, _case + " checked bends"] call BCT_assertEqual;
	[_way select -1, _toASL, _case + " same destination"] call BCT_assertEqual;
	for "_i" from 1 to (count _way - 1) do {
		[[_u,_way select (_i-1),_way select _i,0.4,_boxes,true] call bcombat_fnc_hop_boxes_clear,
			_case + " clear leg"] call BCT_assertTrue;
	};
	if (_case == "area") then {
		private _wp = _areaWP;
		private _hop = createHashMap;
		isNil {
			private _ask = { [_u,_goal,[_point,_enemy,[]]] call bcombat_fnc_route_request };
			_answered set ["at",time];
			_answered set ["planner",objNull];
			_u setVariable ["bcombat_route",_answered];
			[(call _ask) isEqualRef _answered,"reuse while the bends fit"] call BCT_assertTrue;
			private _plan = [_u,_goal,"",-1,true,false,_answered] call bcombat_fnc_hop_probe;
			[_plan get "why","","the original route is runnable"] call BCT_assertEqual;
			_wp setWaypointCompletionRadius 11.5;
			[[_u,_goal] call bcombat_fnc_can_move_to_cover,"the goal still fits"] call BCT_assertTrue;
			[[_u,ASLToAGL (_way select 2)] call bcombat_fnc_can_move_to_cover,"the second bend is outside"] call BCT_assertFalse;
			private _replacement = call _ask;
			[_replacement isEqualRef _answered,"discard cached bends after the area shrinks"] call BCT_assertFalse;
			deleteVehicle (_replacement get "planner");
			_u setVariable ["bcombat_route",nil];
			// An answer already taken by the task must be refused before
			// launch can claim the order, even on a retry from a walk.
			private _asked = false;
			private _onStart = [{ _asked = true; false },[]];
			[_u,_plan,[],_goal,[],_onStart] call bcombat_fnc_hop_start;
			[_asked,"reject the old route before the launch callback"] call BCT_assertFalse;
			_wp setWaypointCompletionRadius 30;
			_hop = [_u,_plan] call bcombat_fnc_hop_start;
		};
		["start" in _hop,format ["wide area admits the run %1",_hop get "result"]] call BCT_assertTrue;
		if ("start" in _hop) then {
			private _moving = [{ _u distance2D _start > 0.5 },3,0.01] call BCT_waitUntil;
			[_moving && { (_hop get "leg") == 0 },"moving towards the first bend"] call BCT_assertTrue;
			_wp setWaypointCompletionRadius 11.5;
			[{ (_hop get "result") != "" },2,0.02] call BCT_waitUntil;
			[_hop get "result","outside waypoint","brake for a bend that left the area"] call BCT_assertEqual;
			[_u checkAIFeature "MOVE","the brake gives movement back"] call BCT_assertTrue;
			[_u] call bcombat_fnc_hop_stop;
		};
		[_u] call bcombat_fnc_cover_end_move;
		[_u,"move"] call bcombat_fnc_owner_release;
		[[_u,_object]] call BCT_cleanup;
		continue
	};
	private _startMove = {
		private _meta = createHashMapFromArray [["class","hard"],["height","full"],["threatASL",_point]];
		private _args = [[_goal, _object, 2, _meta], _enemy, "incoming fire"];
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, _args] call bcombat_fnc_task_set
	};
	if (_case == "two") then {
		isNil {
			bcombat_dev_body = false;
			[call _answer, _bad, "off keeps the native answer"] call BCT_assertEqual;
			bcombat_dev_body = true;
			bcombat_route_bypass = false;
			[call _answer, _bad, "comparison keeps the native answer"] call BCT_assertEqual;
			bcombat_route_bypass = true;
			{
				_u disableAI _x;
				[call _answer, _bad, _x + " lock prevents repair"] call BCT_assertEqual;
				[call _startMove, _x + " prevents travel"] call BCT_assertFalse;
				_u enableAI _x;
			} forEach ["PATH","MOVE"];
			private _led = bcombat_fnc_is_player_led;
			private _permitted = bcombat_allow_player_group_cover;
			bcombat_fnc_is_player_led = { true };
			bcombat_allow_player_group_cover = false;
			[call _answer, _bad, "player group refused"] call BCT_assertEqual;
			[call _startMove, "leave the player group alone"] call BCT_assertFalse;
			bcombat_allow_player_group_cover = _permitted;
			bcombat_fnc_is_player_led = _led;
			private _small = [_mid,6.5,6.5,0,false];
			[[_u,_bad,_boxes,[_point,_enemy,_small]] call bcombat_fnc_route_bypass, [], "no bend outside his slot"] call BCT_assertEqual;
		};
		private _wp = (group _u) addWaypoint [_start, 0];
		_wp setWaypointType "HOLD";
		_wp setWaypointCompletionRadius 2;
		(group _u) setCurrentWaypoint _wp;
		[call _startMove, "the mission orders him to hold his ground"] call BCT_assertFalse;
		deleteWaypoint _wp;
		private _block = [west, _goal] call BCT_spawnUnit;
		_block disableAI "PATH";
		_block setPosATL _goal;
		[call _answer, _bad, "a man on the spot rules it out"] call BCT_assertEqual;
		[[_block]] call BCT_cleanup;
		private _other = [west, _mid vectorAdd [5,-12,0]] call BCT_spawnUnit;
		[[_other,8] call BCT_waitUnitInit, "stop fixture ready"] call BCT_assertTrue;
		doStop _other;
		[{ currentCommand _other == "STOP" }, 2, 0.05] call BCT_waitUntil;
		private _pos = getPosASL _other;
		[_other, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal,_object,2,createHashMap],_enemy,"incoming fire"]] call bcombat_fnc_task_set;
		sleep 0.4;
		[currentCommand _other == "STOP" && { getPosASL _other distance2D _pos < 0.1 } && { isNil { _other getVariable "bcombat_route" } },
			"the mission's stop stands"] call BCT_assertTrue;
		[[_other]] call BCT_cleanup;
	};
	private _atOrder = time;
	[call _startMove, _case + " cover accepted"] call BCT_assertTrue;
	private _crossed = false;
	private _last = getPosASL _u;
	private _route = [];
	private _ran = false;
	private _end = [{
		private _hop = _u getVariable ["bcombat_hop",createHashMap];
		if ("start" in _hop) then { _ran = true; };
		if ("route" in _hop) then { _route = _hop get "route"; };
		private _cur = getPosASL _u;
		if (_surface) then {
			// A short bend can now pass inside the box. Test against
			// the independent surfaces through the full trip instead.
			if (_last distance2D _cur > 0.001) then {
				{
					private _z = [0,0,_x];
					private _a = _last vectorAdd _z;
					private _b = _cur vectorAdd _z;
					{
						private _lod = _x;
						if ([[_a,_b],[_b,_a]] findIf {
							(lineIntersectsSurfaces (_x + [_u,objNull,true,4,_lod,"NONE"])) findIf { _object in (_x select [2,2]) } >= 0
						} >= 0) then { _crossed = true; };
					} forEach ["GEOM","FIRE","VIEW"];
				} forEach [0.3,0.8,1.3,1.7];
			};
		} else {
			if !([_u,_last,_cur,0,_boxes,true] call bcombat_fnc_hop_boxes_clear) then { _crossed = true; };
		};
		_last = _cur;
		([_u,"arrived"] call BCT_ownerLastEntry) isNotEqualTo [] || { ([_u,"holding"] call BCT_ownerLastEntry) isNotEqualTo [] }
	}, 14, 0.03] call BCT_waitUntil;
	diag_log format ["[BCOMBAT_TEST] INFO route %1 seconds=%2 route=%3 left=%4 log=%5",_case,time - _atOrder,_route,_u distance2D _goal,[_u] call BCT_ownerEntries];
	[_end && { _u distance2D _goal <= 2.3 }, _case + " arrives in the lee"] call BCT_assertTrue;
	if (_surface) then {
		[_ran,"a free end still gets driven travel"] call BCT_assertTrue;
	} else {
		[_route isNotEqualTo [], _case + " driven along a route"] call BCT_assertTrue;
	};
	if (!_fence && { !_surface }) then {
		// The probe refreshes the first point to his feet at launch.
		[(_route select [1]) isEqualTo (_way select [1]), _case + " follows the checked way round the house"] call BCT_assertTrue;
	};
	[_crossed, _case + " no passage through the obstacle"] call BCT_assertFalse;
	[[_u,_object]] call BCT_cleanup;
} forEach [
	["one",[-9,-3,0],[-2,5,0],1],
	["two",[-2,-6,0],[-2,5,0],2],
	["fence",[-1,-11,0],[-1,2,0],1],
	["free end",[-9,-3,0],[-2,5,0],1],
	["area",[-2,-6,0],[-2,5,0],2]
];

[[_enemy]] call BCT_cleanup;
_saved params ["_dev","_enabled","_drive","_steady","_detail","_danger","_smoke","_halt","_initiative","_ends"];
bcombat_hop_house_ends = _ends;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _halt;
bcombat_allow_smoke_grenades = _smoke;
bcombat_danger_max_distance = _danger;
bcombat_degradation_distance = _detail;
bcombat_allow_steady_travel = _steady;
bcombat_allow_driven_movement = _drive;
bcombat_route_bypass = _enabled;
bcombat_dev_body = _dev;
