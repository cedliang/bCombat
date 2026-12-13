// Insertions only in the generated trace mission. A snapshot is atomic, the sweep is still scheduled.
BMD_front = {
	params ["_u","_enemy","_held","_tag","_released"];
	if (!BMD_live || { isNil { _u getVariable "BMD_id" } }) exitWith {};
	isNil {
		private _begin = diag_tickTime;
		private _before = [_u,_enemy,_held] call BMD_alternatives;
		private _perception = [_u,_enemy] call bcombat_fnc_get_target_knowledge;
		private _anchor = [_u,_perception] call bcombat_fnc_anchor_from_knowledge;
		private _close = [];
		if (_anchor select 0) then {
			private _cover = [_u,_anchor select 1,_enemy] call bcombat_fnc_unit_in_cover;
			_close = [_cover select 0,_cover select 3];
		};
		[_u,_tag,[
			[_u] call BMD_plan, [_u] call BMD_ownership, [_u] call BMD_xy, vectorMagnitude velocity _u,
			_held,_released,netId _enemy, _perception, _close, [_u] call bcombat_fnc_can_move_to_cover,
			_u getVariable ["bcombat_suppression_level",0], _u getVariable ["bcombat_suppression_time",-1],
			_u getVariable ["bcombat_disposition",-1], _u getVariable ["bcombat_halt_next",-1],
			+(_u getVariable ["bcombat_initiative",[]]), [_u] call bcombat_fnc_initiative_last_activity,
			_before, combatMode group _u, unitCombatMode _u, [_u] call BCB_isIdleWithKnowledge,
			1000 * (diag_tickTime - _begin)
		]] call BMD_record;
	};
};
// Observe actual owner transitions including very short claims. The ten-row log alone can roll over.
BMD_ownerOriginal = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	_this call BMD_ownerOriginal;
	private _actor = _this select 0;
	private _idx = _actor getVariable ["BMD_id",-1];
	if (BMD_live && { _idx >= 0 }) then {
		private _subject = BMD_subjects select _idx;
		[_actor,"transition",[+([_actor] call bcombat_fnc_owner_log_last), [_actor] call BMD_plan,
			[_actor] call BMD_xy, [_actor] call BMD_ownership, _subject call BMD_protection]] call BMD_record;
	};
};
// A scheduled call enters task_set twice through CBA. Count just the actual unscheduled decision.
BMD_taskOriginal = bcombat_fnc_task_set;
bcombat_fnc_task_set = {
	if (canSuspend) exitWith { _this call BMD_taskOriginal };
	_this params ["_actor","_name","_priority",["_arguments",[]]];
	private _destination = switch (_name) do {
		case "bcombat_fnc_task_move_to_cover": { (_arguments select 0) select 0 };
		case "bcombat_fnc_task_peek": { _arguments select 0 };
		default { [] };
	};
	private _targetId = switch (_name) do {
		case "bcombat_fnc_task_fire": { netId (_arguments select 0) };
		case "bcombat_fnc_task_peek";
		case "bcombat_fnc_task_move_to_cover": { netId (_arguments select 1) };
		default { "" };
	};
	private _old = [_actor] call BMD_ownership;
	private _accepted = _this call BMD_taskOriginal;
	[_actor,"task",[_name, _priority, _targetId, _destination, _old, _accepted, [_actor] call BMD_ownership]] call BMD_record;
	_accepted
};
