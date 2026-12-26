// A settled hold right of centre, reached synthetically after a personal
// sighting. The benchmark owns ordinary approach and timing coverage.
params ["_hc"];
private _saved = [bcombat_degradation_distance,bcombat_allow_initiative,bcombat_allow_halt_cover,bcombat_corner_routine,bcombat_blind_compare];
// The ordinary openings by themselves: a holder who fights from the corner, or weighs waiting, would do that instead.
bcombat_corner_routine = false;
bcombat_blind_compare = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
private _cases = ["complete","stop","move","lock","reaction","preLock","preMove","incoming","route","ordered"];
if (_hc > 0) then { _cases = ["transfer"]; };
private _lanes = [];
private _all = [];
private _goal = { _this vectorAdd [0,-20,0] };
private _moved = {
	params ["_u","_base"];
	_u distance2D (_base call _goal) < 14
};
{
	private _base = [1060 + 2890 * (_forEachIndex mod 3),1050 + 2890 * floor (_forEachIndex / 3),0];
	// test_hc_locality's single lane used to stand where test_edge_response fights its first lane. The engine keeps
	// state tied to a place after a fight there, and the lane then sometimes never saw its contact
	// (docs/research/suite_reliability.md). It stands in the north-west corner, which no other test uses.
	if (_hc > 0) then { _base = [250,7650,0]; };
	// The grid is full, and off the map rays go through walls.
	if (_x == "ordered") then { _base = [7375,4340,0]; };
	private _pos = _base vectorAdd [1.39,-2.45,0];
	private _u = [west,_pos] call BCT_spawnUnit;
	private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
	{
		_x allowDamage false;
		_x allowFleeing 0;
		// The held soldier has a live path before an ordinary move. A
		// simultaneous fixture unlock and transfer is a different test.
		if (_x != _u || { _hc < 0 }) then { _x disableAI "PATH"; };
		_x disableAI "AUTOCOMBAT";
		(group _x) setBehaviour "COMBAT";
		(group _x) setCombatMode "BLUE";
	} forEach [_u,_e];
	_u setPosATL _pos;
	_u setDir 0;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance","Middle"];
	_e setUnitPos "UP";
	_e setDir 180;
	if (_x == "ordered") then { isNil {
		// A waypoint he was given in a fight, and has behind him: a walk to the edge is only for a squad without one. The record of
		// an order lasts until a look finds it done, and under bCombat's own STOP every order but a moveTo counts as standing.
		private _grp = group _u;
		_grp setSpeedMode "LIMITED"; // a soldier free to stop for his shots
		[_u] call bcombat_fnc_order_note;
		private _wp = _grp addWaypoint [_base vectorAdd [-25,0,0],0];
		_grp setCurrentWaypoint _wp;
		[([_u] call bcombat_fnc_order_check) select 0,"waypoint","ordered: the waypoint is an order"] call BCT_assertEqual;
		deleteWaypoint _wp;
	}; };
	doStop _u;
	[group _u] call bcombat_fnc_group_halt_state;
	_lanes pushBack [_u,_e,_base,_x];
	_all append [_u,_e];
} forEach _cases;
{ [[_x,8] call BCT_waitUnitInit,"edge participant initialised"] call BCT_assertTrue; } forEach _all;
private _ready = [{
	_lanes findIf {
		_x params ["_u","_e"];
		currentCommand _u != "STOP" || { animationState _u != "amovpknlmstpsraswrfldnon" }
			|| { !(([group _u] call bcombat_fnc_group_halt_state) select 0) }
			|| { ([_u,_u targetKnowledge _e] call bcombat_fnc_opening_age) < 0 }
	} < 0
},14] call BCT_waitUntil;
// Name the lanes that missed it, and what they missed: the order, the pose, the halt or the sighting.
private _missing = if (_ready) then { [] } else {
	_lanes apply {
		_x params ["_u","_e","","_case"];
		[_case,currentCommand _u,animationState _u,([group _u] call bcombat_fnc_group_halt_state) select 0,([_u,_u targetKnowledge _e] call bcombat_fnc_opening_age) toFixed 1]
	}
};
[_ready,format ["stationary actors personally acquired their contacts (lane/command/pose/halted/sighting age: %1)",_missing]] call BCT_assertTrue;
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["","_quiet"];
isNil {
	bcombat_allow_halt_cover = true;
	bcombat_allow_initiative = true;
	{
		_x params ["_u","_e","_base","_case"];
		private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_all pushBack _wall;
		private _grp = group _u;
		private _epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
		private _at = getPosATL _u;
		[_u,_at,"halt",_epoch] call bcombat_fnc_cover_begin;
		[_u,_u,_at,[]] call bcombat_fnc_cover_claim_move;
		[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
		[_u] call bcombat_fnc_cover_end_move;
		[_u,time + 4,time + 60,4,_e] call bcombat_fnc_cover_hold_begin;
		[_u,_at,30] call bcombat_fnc_cover_blacklist_add;
		_x pushBack ([_u] call bcombat_fnc_cover_hold);
		_x pushBack (time + 60);
		_x pushBack _at;
		_x pushBack _wall;
	} forEach _lanes;
};
// Let native aiming settle behind the new obstruction before testing
// the launch gap. A genuine shot here must cancel a pending walk.
sleep 3;
isNil {
	{
		_x params ["_u","_e","_base","_case","_hold"];
		private _grp = group _u;
		_grp setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		if (_hc < 0) then { _u enableAI "PATH"; };
		[_u] call _quiet;
		private _try = { [_u,_e,true] call bcombat_fnc_initiative_try };
		if (_case == "complete") then {
			_u setVariable ["bcombat_suppression_level",25];
			[call _try,"","recover when pressure outweighs the opening"] call BCT_assertEqual;
			_u setVariable ["bcombat_suppression_level",0];
			_u setVariable ["bcombat_fire_time",time];
			[call _try,"","respect the initiative clock"] call BCT_assertEqual;
			[_u] call _quiet;
			_u disableAI "PATH";
			[call _try,"","PATH lock vetoes a walk"] call BCT_assertEqual;
			_u enableAI "PATH";
			_u disableAI "COVER";
			[call _try,"","COVER lock vetoes a walk"] call BCT_assertEqual;
			_u enableAI "COVER";
			_u setVariable ["BIS_fnc_moduleRemoteControl_owner",_e];
			[call _try,"","remote control vetoes a walk"] call BCT_assertEqual;
			_u setVariable ["BIS_fnc_moduleRemoteControl_owner",nil];
			_hold set [2,_base call _goal];
			[call _try,"","honour an underlying assignment"] call BCT_assertEqual;
			_hold set [2,[]];
			_hold set [4,time + 1];
			[call _try,"","no walk at the cap"] call BCT_assertEqual;
			_hold set [4,_x select 5];
			private _point = ([_u,_e] call bcombat_fnc_get_threat_anchor) select 1;
			private _raw = _u targetKnowledge _e;
			_raw set [2,time - 20];
			[[_u,_e,_raw,_point,0,0.5,0] call bcombat_fnc_initiative_opening,"","old sight cannot buy a walk"] call BCT_assertEqual;
			private _reserved = (getPosATL _u) vectorAdd [1.8,0,0];
			[_grp,_reserved,4] call bcombat_fnc_cover_blacklist_add;
			[call _try,"","another reservation protects the edge"] call BCT_assertEqual;
			_grp setVariable ["bcombat_cover_blacklist",([_grp] call bcombat_fnc_cover_blacklist_purge) select { _x select 2 == _u }];
			[isNil { _u getVariable "bcombat_initiative" },"no backoff from declined probes"] call BCT_assertTrue;
		};
		// The last look of a fire task before the lull.
		if (_case == "ordered") then { [[_u] call bcombat_fnc_order_check,["",true],"ordered: the order stands before the walk"] call BCT_assertEqual; };
		private _result = call _try;
		[_result,"shift",format ["%1 admission %2",_case,[_u targetKnowledge _e,animationState _u,unitPos _u,expectedDestination _u,_hold,[_u,_e] call bcombat_fnc_may_raise_in_cover]]] call BCT_assertEqual;
		[count ([_grp] call bcombat_fnc_cover_blacklist_purge),2,"keep both footprints while pending"] call BCT_assertEqual;
		if (_case == "preLock") then { _u disableAI "MOVE"; };
		if (_case == "preMove") then { _u doMove (_base call _goal); };
	} forEach _lanes;
};
private _issued = [{
	_lanes findIf {
		_x params ["_u","","","_case"];
		!(_case in ["preLock","preMove"]) && { !([_u,"edge",false] call bcombat_fnc_cover_field) }
	} < 0
},2,0.02] call BCT_waitUntil;
[_issued,"ordinary peek task issued the authorised walks"] call BCT_assertTrue;
{
	_x params ["_u","_e","_base","_case"];
	switch (_case) do {
		case "move": { _u doMove (_base call _goal); };
		case "stop": { doStop _u; };
		case "incoming": { _u setVariable ["bcombat_suppression_time",time]; };
		case "lock": { _u disableAI "PATH"; };
		case "ordered": {
			// He walks to the end only while the enemy stays out of sight.
			private _screen = createVehicle ["Land_CncWall4_F",_base vectorAdd [0,71,0],[],0,"CAN_COLLIDE"];
			_screen setPosATL (_base vectorAdd [0,71,0]);
			_all pushBack _screen;
			_x pushBack _screen;
		};
		case "route": {
			private _wp = (group _u) addWaypoint [_base vectorAdd [-25,0,0],0];
			_wp setWaypointType "MOVE";
			(group _u) setCurrentWaypoint _wp;
			_wp setWaypointPosition [_base call _goal,0];
		};
		case "reaction": {
			[[_u,"bcombat_fnc_task_fire",bcombat_task_prio_return_fire,[_e,1]] call bcombat_fnc_task_set,"return fire can preempt the walk"] call BCT_assertTrue;
		};
	};
} forEach _lanes;
if (_hc > 0) then {
	(_lanes select 0) params ["_u","_e","_base"];
	private _grp = group _u;

	// Transfer while the commanded walk is physically under way.
	private _start = (_lanes select 0) select 6;
	// About one time in fifty Arma takes the order and does not set off before the mod gives the walk up at 4 s. Without a stride
	// there is nothing to transfer, so let that walk end and have him decide again.
	private _walking = false;
	for "_try" from 1 to 3 do {
		if (_try > 1) then {
			diag_log format ["[edge stride] walk %1 did not start: task=%2 speed=%3 owner=%4",_try - 1,[_u] call bcombat_fnc_task_get_name,speed _u,[_u] call BCT_ownerEntries];
			[{ !([_u] call bcombat_fnc_has_task) },5] call BCT_waitUntil;
			private _again = "";
			isNil {
				[_u] call _quiet;
				_again = [_u,_e,true] call bcombat_fnc_initiative_try;
			};
			[_again,"shift","the walk that did not start is decided again"] call BCT_assertEqual;
		};
		_walking = [{
			_u distance2D _start >= 0.15
				&& { [_u] call bcombat_fnc_task_get_name == "bcombat_fnc_task_peek" }
				&& { [_u] call bcombat_fnc_cover_owns_stop }
		},3,0.02] call BCT_waitUntil;
		if (_walking) exitWith {};
	};
	[_walking,"observed a real stride before transfer"] call BCT_assertTrue;
	diag_log format ["[edge stride] %1",[_u distance2D _start,animationState _u,currentCommand _u,expectedDestination _u]];
	if (!_walking) then {
		diag_log format ["[edge stride] issued=%1 task=%2 stop=%3 MOVE=%4 PATH=%5 forced=%6 speed=%7 owner=%8",
			_issued,[_u] call bcombat_fnc_task_get_name,[_u] call bcombat_fnc_cover_owns_stop,
			_u checkAIFeature "MOVE",_u checkAIFeature "PATH",getForcedSpeed _u,speed _u,[_u] call BCT_ownerEntries];
	};
	[_grp setGroupOwner _hc,"transfer the issued walk"] call BCT_assertTrue;
	[[{ !local _u && { owner _u == _hc } && { !local _grp } && { groupOwner _grp == _hc } },18] call BCT_waitUntil,
		"HC receives both unit and group before any hand-back"] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_owner" } && { isNil { _u getVariable "bcombat_task" } }
		&& { ([_grp] call bcombat_fnc_cover_blacklist_purge) isEqualTo [] },"local task, reservations and claim retire"] call BCT_assertTrue;
	BCT_edgeTransfer = nil;
	[[_u],{
		params ["_u"];
		BCT_edgeTransfer = [local _u,[_u] call bcombat_fnc_cover_owns_stop,[_u,"edge",false] call bcombat_fnc_cover_field,
			[_u] call bcombat_fnc_task_get_name,currentCommand _u,expectedDestination _u,local group _u,
			clientOwner,_u checkAIFeature "PATH",_u checkAIFeature "MOVE",getForcedSpeed _u];
		publicVariableServer "BCT_edgeTransfer";
	}] remoteExec ["call",_hc];
	[[{ !isNil "BCT_edgeTransfer" },8] call BCT_waitUntil,"HC reports state"] call BCT_assertTrue;
	private _reply = missionNamespace getVariable ["BCT_edgeTransfer",[]];
	diag_log format ["[edge transfer] %1",_reply];
	[_reply select [6,4],[true,_hc,true,true],"HC sees both owners and movement features"] call BCT_assertEqual;
	[_reply select [0,3],[true,false,false],"no inherited hold or authority"] call BCT_assertEqual;
	[(_reply param [3,""]) == "bcombat_fnc_task_peek","no inherited peek task"] call BCT_assertFalse;
	BCT_edgeTransfer = nil;
	deleteVehicle _e;
	[_grp setGroupOwner 2,"transfer back"] call BCT_assertTrue;
	[[{ local _u && { local _grp } && { group _u == _grp } && { _u getVariable ["bcombat_init_done",false] }
		&& { owner _u == 2 && { groupOwner _grp == 2 } } },12] call BCT_waitUntil,"unit and group local again"] call BCT_assertTrue;
	private _sample = {
		diag_log format ["[edge return] %1",[_this,local _u,local _grp,owner _u,groupOwner _grp,currentCommand _u,expectedDestination _u,
			getPosATL _u,animationState _u,_u checkAIFeature "MOVE",_u checkAIFeature "PATH",getForcedSpeed _u]];
	};
	"before order" call _sample;
	_u doMove (_base call _goal);
	[[{ [_u,_base] call _moved },14] call BCT_waitUntil,"actual travel after transfer"] call BCT_assertTrue;
	"after order" call _sample;
} else {
	sleep 0.6;
	{
		_x params ["_u","_e","_base","_case","_hold","_cap","_at"];
		private _entries = _u getVariable ["bcombat_owner_log",[]];
		diag_log format ["[edge test] %1",[_case,_entries,currentCommand _u,expectedDestination _u]];
		if (_case in ["preMove","preLock"]) then {
			[_entries findIf { _x select 1 == "edge" && { _x select 2 == "moving" } },-1,"no movement on a late veto"] call BCT_assertEqual;
		};
		if (_case in ["move","preMove","stop"]) then {
			[[_u] call bcombat_fnc_cover_owns_stop,"replacement owns movement"] call BCT_assertFalse;
			[count ([group _u] call bcombat_fnc_cover_blacklist_purge),0,"replacement releases both footprints"] call BCT_assertEqual;
		};
		if (_case in ["reaction","lock","incoming"]) then {
			[[_u] call bcombat_fnc_cover_owns_stop,"interruption retains the original hold"] call BCT_assertTrue;
			[(expectedDestination _u) select 1,"DoNotPlan","no pending leg after interruption"] call BCT_assertEqual;
			[count ([group _u] call bcombat_fnc_cover_blacklist_purge),1,"original reservation remains"] call BCT_assertEqual;
		};
		if (_case == "lock") then { [_u checkAIFeature "PATH","leave PATH locked"] call BCT_assertFalse; _u enableAI "PATH"; };
		if (_case == "preLock") then { [_u checkAIFeature "MOVE","leave MOVE locked"] call BCT_assertFalse; };
	} forEach _lanes;
	// The walk is a moveTo under bCombat's own STOP, and its end leaves the point behind as his plan. That is nobody's order.
	(_lanes select -1) params ["_u","_e","","","","","_at","_wall","_screen"];
	private _plan = [];
	for "_try" from 1 to 3 do {
		[[{ [_u] call bcombat_fnc_task_get_name != "bcombat_fnc_task_peek" },6,0.02] call BCT_waitUntil,"ordered: the walk is over"] call BCT_assertTrue;
		_plan = ([_u] call bcombat_fnc_order_reading) select [3,2];
		if (_try == 3 || { (_plan select 1) isNotEqualTo [] }) exitWith {};
		// Now and then Arma leads him off course. The mod ends that walk and withdraws its point, so he walks once more from the start.
		diag_log format ["[edge walk again] %1",([_u] call BCT_ownerLastEntry) param [5,""]];
		private _hides = getPosATL _screen;
		_screen setPosATL (_hides vectorAdd [40,0,0]); // the end of the wall has to promise a view
		_u setPosATL _at;
		_u setDir 0;
		((_u getVariable "bcombat_owner") get "cover") deleteAt "edge";
		[{ animationState _u == "amovpknlmstpsraswrfldnon" && { (expectedDestination _u) select 1 == "DoNotPlan" } },3,0.02] call BCT_waitUntil;
		isNil {
			[_u] call _quiet;
			_u setVariable ["bcombat_initiative",nil];
			[_u] call bcombat_fnc_order_check;
			[[_u,_e,true] call bcombat_fnc_initiative_try,"shift","ordered: the walk is decided again"] call BCT_assertEqual;
		};
		[{ [_u,"edge",false] call bcombat_fnc_cover_field },2,0.02] call BCT_waitUntil;
		_screen setPosATL _hides;
	};
	[_plan select 0 == "own" && { (_plan select 1) isNotEqualTo [] },format ["ordered: its point is still his plan %1",[_plan,expectedDestination _u,_u getVariable ["bcombat_owner_log",[]]]]] call BCT_assertTrue;
	{ deleteVehicle _x; } forEach [_wall,_screen]; // from the end of the wall alone the view comes and goes
	[[{ [_u,_e] call bcombat_fnc_is_visible },2,0.02] call BCT_waitUntil,"ordered: the enemy in view"] call BCT_assertTrue;
	[time - ((_u getVariable ["bcombat_order_seen",[-1e6]]) select 0) < bcombat_order_memory,"ordered: he remembers his orders from before the walk"] call BCT_assertTrue;
	private _look = {
		[_u] call bcombat_fnc_task_clear;
		[_u,"bcombat_fnc_task_fire",bcombat_task_prio_initiative,[_e,2]] call bcombat_fnc_task_set;
		private _state = _u getVariable ["bcombat_fire_state",createHashMap];
		private _held = [{ _u getVariable ["bcombat_fire_stopped",false] },1.5,0.02] call BCT_waitUntil;
		[_state getOrDefault ["visible",false],_held]
	};
	[call _look,[true,false],"ordered: he engages and takes no pause while the order stands"] call BCT_assertEqual;
	[(_u getVariable ["bcombat_order_given",[""]]) select 0,"waypoint","ordered: the order is still on record"] call BCT_assertEqual;
	_u setVariable ["bcombat_order_given",nil];
	[call _look,[true,true],"ordered: the same look without the order pauses"] call BCT_assertEqual;
	[_u] call bcombat_fnc_task_clear;

	(_lanes select 0) params ["_u","_e","","","_hold","_cap","_at"];
	[[{ [_u] call bcombat_fnc_task_get_name != "bcombat_fnc_task_peek" },6] call BCT_waitUntil,"bounded walk"] call BCT_assertTrue;
	[[_u] call bcombat_fnc_cover_hold isEqualRef _hold,"original hold after arrival"] call BCT_assertTrue;
	[_hold select 4,_cap,0.1,"do not renew the lease"] call BCT_assertNear;
	[_u distance2D _at < 3 && { [_u,"edge",false] call bcombat_fnc_cover_field },"one bounded step recorded"] call BCT_assertTrue;
	[[_u,_e,([_u,_e] call bcombat_fnc_get_threat_anchor) select 1,_hold] call bcombat_fnc_initiative_edge,[],"no second drift from the same hold"] call BCT_assertEqual;
	{ deleteVehicle (_x select 1); } forEach _lanes;
	[[{ _lanes findIf { _x select 3 in ["move","preMove","route"] && { !([_x select 0,_x select 2] call _moved) } } < 0 },16] call BCT_waitUntil,"physical progress on replacement and edited route"] call BCT_assertTrue;
	(_lanes select 1) params ["_stop","","","","","","_origin"];
	[currentCommand _stop,"STOP","keep the replacement Stop after withdrawal"] call BCT_assertEqual;
	[_stop distance2D _origin < 1,"replacement Stop prevented walking"] call BCT_assertTrue;
};
[_all] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_corner_routine = _saved select 3;
bcombat_blind_compare = _saved select 4;
