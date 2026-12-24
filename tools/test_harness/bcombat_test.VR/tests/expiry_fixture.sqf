// Supply the launch history once. Only the clocks are accelerated. Sight,
// physical screen, ownership, permissions, hand-back and orders are real.
params ["_transfer"];
private _saved = [bcombat_degradation_distance,bcombat_allow_halt_cover,bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _cases = if (_transfer > 2) then { ["transfer"] } else {
	["move","route","path","deferred","restored","deletion","cutoff","recovered","exposed","late","refresh","replacement"]
};
private _all = [];
private _lanes = [];
{
	private _case = _x;
	private _base = [650 + (_forEachIndex mod 6)*1200,4800 + floor (_forEachIndex/6)*1550,0];
	private _g = createGroup [west,true];
	private _shared = _case in ["route","deletion"];
	private _goal = _base vectorAdd [0,300,0];
	if (!_shared) then {
		private _ldr = _g createUnit ["B_Soldier_F",_base vectorAdd [17,-2,0],[],0,"CAN_COLLIDE"];
		_ldr disableAI "PATH";
		_ldr disableAI "FIREWEAPON";
	};
	private _p = _base vectorAdd [0,-2.84,0];
	private _u = _g createUnit ["B_Soldier_F",_p,[],0,"CAN_COLLIDE"];
	_u setPosATL _p;
	_u setUnitPos "MIDDLE";
	_u setDir 0;
	_g setBehaviour "COMBAT";
	_g setCombatMode "BLUE";
	private _wp = _g addWaypoint [_goal,0];
	_wp setWaypointType "MOVE";
	_g setCurrentWaypoint _wp;
	doStop _u;
	private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
	_e setDir 180;
	_e setUnitPos "UP";
	_e disableAI "PATH";
	(group _e) setCombatMode "BLUE";
	{ _x allowDamage false; _x allowFleeing 0; _all pushBack _x; } forEach (units _g + [_e]);
	_lanes pushBack [_case,_u,_e,_g,_base,_goal,_wp,_shared];
} forEach _cases;
{ [[_x,8] call BCT_waitUnitInit,"expiry actor initialized"] call BCT_assertTrue } forEach _all;
private _ready = [{
	_lanes findIf {
		_x params ["","_u","_e"];
		currentCommand _u != "STOP" || { stance _u != "CROUCH" || { ([_u,_u targetKnowledge _e,time] call bcombat_fnc_sight_fix) isEqualTo [] } }
	} < 0
},12,0.05] call BCT_waitUntil;
[_ready,"personal observations before the walls appear"] call BCT_assertTrue;
private _cap = 0;
private _review = { [_this,"review",[]] call bcombat_fnc_cover_field };
private _held = { [_this,"move"] call bcombat_fnc_owner_holds };
private _go = { [_this] call bcombat_fnc_task_rejoin };
private _move = objNull;
private _movePoint = [];
private _orderAt = -1;
private _orderLeft = -1;
private _cutoff = objNull;
private _route = objNull;
private _turn = [];
private _old = [];
private _successor = objNull;
private _retained = [];
isNil {
	_cap = time + 0.6;
	{
		_x params ["_case","_u","_e","_g","_base","_goal","_wp","_shared"];
		if (_case != "exposed") then {
			private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL _base;
			_all pushBack _wall;
		};
		private _at = getPosATL _u;
		private _anchor = [leader _u,objNull] select _shared;
		private _prior = [[],_goal] select _shared;
		private _duty = [_g,leader _u,_anchor,_shared,currentWaypoint _g,count waypoints _g,_g call bcombat_fnc_group_get_waypoint];
		[_u,_at,"incoming fire"] call bcombat_fnc_cover_begin;
		[_u,_anchor,_at,_prior,_shared,_duty] call bcombat_fnc_cover_claim_move;
		[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
		[_u,time,_cap+15,5,_e] call bcombat_fnc_cover_hold_begin;
		[_u] call bcombat_fnc_cover_end_move;
		[_u,70,time+2,time+4,time+20] call bcombat_fnc_suppression_accumulate;
		if (_case == "deferred") then {
			[_u,"squad stopped"] call bcombat_fnc_cover_log_retained;
			[_u,"other reason"] call bcombat_fnc_cover_log_retained;
		};
		if (_case == "restored") then {
			_wp setWaypointPosition [_base vectorAdd [18,-80,0],0];
			_u call _go;
			_wp setWaypointPosition [_goal,0];
		};
		if (_case == "refresh") then { [_u,time,_cap+15] call bcombat_fnc_cover_hold_begin };
	} forEach _lanes;
};
waitUntil { time >= _cap };
isNil {
	_cap = time;
	{
		_x params ["_case","_u","_e","_g","_base","_goal","_wp","_shared"];
		_g setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		_u setUnitPos "AUTO";
		_u setVariable ["bcombat_suppression_time",time];
		private _h = [_u] call bcombat_fnc_cover_hold;
		// Enter the deadline in the same unscheduled frame as the question.
		if (_h isNotEqualTo []) then { _h set [4,[_cap,_cap-4.51] select (_case == "late")] };
		if (_case == "recovered") then { _u setVariable ["bcombat_suppression_level",0] };
		_u call _go;
		if (_case in ["deferred","restored","refresh","late","recovered","exposed"]) then {
			[_u call _held,_case+" cannot buy time"] call BCT_assertFalse;
			continue;
		};
		private _r = _u call _review;
		[_r param [1,""],"screened recovery",format ["%1 extended a legitimate stop %2 %3 %4",_case,_h,currentCommand _u,[_u] call BCT_ownerEntries]] call BCT_assertEqual;
		if (_r isEqualTo []) then { continue };
		_u call _go;
		[(_u call _review) isEqualRef _r && { _h select 4 == _cap } && { ([_u] call bcombat_fnc_cover_hold) isEqualRef _h },
			_case+" same opportunity and unchanged deadline"] call BCT_assertTrue;
		[getForcedSpeed _u < 0 && { !([_u] call bcombat_fnc_has_task) },_case+" no second lock or task"] call BCT_assertTrue;
		switch (_case) do {
			case "move": {
				_move = _u;
				_movePoint = _base vectorAdd [-45,-30,0];
				_u doMove _movePoint;
				[_u call _held,"personal Move supersedes continued STOP synchronously"] call BCT_assertFalse;
			};
			case "route": {
				_route = _u;
				_turn = _base vectorAdd [45,-30,0];
				_wp setWaypointPosition [_turn,0];
				_u call _go;
				[_u call _held,"changed route released"] call BCT_assertFalse;
			};
			case "deletion": {
				deleteWaypoint _wp;
				_u call _go;
				[_u call _held,"deleted route released"] call BCT_assertFalse;
			};
			case "path": {
				_u disableAI "PATH";
				_u call _go;
				[_u call _review,[],"lock consumed the grant"] call BCT_assertEqual;
				[_u call _held && { !(_u checkAIFeature "PATH") },"locked hand-back deferred"] call BCT_assertTrue;
				_u enableAI "PATH";
				_u call _go;
				[_u call _held,"unlock released without new time"] call BCT_assertFalse;
			};
			case "cutoff": {
				_cutoff = _u;
				// Synthetic evidence only. No live curator controls these units.
				private _tag = "BIS_fnc_moduleRemoteControl_owner";
				private _duty = +(_r select 0);
				private _lead = leader _u;
				_lead setVariable [_tag,_u];
				[[_u,_duty] call bcombat_fnc_cover_duty_intact,"remote leader veto"] call BCT_assertFalse;
				_lead setVariable [_tag,nil];
				_duty set [2,_u];
				[[_u,_duty] call bcombat_fnc_cover_duty_intact,"uncontrolled alternative anchor"] call BCT_assertTrue;
				_u setVariable [_tag,_lead];
				[[_u,_duty] call bcombat_fnc_cover_duty_intact,"remote alternative anchor veto"] call BCT_assertFalse;
				_u setVariable [_tag,nil];
				private _copy = +_h;
				private _pending = [_r select 0,""];
				private _ask = { ([_u,_copy,_h select 0,_pending] call bcombat_fnc_cover_reassess) select 0 };
				_copy set [4,time-3];
				[call _ask,"screened recovery","one default maintenance interval is inclusive"] call BCT_assertEqual;
				_copy set [4,time-4.4];
				[call _ask,"screened recovery","the length of the sweep does not count against him"] call BCT_assertEqual;
				_copy set [4,time-4.51];
				[call _ask,"resume","no new budget after a late tick"] call BCT_assertEqual;
				_copy set [4,time];
				private _last = _u getVariable ["bcombat_task_end_time",-1];
				_u setVariable ["bcombat_task_end_time",time];
				[call _ask,"resume","reactive task completed at cap"] call BCT_assertEqual;
				_u setVariable ["bcombat_task_end_time",_last];
				_u forceSpeed 2;
				[call _ask,"resume","positive mission cap"] call BCT_assertEqual;
				_u forceSpeed -1;
				_u setUnitCombatMode "BLUE";
				[call _ask,"resume","hold fire"] call BCT_assertEqual;
				_u setUnitCombatMode "YELLOW";
				_u setVariable ["bcombat_lof_blocked",true];
				[call _ask,"resume","blocked friendly lane"] call BCT_assertEqual;
				_u setVariable ["bcombat_lof_blocked",false];
				_copy set [4,time-10];
				[([_u,_copy,_h select 0,_r] call bcombat_fnc_cover_reassess) select 0,"resume","equality at cutoff"] call BCT_assertEqual;
				{ _u disableAI _x;
					[[_u] call bcombat_fnc_can_extend_cover,"veto "+_x] call BCT_assertFalse;
					_u enableAI _x;
				} forEach ["MOVE","COVER","TARGET","AUTOTARGET","FIREWEAPON","AUTOCOMBAT","SUPPRESSION"];
			};
			case "replacement": {
				_old = _r;
				_successor = _u;
				[_u,"move"] call bcombat_fnc_owner_release;
				[_u,leader _u,getPosATL _u,[],time+30,time+40] call BCT_fakeCoverHold;
				[_u,"move",["STOP",getPosATL _u]] call bcombat_fnc_owner_note_issued;
				_retained = [_u] call bcombat_fnc_cover_hold;
			};
			case "transfer": { _move = _u; _old = _r; _movePoint = _base vectorAdd [-35,-40,0] };
		};
	} forEach _lanes;
};
if (_transfer > 2 && { !isNull _move }) then {
	private _g = group _move;
	// When each step of the round trip happened, and what the soldier did on each machine meanwhile
	// (handback_trace.sqf), for the progress check below.
	call compile preprocessFileLineNumbers "tests\handback_trace.sqf";
	BCT_expiryMarks = [];
	private _mark = { BCT_expiryMarks pushBack [_this,parseNumber ((time-_cap) toFixed 2)] };
	BCT_expiryHc = nil;
	[[_move,_cap,30,"BCT_expiryHc",_movePoint],{
		call compile preprocessFileLineNumbers "tests\handback_trace.sqf";
		_this spawn BCT_handbackWatchRemote;
	}] remoteExec ["call",_transfer];
	[_move,_cap,60,"BCT_expiryServer",_movePoint] call BCT_handbackWatch;
	diag_log format ["[expiry transfer] sending %1", [time-_cap,currentCommand _move,(_move call _review) param [1,""]]];
	"send" call _mark;
	[_g setGroupOwner _transfer,"transfer extended STOP"] call BCT_assertTrue;
	[[{ !local _move && { (_move call _review) isEqualTo [] && { !(_move call _held) } } },10] call BCT_waitUntil,"server forgot grant"] call BCT_assertTrue;
	"away" call _mark;
	BCT_expiryClean = nil;
	[[_move],{
		params ["_u"];
		BCT_expiryClean = local _u && { ([_u,"review",[]] call bcombat_fnc_cover_field) isEqualTo [] && { !([_u,"move"] call bcombat_fnc_owner_holds) } };
		publicVariableServer "BCT_expiryClean";
	}] remoteExec ["call",_transfer];
	[[{ !isNil "BCT_expiryClean" && { BCT_expiryClean } },8] call BCT_waitUntil,"no grant inherited by HC"] call BCT_assertTrue;
	diag_log format ["[expiry transfer] receiver clean %1",missionNamespace getVariable ["BCT_expiryClean",false]];
	"clean" call _mark;
	BCT_expiryClean = nil;
	[_g setGroupOwner 2,"return held group"] call BCT_assertTrue;
	"return" call _mark;
	// A group asked back while its soldier takes in an enemy on the headless client comes back about 9 s later, and
	// the soldier can follow another 9 s after it (docs/research/late_orders.md, 16 of 60 round trips).
	[[{ local _move && { _move getVariable ["bcombat_init_done",false] } },25] call BCT_waitUntil,"returned to server"] call BCT_assertTrue;
	"back" call _mark;
	if (local _move) then {
		_orderAt = time;
		_orderLeft = _move distance2D _movePoint;
		isNil {
			// His leader may otherwise send him to ATTACK while he still stands, which replaces the order (one mission of
			// sixteen). That is the engine's to decide and nothing this test asks about.
			(group _move) enableAttack false;
			_move doMove _movePoint;
			private _given = [currentCommand _move,expectedDestination _move,count ([_move] call BCT_ownerEntries)];
			[_move,_old] call bcombat_fnc_cover_expire;
			private _kept = [currentCommand _move,expectedDestination _move,count ([_move] call BCT_ownerEntries)];
			[_kept isEqualTo _given,format ["the old cutoff should not touch the new order (%1, before it %2)",_kept,_given]] call BCT_assertTrue;
		};
		// After the hand-back the soldier now and then leaves late or walks away from the order. Record each
		// second for the progress check: time after the cap, metres to the order and to the leader, speed,
		// command and animation.
		BCT_expiryTrace = [];
		[_move,_movePoint,_cap] spawn {
			params ["_u","_point","_cap"];
			while { !isNil "BCT_expiryTrace" && { alive _u } && { count BCT_expiryTrace < 35 } } do {
				BCT_expiryTrace pushBack [(time-_cap) toFixed 1,(_u distance2D _point) toFixed 1,(_u distance2D leader _u) toFixed 1,
					(vectorMagnitude velocity _u) toFixed 1,currentCommand _u,animationState _u];
				sleep 1;
			};
		};
	};
};
if (_transfer < 0 && { !isNull _cutoff }) then {
	[[{ !(_cutoff call _held) },12] call BCT_waitUntil,"one-shot release"] call BCT_assertTrue;
	private _when = ([_cutoff,"released"] call BCT_ownerLastEntry) param [0,-1];
	[_when >= _cap+8 && { _when <= _cap+10.4 },format ["bounded release %1 s after ordinary cap",_when-_cap]] call BCT_assertTrue;
};
waitUntil { time > _cap+10.5 };
if (!isNull _successor) then {
	[([_successor] call bcombat_fnc_cover_hold) isEqualRef _retained,"old cutoff spared the next hold"] call BCT_assertTrue;
};
{
	_x params ["_u","_point"];
	if (isNull _u) then { continue };
	private _handback = _transfer > 2 && { _u == _move };
	// 2 m of progress. The server lanes start 51 to 54 m out. After the round trip the soldier starts from wherever
	// his walk on the headless client left him, up to 65 m out, and the engine lets him stand with the right order
	// and plan first: in 116 of the study's lanes he made the 2 m 2.2 to 17.7 s after the order. So count both from it.
	private _near = if (_handback) then { _orderLeft - 2 } else { 49 };
	private _wait = if (_handback) then { (_orderAt + 30 - time) max 1 } else { 10 };
	private _ok = [{ currentCommand _u == "MOVE" && { (expectedDestination _u select 0) distance2D _point < 0.1 } && { _u distance2D _point < _near } },_wait] call BCT_waitUntil;
	private _round = if (_handback) then {
		format [" (round trip=%1, server=%2, headless client=%3)",BCT_expiryMarks,
			[missionNamespace getVariable ["BCT_expiryServer",[]]] call BCT_handbackText,
			[missionNamespace getVariable ["BCT_expiryHc",[]]] call BCT_handbackText]
	} else { "" };
	[_ok,format ["new destination and real progress %1 %2 %3 (log=%4, after the hand-back=%5)%6",currentCommand _u,expectedDestination _u,getPosATL _u,
		[_u] call BCT_ownerEntries,[[],missionNamespace getVariable ["BCT_expiryTrace",[]]] select _handback,_round]] call BCT_assertTrue;
} forEach [[_move,_movePoint],[_route,_turn]];
if (_transfer > 2 && { !isNull _move }) then {
	diag_log format ["[expiry transfer] returned %1",[time-_cap,local _move,currentCommand _move,expectedDestination _move,_move distance2D _movePoint]];
	diag_log format ["[expiry transfer] after the hand-back %1",missionNamespace getVariable ["BCT_expiryTrace",[]]];
	["[expiry transfer] round trip",str BCT_expiryMarks] call BCT_handbackLog;
	["[expiry transfer] server",[missionNamespace getVariable ["BCT_expiryServer",[]]] call BCT_handbackText] call BCT_handbackLog;
	["[expiry transfer] headless client",[missionNamespace getVariable ["BCT_expiryHc",[]]] call BCT_handbackText] call BCT_handbackLog;
	BCT_expiryMarks = nil;
	BCT_expiryServer = nil;
	BCT_expiryHc = nil;
};
BCT_expiryTrace = nil;
[_all] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_player_positions_until = -1;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
