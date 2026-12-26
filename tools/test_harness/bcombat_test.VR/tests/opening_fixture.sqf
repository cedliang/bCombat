params ["_transferTo"];
// An existing STOP, one real, personal view and then a blind crouch.
// Exercise a fixed observation with a different physical target as a control.
private _saved = [bcombat_degradation_distance,bcombat_allow_initiative,bcombat_allow_halt_cover,bcombat_corner_routine,bcombat_blind_compare];
// The ordinary openings by themselves: a holder who fights from the corner, or weighs waiting, would do that instead.
bcombat_corner_routine = false;
bcombat_blind_compare = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
private _rank = { (_this call bcombat_fnc_opening_choice) select 0 };
private _poses = [["Middle",3,3],["Up",3,3]];
[[false,0,0.5,2,_poses] call _rank,"Middle","take the lower useful opening"] call BCT_assertEqual;
reverse _poses;
[[false,0,0.5,2,_poses] call _rank,"Middle","independent of proposal order"] call BCT_assertEqual;
[[true,0,0.5,2,_poses] call _rank,"continue","a working eye wins"] call BCT_assertEqual;
[[false,40,0.5,2,_poses] call _rank,"recover","recover under renewed pressure"] call BCT_assertEqual;
[[false,0,0.5,2,[]] call _rank,"continue","continue behind a sealed wall"] call BCT_assertEqual;

[[false,24,0.5,1,[["Up",3,3]]] call _rank,"Up","a screened rise can justify moderate pressure"] call BCT_assertEqual;
[[false,24,0.5,1,[["Up",3,0]]] call _rank,"recover","the same rise losing the torso loses to recovery"] call BCT_assertEqual;
[[false,24,0.5,1,[["Up",-1,-1]]] call _rank,"recover","missing bones cannot claim protection"] call BCT_assertEqual;
[[false,0,0.5,20,[["Up",3,3]]] call _rank,"continue","a marginal look loses a tie"] call BCT_assertEqual;

private _base = [1900,6700,0];
private _start = _base vectorAdd [0,-2.84,0];
private _u = [west,_start] call BCT_spawnUnit;
private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "AUTOCOMBAT";
	_x disableAI "PATH";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	[[_x,8] call BCT_waitUnitInit,"opening actor initialised"] call BCT_assertTrue;
} forEach [_u,_e];
_u setPosATL _start;
_u setDir 0;
_u setUnitPos "UP";
_u setUnitPosWeak "AUTO";
[toUpper unitPos _u,"UP","a mission stance survives release of a matching weak one"] call BCT_assertEqual;
_u setUnitPos "MIDDLE";
_e setUnitPos "UP";
doStop _u;
private _ready = [{
	currentCommand _u == "STOP" && { stance _u == "CROUCH" }
		&& { ([_u,_u targetKnowledge _e,time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
},10] call BCT_waitUntil;
[_ready,format ["standing contact seen before the wall appears (cmd=%1 stance=%2 fix=%3 knowledge=%4 visibility=%5 in the way=%6 at %7, enemy %8 %9)",
	currentCommand _u,stance _u,[_u,_u targetKnowledge _e,time] call bcombat_fnc_sight_fix,_u targetKnowledge _e,
	[objNull,"VIEW"] checkVisibility [eyePos _u,eyePos _e],
	(lineIntersectsSurfaces [eyePos _u,eyePos _e,_u,_e,true,3]) apply { typeOf (_x select 2) },
	getPosATL _u,getPosATL _e,stance _e]] call BCT_assertTrue;
// A danger event answers with ordinary fire at any moment, and that takes a voluntary look over. The cases below ask what the look
// itself does, so what he does here is only what the test asks for.
_u disableAI "FSM";
private _wall = createVehicle ["Land_HBarrier_3_F",_base,[],0,"CAN_COLLIDE"];
_wall setDir 0;
_wall setPosATL (_base vectorAdd [0,0,-0.23]);
private _screen = createVehicle ["Land_CncWall4_F",_base vectorAdd [18,70,0],[],0,"CAN_COLLIDE"];
_screen setDir 0;
_screen setPosATL (_base vectorAdd [18,70,0]);
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["","_quiet"];
isNil {
	[_u,_u,getPosATL _u,[]] call bcombat_fnc_cover_claim_move;
	[_u,"move",["STOP",getPosATL _u]] call bcombat_fnc_owner_note_issued;
	[_u,time + 5,time + 30,5,_e] call bcombat_fnc_cover_hold_begin;
	[_u] call _quiet;
	_u enableAI "PATH";
	bcombat_allow_initiative = true;
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	private _try = { [_u,_e,true] call bcombat_fnc_initiative_try };
	[call _try,"","mission crouch excludes rising"] call BCT_assertEqual;
	// A mission can set a strong stance identical to an earlier weak tag.
	[[_u,createHashMap,"Middle","Up"] call bcombat_fnc_task_fire_raise,"a rejected weak change is not a pose"] call BCT_assertFalse;
	[isNil { _u getVariable "bcombat_peek_stance" },"a refused rise owns no cleanup"] call BCT_assertTrue;
	[toUpper unitPos _u,"MIDDLE","a failed weak rise leaves the strong mission pose"] call BCT_assertEqual;
	_u setUnitPos "AUTO";
	[toUpper unitPos _u,"AUTO","no latent rise when the mission releases its strong stance"] call BCT_assertEqual;
	{
		_u disableAI _x;
		[call _try,"","respect " + _x] call BCT_assertEqual;
		_u enableAI _x;
	} forEach ["COVER","PATH","MOVE","FIREWEAPON","TARGET","AUTOTARGET"];
	_u setUnitCombatMode "BLUE";
	[call _try,"","respect hold fire"] call BCT_assertEqual;
	_u setUnitCombatMode "YELLOW";
	_u setVariable ["bcombat_suppression_level",40];
	[call _try,"","wait for pressure to fall"] call BCT_assertEqual;
	[isNil { _u getVariable "bcombat_initiative" },"no charge for declining"] call BCT_assertTrue;
	[_u] call _quiet;

	// Even a task admitted in the current pose must obey a new order.
	[[_u,"bcombat_fnc_task_fire",bcombat_task_prio_initiative,[_e,1]] call bcombat_fnc_task_set,"ordinary held fire admitted"] call BCT_assertTrue;
	private _ordinary = _u getVariable ["bcombat_fire_state",createHashMap];
	["holdOrder" in _ordinary && { !("opening" in _ordinary) },"ordinary shot keeps order without permission to rise"] call BCT_assertTrue;
	[_u,_ordinary,true] call bcombat_fnc_task_fire_update_peek;
	[isNil { _u getVariable "bcombat_peek_stance" },"a closing lane needs a new posture decision"] call BCT_assertTrue;
	private _edited = (group _u) addWaypoint [_base vectorAdd [0,-25,0],0];
	_edited setWaypointType "MOVE";
	(group _u) setCurrentWaypoint _edited;
	[[_u,_ordinary] call bcombat_fnc_held_fire_intact,"the ordinary shot yields to the edit"] call BCT_assertFalse;
	deleteWaypoint _edited;
	[_u] call bcombat_fnc_task_clear;
	[_u] call _quiet;

	// A replacement between admission and the first command must win.
	private _guarded = [_u,_e] call bcombat_fnc_may_raise_in_cover;
	[_guarded,"live hold eligible after recovery"] call BCT_assertTrue;
	[_u,time,time] call bcombat_fnc_cover_hold_begin;
	[call _try,"","no action after the cap"] call BCT_assertEqual;
	[_u,time + 5,time + 30] call bcombat_fnc_cover_hold_begin;
	[call _try,"fire","a real opening admits a fire task"] call BCT_assertEqual;
	private _plan = _u getVariable ["bcombat_fire_state",createHashMap];
	["opening" in _plan,"admission keeps the selected posture in the fire task"] call BCT_assertTrue;
	// As shipped nobody reads how the look went, so nothing is kept of it. The rise below must do without.
	[["look" in _plan,"lookRecord" in _plan],[bcombat_action_record > 0,bcombat_action_record > 0],"a look keeps times only for a reader"] call BCT_assertEqual;
	if ("opening" in _plan) then {
		[[_u,"bcombat_fnc_task_fire",bcombat_task_prio_initiative,[_e,1]] call bcombat_fnc_task_set,"a duplicate cannot turn a look into direct fire"] call BCT_assertFalse;
		_u disableAI "PATH";
		[_u,_plan,true] call bcombat_fnc_task_fire_update_peek;
		[isNil { _u getVariable "bcombat_peek_stance" },"late PATH lock cancels launch"] call BCT_assertTrue;
		_u enableAI "PATH";
		_u setVariable ["bcombat_suppression_time",time + 0.1];
		[[_u,_plan] call bcombat_fnc_held_fire_intact,"renewed incoming fire takes priority"] call BCT_assertFalse;
		_u setVariable ["bcombat_suppression_time",time - 60];
		private _waypoint = (group _u) addWaypoint [_base vectorAdd [0,-30,0],0];
		_waypoint setWaypointType "MOVE";
		(group _u) setCurrentWaypoint _waypoint;
		[[_u,_plan] call bcombat_fnc_held_fire_intact,"a new waypoint revokes the pending offer"] call BCT_assertFalse;
		deleteWaypoint _waypoint;
	};
	[_u] call bcombat_fnc_task_clear;
	[_u] call _quiet;
	private _raw = _u targetKnowledge _e;
	private _point = ([_u,_e] call bcombat_fnc_get_threat_anchor) select 1;
	private _read = { [_u,_e,_this,_point,"Middle"] call bcombat_fnc_cover_rises };
	private _first = _raw call _read;
	[(_first select 2) isNotEqualTo [] && { !(_first select 0) },format ["blind crouch has standing opening %1 %2",_first,_raw]] call BCT_assertTrue;
	[(_first select 3) <= 9,"bounded probe count"] call BCT_assertTrue;
	{
		private _bad = +_raw;
		_bad set _x;
		[((_bad call _read) select 2),[],"group, stale or uncertain evidence cannot buy a rise"] call BCT_assertEqual;
	} forEach [[1,false],[2,time - 31],[5,1000],[7,true]];
	// Compare the first sealed read with the reopened wall in the same
	// frame. Waiting must leave the initiative attempt available.
	_screen setPosATL (_base vectorAdd [0,57,0]);
	[call _try,"","a full wall leaves no higher view"] call BCT_assertEqual;
	[isNil { _u getVariable "bcombat_initiative" },"blocked view doesn't start backoff"] call BCT_assertTrue;
	_screen setPosATL (_base vectorAdd [18,70,0]);
	private _before = +_raw;
	_before set [2,time];
	[[_u,"looks",[]] call bcombat_fnc_cover_field,[],"launch veto never inspected this sight"] call BCT_assertEqual;
	[_u,_e] call bcombat_fnc_cover_note_look;
	[_u,_u] call bcombat_fnc_cover_note_look;
	[_u] call _quiet;
	[[_u,_e,_before,_point,0,0.5,1] call bcombat_fnc_initiative_opening,"","do not repeat a spent view"] call BCT_assertEqual;
	[_u] call bcombat_fnc_task_clear;
	[_u,_u,getPosATL _u,[]] call bcombat_fnc_cover_claim_move;
	[_u,"move",["STOP",getPosATL _u]] call bcombat_fnc_owner_note_issued;
	[_u,time + 5,time + 30,5,_e] call bcombat_fnc_cover_hold_begin;
	[[_u,"looks",[]] call bcombat_fnc_cover_field,[],"a different cover stop has its own observations"] call BCT_assertEqual;
	[_u] call _quiet;
	private _startCost = diag_tickTime;
	for "_i" from 1 to 100 do { _raw call _read; };
	diag_log format ["[opening cost] 100 reads %1 ms probes=%2",(diag_tickTime - _startCost) * 1000,_first select 3];

	private _eye = getPosASL _u vectorAdd [0,0,1.53];
	[([_u,"VIEW",_e] checkVisibility [_eye,aimPos _e]) > 0.5,"observer sees the stationary opponent from a hypothetical rise"] call BCT_assertTrue;
	_e setPosATL (_base vectorAdd [19,75,0]);
	[([_u,"VIEW",_e] checkVisibility [_eye,aimPos _e]) <= 0.5,"observer verifies the changed position is hidden"] call BCT_assertTrue;
	[_raw call _read,_first,"moving unseen cannot change the same perceived offer"] call BCT_assertEqual;
	_e setPosATL (_base vectorAdd [0,75,0]);
	// A reactive refresh must keep the handle and retire the volunteered plan.
	[call _try,"fire","new contact can be used"] call BCT_assertEqual;
	private _handle = (_u getVariable ["bcombat_task",[]]) param [0,scriptNull];
	[[_u,"bcombat_fnc_task_fire",bcombat_task_prio_return_fire,[_e,2]] call bcombat_fnc_task_set,"return fire admitted"] call BCT_assertTrue;
	[(_u getVariable ["bcombat_task",[]]) param [0,scriptNull],_handle,"same-target escalation keeps the task"] call BCT_assertEqual;
	["opening" in (_u getVariable ["bcombat_fire_state",createHashMap]),"escalation supersedes voluntary posture"] call BCT_assertFalse;
	[_u] call bcombat_fnc_task_clear;
	[_u] call _quiet;
	[call _try,"fire",format ["take the permitted look %1 %2 %3 %4",_first,currentCommand _u,unitPos _u,_u targetKnowledge _e]] call BCT_assertEqual;
};
private _rose = [{
	(_u getVariable ["bcombat_peek_stance",""]) == "Up" && { stance _u == "STAND" }
},3,0.03] call BCT_waitUntil;
[([_u,"looks",[]] call bcombat_fnc_cover_field) findIf { (_x select 0) == _e } >= 0,"accepted rise records this focus on the hold"] call BCT_assertTrue;
[_rose,format ["ordinary peek reaches standing %1 %2 %3",_u getVariable ["bcombat_fire_state",[]],_u targetKnowledge _e,unitPos _u]] call BCT_assertTrue;
[_u getVariable ["bcombat_suppress_burst",[]],[],"no blind burst"] call BCT_assertEqual;
if !((_u getVariable ["bcombat_fire_state",createHashMap]) getOrDefault ["directActive",false]) then {
	[getForcedSpeed _u,-1,"a look alone never stops the soldier"] call BCT_assertEqual;
};
if (_transferTo > 0) then {
	// Unit and task variables are local. Sample the receiving machine too.
	private _grp = group _u;
	private _phase = false;
	[_grp setGroupOwner _transferTo,"transfer during a firing peek"] call BCT_assertTrue;
	[[{
		if (local _u) then { _phase = !isNil { _u getVariable "bcombat_peek_stance" }; };
		!local _u && { owner _u == _transferTo }
	},15,0.02] call BCT_waitUntil,"ownership passed to HC"] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_peek_stance" } && { isNil { _u getVariable "bcombat_fire_state" } }
		&& { isNil { _u getVariable "bcombat_owner" } },"server retires the look and hold"] call BCT_assertTrue;
	BCT_openingTransfer = nil;
	[[_u],{
		params ["_u"];
		BCT_openingTransfer = [local _u,isNil { _u getVariable "bcombat_peek_stance" },
			!("opening" in (_u getVariable ["bcombat_fire_state",createHashMap])),unitPos _u,currentCommand _u,getForcedSpeed _u];
		publicVariableServer "BCT_openingTransfer";
	}] remoteExec ["call",_transferTo];
	[[{ !isNil "BCT_openingTransfer" },8] call BCT_waitUntil,"HC reports its own posture"] call BCT_assertTrue;
	private _report = missionNamespace getVariable ["BCT_openingTransfer",[]];
	diag_log format ["[opening transfer] peek at last local poll %1 receiver %2",_phase,_report];
	[_report select [0,3],[true,true,true],"no inherited look on HC"] call BCT_assertEqual;
	BCT_openingTransfer = nil;
	deleteVehicle _e;
	[_grp setGroupOwner 2,"return group after withdrawal"] call BCT_assertTrue;
	[[{ local _u && { _u getVariable ["bcombat_init_done",false] } },15] call BCT_waitUntil,"unit returned to server"] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_peek_stance" } && { _u checkAIFeature "AUTOTARGET" }
		&& { !(getForcedSpeed _u in [0, bcombat_fire_pause_speed]) },"no leftover peek or task locks on return"] call BCT_assertTrue;
	diag_log format ["[opening transfer] returned %1",[unitPos _u,currentCommand _u,_u getVariable ["bcombat_stance",""]]];
	[isNil { _u getVariable "bcombat_stance_restore" },"no outstanding stance restoration after transfer"] call BCT_assertTrue;
	[[{ toUpper unitPos _u != "UP" },2] call BCT_waitUntil,"release the firing stance on return"] call BCT_assertTrue;
	diag_log format ["[opening transfer] settled %1",[unitPos _u,currentCommand _u,stance _u]];
	// The server can already own the man while his group is still
	// remote. In that interval doMove can show MOVE for one frame and
	// then vanish. Test one order from the returning owner of both.
	private _readyToOrder = [{ local _u && { group _u == _grp } && { local _grp } }, 8, 0.02] call BCT_waitUntil;
	[_readyToOrder,"unit and group should both return before the new order"] call BCT_assertTrue;
	if (_readyToOrder) then {
		private _goal = _base vectorAdd [0,-24,0];
		_u doMove _goal;
		private _moved = [{ _u distance2D _goal < 17 },12] call BCT_waitUntil;
		[_moved,format ["returning owner can leave the position (local %1/%2, command %3, plan %4, remaining %5)",
			local _u,local _grp,currentCommand _u,expectedDestination _u,_u distance2D _goal]] call BCT_assertTrue;
		diag_log format ["[opening transfer] after Move %1",[unitPos _u,currentCommand _u,stance _u]];
	};
} else {
	private _order = _base vectorAdd [0,-24,0];
	// Keep the original polls independent of the observer. Retain changes
	// and periodic progress in memory until after the distance verdict.
	private _failures = count BCT_currentFailures;
	private _shot = _u addEventHandler ["FiredMan", {
		params ["_actor", "_weapon"];
		if (_weapon == primaryWeapon _actor) then {
			_actor setVariable ["BCT_moveShots", (_actor getVariable ["BCT_moveShots", 0]) + 1];
		};
	}];
	private _sample = {
		params ["_context", "_phase"];
		_context params ["_actor", "_enemy", "_goal", "_start", "_rows"];
		private _elapsed = diag_tickTime - _start;
		private _state = [currentCommand _actor, expectedDestination _actor, [_actor] call bcombat_fnc_task_get_name,
			[_actor] call bcombat_fnc_cover_owns_stop, _actor getVariable ["bcombat_peek_stance",""],
			!isNil { _actor getVariable "bcombat_fire_state" }, getForcedSpeed _actor,
			_actor checkAIFeature "PATH", _actor checkAIFeature "MOVE", local _actor, local group _actor,
			animationState _actor, unitPos _actor, _actor getVariable ["bcombat_stance",""],
			getAttackTarget _actor == _enemy, assignedTarget _actor == _enemy, _actor getVariable ["BCT_moveShots", 0]];
		// The CBA handler supplies its numeric ID in place of the phase label.
		if (_phase isEqualType 0) then { _phase = ""; };
		if (_phase != "" || { _rows isEqualTo [] } || { _state isNotEqualTo ((_rows select -1) select 2) }
			|| { _elapsed - ((_rows select -1) select 1) >= 0.25 }) then {
			_rows pushBack [_phase, _elapsed, _state, _actor distance2D _goal, getPosATL _actor, getDir _actor, speed _actor];
		};
	};
	private _trace = [];
	private _context = [_u, _e, _order, diag_tickTime, _trace];
	private _observer = [_sample, 0.05, _context] call CBA_fnc_addPerFrameHandler;
	[_context, "before"] call _sample;
	_u doMove _order;
	[_context, "issued"] call _sample;
	[[{ !([_u] call bcombat_fnc_has_task) && { !([_u] call bcombat_fnc_cover_owns_stop) }
		&& { isNil { _u getVariable "bcombat_peek_stance" } } },3] call BCT_waitUntil,"Move releases the peek and owned STOP"] call BCT_assertTrue;
	[_context, "cleanup poll"] call _sample;
	[isNil { _u getVariable "bcombat_fire_state" },"fire state retired after interruption"] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_stance" } || { [_u] call bcombat_fnc_suppression_is_active
		&& { (_u getVariable ["bcombat_stance",""]) in ["Middle","Down"] } },"only suppression may keep a protective posture"] call BCT_assertTrue;
	[getForcedSpeed _u,-1,"no speed cap left after interruption"] call BCT_assertEqual;
	// Everything of the look is gone. Now the walk: Arma by itself halts a soldier under a Move to shoot at an enemy he sees,
	// here for up to 8 s. Without the enemy only something the look left behind could hold him.
	_e allowDamage true;
	_e setDamage 1;
	private _check = diag_tickTime;
	private _moved = [{ _u distance2D _order < 17 },12] call BCT_waitUntil;
	[_context, "score"] call _sample;
	[_moved,"move away from the wall on the replacement order"] call BCT_assertTrue;
	if (!_moved) then {
		private _late = [{ _u distance2D _order < 17 },6] call BCT_waitUntil;
		[_context, ["still outside after 6 s", "late crossing"] select _late] call _sample;
	};
	[_observer] call CBA_fnc_removePerFrameHandler;
	_u removeEventHandler ["FiredMan", _shot];
	if (count BCT_currentFailures > _failures) then {
		diag_log format ["[opening Move] goal=%1 checkFrom=%2 passed=%3 owner=%4",
			_order, _check - (_context select 3), _moved, [_u] call BCT_ownerEntries];
		{ diag_log format ["[opening Move] %1", _x]; } forEach _trace;
	};
};
[[_wall,_screen,_u,_e]] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_corner_routine = _saved select 3;
bcombat_blind_compare = _saved select 4;
