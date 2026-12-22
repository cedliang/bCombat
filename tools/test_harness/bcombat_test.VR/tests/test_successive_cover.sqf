// A real Halt trip after natural sight. Veto one replacement at launch,
// then let the same soldier cross to a low wall and take a new waypoint.
private _saved = [bcombat_degradation_distance,bcombat_allow_initiative,bcombat_position_limit,bcombat_position_memory];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
private _base = [2820,6630,0];
private _start = _base vectorAdd [0,-5.5,0];
private _u = [west,_start] call BCT_spawnUnit;
private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
private _grp = group _u;
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "PATH";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	[[_x,8] call BCT_waitUnitInit,"fence actor initialised"] call BCT_assertTrue;
} forEach [_u,_e];
_u setPosATL _start;
_u setDir 0;
_e setUnitPos "UP";
private _ready = [{
	([_grp] call bcombat_fnc_group_halt_state) select 0
		&& { ([_u, _u targetKnowledge _e, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
},12] call BCT_waitUntil;
[_ready,"personal sight before the fence"] call BCT_assertTrue;
private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
_wall setDir 0;
_wall setPosATL _base;
private _at = _base vectorAdd [0,-1.45,0];
private _point = ([_u,_e] call bcombat_fnc_get_threat_anchor) select 1;
private _cover = [_at,_wall,2,createHashMapFromArray [["threatASL",_point]]];
private _epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
_u enableAI "PATH";
[[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_initiative,[_cover,_e,"halt",_epoch]] call bcombat_fnc_task_set,
	"first cover task admitted"] call BCT_assertTrue;
private _settled = [{
	count ([_u] call bcombat_fnc_cover_hold) >= 9 && { !([_u] call bcombat_fnc_has_task) }
		&& { !([_u] call bcombat_fnc_cover_stop_pending) && { vectorMagnitude velocity _u < 0.5 } }
},10] call BCT_waitUntil;
[_settled,format ["first landing %1",[_u] call BCT_ownerEntries]] call BCT_assertTrue;
private _low = createVehicle ["Land_HBarrier_3_F",_base,[],0,"CAN_COLLIDE"];
_low setDir 0;
_low setPosATL (_base vectorAdd [5,-1,-0.23]);
private _episode = [_u,"episode",createHashMap] call bcombat_fnc_cover_field;
["limits" in _episode,"an actual landed task records the duty"] call BCT_assertTrue;
if (_settled && { "limits" in _episode }) then {
	private _hold = [_u] call bcombat_fnc_cover_hold;
	private _limits = +(_episode get "limits");
	private _area = +(_episode get "area");
	private _sent = false;
	isNil {
		_grp setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		bcombat_allow_initiative = true;
		_u setVariable ["bcombat_disposition",0.5];
		private _raw = _u targetKnowledge _e;
		private _reset = { _episode set ["next",0]; };
		private _ask = { call _reset; [_u,_e,true] call bcombat_fnc_initiative_try };
		[[_u,_e,_episode] call bcombat_fnc_position_permitted,format ["free STOP %1 %2 %3",currentCommand _u,_episode,_raw]] call BCT_assertTrue;
		[[_u,_e,_episode,(_area select 0) vectorAdd [(_area select 1) + 1,0,0]] call bcombat_fnc_position_permitted,"never walk the leash forward"] call BCT_assertFalse;
		private _options = [];
		[_u,_e,_point,3,_episode,_options] call bcombat_fnc_position_moves;
		[_options isNotEqualTo [],format ["actual low wall offers a pose %1 %2",_options,_point]] call BCT_assertTrue;
		{
			_u disableAI _x;
			[[_u,_e,_episode] call bcombat_fnc_position_permitted,"yield to " + _x] call BCT_assertFalse;
			_u enableAI _x;
		} forEach ["COVER","MOVE","PATH","FIREWEAPON","AUTOCOMBAT"];
		_u setUnitCombatMode "BLUE";
		[call _ask,"","hold fire"] call BCT_assertEqual;
		_u setUnitCombatMode "YELLOW";
		_u setVariable ["bcombat_suppression_level",30];
		[call _ask,"","recover before moving"] call BCT_assertEqual;
		_u setVariable ["bcombat_suppression_level",0];
		private _stale = +_raw;
		_stale set [2,time-31];
		[[_u,_stale] call bcombat_fnc_opening_age,-1,"no recycled sight"] call BCT_assertEqual;
		_episode set ["history", [[getPosATL _u,_base vectorAdd [4,-2.7,0],time]]];
		[call _ask,"","do not immediately return to a failed destination"] call BCT_assertEqual;
		bcombat_position_memory = false;
		private _answer = call _ask;
		[_answer,"position",format ["without memory the angle wins %1",_episode]] call BCT_assertEqual;
		if (_answer == "position") then {
			private _task = _u getVariable "bcombat_task";
			_u disableAI "COVER";
			[[_u,_task select 0,_task select 3,[]] call bcombat_fnc_cover_launch,"late lock vetoes issue"] call BCT_assertFalse;
			_u enableAI "COVER";
			[([_u] call bcombat_fnc_cover_hold) isEqualRef _hold && { [_u] call bcombat_fnc_cover_owns_stop },"refusal preserves original STOP"] call BCT_assertTrue;
			[_episode get "legs",0,"refusal spends no journey"] call BCT_assertEqual;
		};
		bcombat_position_memory = true;
		_episode set ["history",[]];
		_grp setCombatMode "RED";
		_u setUnitCombatMode "RED";
		// Test the guard from the real claim synchronously, before
		// the task can hand off or the next frame can change policy.
		BCT_transferLaunch = bcombat_fnc_cover_launch;
		_u setVariable ["BCT_checkTransfer",true];
		bcombat_fnc_cover_launch = {
			private _accepted = _this call BCT_transferLaunch;
			_this params ["_actor","","_args",["_claim",[]]];
			if (_accepted && { count _claim >= 6 } && { _actor getVariable ["BCT_checkTransfer",false] } && { _args select 2 == "position" }) then {
				private _guard = _claim select 5;
				private _probe = [_actor,_args select 1,(_args select 0) select 0,_guard];
				[_probe call bcombat_fnc_position_travel_intact,"claimed transfer can continue"] call BCT_assertTrue;
				private _savedHalt = bcombat_allow_halt_cover;
				bcombat_allow_halt_cover = false;
				[_probe call bcombat_fnc_position_travel_intact,"Halt disabled before handoff"] call BCT_assertFalse;
				bcombat_allow_halt_cover = _savedHalt;
				_probe set [3,[_guard select 0,+(_guard select 1),false,_guard select 3,false]];
				[_probe call bcombat_fnc_position_travel_intact,"a copied hold cannot authorise another leg"] call BCT_assertFalse;
				_actor setVariable ["BCT_checkTransfer",false];
			};
			_accepted
		};
		_sent = call _ask == "position";
		[_sent,format ["same angle in RED %1",_episode]] call BCT_assertTrue;
	};
	if (_sent) then {
		private _landed = [{
			(_episode get "legs") == 1 && { count ([_u] call bcombat_fnc_cover_hold) >= 9 && { !([_u] call bcombat_fnc_cover_moving) } }
		},10,0.05] call BCT_waitUntil;
		[_landed, format ["direct transfer %1 %2",[_u] call BCT_ownerEntries,_episode]] call BCT_assertTrue;
		[_u getVariable "BCT_checkTransfer","observed transfer guard at issue"] call BCT_assertFalse;
		if (_landed) then {
			private _now = [_u] call bcombat_fnc_cover_hold;
			[[_now select 3,_now select 4,_now select 5,_now select 7],_limits,"original time and gap"] call BCT_assertEqual;
			[_now select 0,_hold select 0,"same duty"] call BCT_assertEqual;
			[_episode get "area",_area,"same original circle"] call BCT_assertEqual;
			[[_u,"released"] call BCT_ownerEntries,[],"no hand-back between positions"] call BCT_assertEqual;
			[_u distance2D _at > 2.5,"physically left first wall"] call BCT_assertTrue;
		};
		private _wp = _grp addWaypoint [_base vectorAdd [0,-40,0],0];
		_wp setWaypointType "MOVE";
		_grp setCurrentWaypoint _wp;
		[[{ !([_u,"move"] call bcombat_fnc_owner_holds) },8] call BCT_waitUntil,"new route ends the hold"] call BCT_assertTrue;
		[[_u,"episode",[]] call bcombat_fnc_cover_field,[],"no authority after release"] call BCT_assertEqual;
	};
	bcombat_fnc_cover_launch = BCT_transferLaunch;
	BCT_transferLaunch = nil;
};
// A witnessed shared route is a separate, deterministic ownership control.
// Keep the review and the old reservation until a replacement actually takes over.
private _route = [west,[3120,6580,0]] call BCT_spawnUnit;
[[_route,8] call BCT_waitUnitInit,"route witness initialised"] call BCT_assertTrue;
isNil {
	private _group = group _route;
	private _objective = _group addWaypoint [[3120,6470,0],0];
	_objective setWaypointType "MOVE";
	_group setCurrentWaypoint _objective;
	private _wp = _group call bcombat_fnc_group_get_waypoint;
	private _duty = [_group,_route,objNull,true,currentWaypoint _group,count waypoints _group,_wp];
	private _here = getPosATL _route;
	private _there = _here vectorAdd [4,0,0];
	[_route,_here,"incoming fire"] call bcombat_fnc_cover_begin;
	[_route,objNull,_here,_wp select 0,true,_duty] call bcombat_fnc_cover_claim_move;
	[_route,_here,"STOP"] call bcombat_fnc_owner_move_order;
	[_route,time + 5,time + 15,5,_e] call bcombat_fnc_cover_hold_begin;
	[_route] call bcombat_fnc_cover_end_move;
	[_route,_here] call bcombat_fnc_cover_blacklist_add;
	private _review = [_route,"review",[]] call bcombat_fnc_cover_field;
	[_review isNotEqualTo [],"witnessed review available"] call BCT_assertTrue;
	private _next = [_there,_low,2,createHashMapFromArray [["threatASL",_point]]];
	private _ok = [_route,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_initiative,[_next,_e,"position"]] call bcombat_fnc_task_set;
	[_ok,"accept pending travel"] call BCT_assertTrue;
	if (_ok) then {
		[_route,_there,6,true] call bcombat_fnc_cover_blacklist_add;
		_route disableAI "PATH";
		private _task = _route getVariable "bcombat_task";
		[[_route,_task select 0,_task select 3,[]] call bcombat_fnc_cover_launch,"refuse before taking the claim"] call BCT_assertFalse;
		_route enableAI "PATH";
		[([_route,"review",[]] call bcombat_fnc_cover_field) isEqualRef _review,"same review after veto"] call BCT_assertTrue;
		[[_group,AGLToASL _here] call bcombat_fnc_cover_is_reserved,"retain first footprint"] call BCT_assertTrue;
		[[_group,AGLToASL _there] call bcombat_fnc_cover_is_reserved,"retire refused footprint"] call BCT_assertFalse;
	};
	[_route,_there,"position",-1,true] call bcombat_fnc_cover_begin;
	[_route,objNull,_there,_wp select 0,true] call bcombat_fnc_cover_claim_move;
	[[_route,"review",[]] call bcombat_fnc_cover_field,[],"taking movement spends the review"] call BCT_assertEqual;
	[[_route,"routeGroup",grpNull] call bcombat_fnc_cover_field,_group,"transfer keeps editable route"] call BCT_assertEqual;
	[_route,"move"] call bcombat_fnc_owner_release;
	[_route] call bcombat_fnc_cover_end_move;
};
// The priced crossing is a horizontal segment. Neither a ramp nor a
// short move should trigger the long outdoor path guard.
private _from = [3100,6600,0];
private _to = _from vectorAdd [30,0,2];
[[_from,_to,_from vectorAdd [15,5,12]] call bcombat_fnc_position_diverted,"within five metres in plan"] call BCT_assertFalse;
[[_from,_to,_from vectorAdd [15,8,0]] call bcombat_fnc_position_diverted,"sideways detour despite progress"] call BCT_assertTrue;
[[_from,_to,_from vectorAdd [-6,0,0]] call bcombat_fnc_position_diverted,"past the start of the crossing"] call BCT_assertTrue;
[[_from,_from vectorAdd [10,0,0],_from vectorAdd [5,8,0]] call bcombat_fnc_position_diverted,"leave short routes alone"] call BCT_assertFalse;

// Isolate body displacement from leader displacement. The second
// landing restores the first deadline without inventing a leader gap.
private _lead = [west,[3180,6570,0]] call BCT_spawnUnit;
private _man = (group _lead) createUnit ["B_Soldier_F",[3180,6565,0],[],0,"NONE"];
{ [[_x,8] call BCT_waitUnitInit,"gap actor initialised"] call BCT_assertTrue; } forEach [_lead,_man];
isNil {
	private _first = getPosATL _man;
	private _other = _first vectorAdd [20,0,0];
	[_man,_first,"incoming fire"] call bcombat_fnc_cover_begin;
	[_man,_lead,_first,[]] call bcombat_fnc_cover_claim_move;
	[_man,_first,"STOP"] call bcombat_fnc_owner_move_order;
	[_man,time + 2,time + 15,2,_e] call bcombat_fnc_cover_hold_begin;
	[_man] call bcombat_fnc_cover_end_move;
	private _before = [_man] call bcombat_fnc_cover_hold;
	private _duty = [_man,"episode",createHashMap] call bcombat_fnc_cover_field;
	["anchorAt" in _duty,"first landing records the stationary leader"] call BCT_assertTrue;
	if ("anchorAt" in _duty) then {
		[_man,_other,"position",-1,true] call bcombat_fnc_cover_begin;
		[_man,_lead,_other,[]] call bcombat_fnc_cover_claim_move;
		_man setPosATL _other;
		[_man,_other,"STOP"] call bcombat_fnc_owner_move_order;
		[_man,time + 8,time + 30,8,_e] call bcombat_fnc_cover_hold_begin;
		[_man] call bcombat_fnc_cover_end_move;
		private _after = [_man] call bcombat_fnc_cover_hold;
		[_after select 4,_before select 4,"step preserves original cap"] call BCT_assertEqual;
		[_after select 7,_man distance2D _lead,0.1,"walking away cannot count as the leader moving"] call BCT_assertNear;
		_lead setPosATL ((getPosATL _lead) vectorAdd [-10,0,0]);
		[(_man distance2D _lead) - (_after select 7) > 5,"real leader progress still counts"] call BCT_assertTrue;
	};
	[_man,"move"] call bcombat_fnc_owner_release;
};
[[_u,_e,_wall,_low,_route,_man,_lead]] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_position_limit = _saved select 2;
bcombat_position_memory = _saved select 3;
bcombat_player_positions_until = -1;
