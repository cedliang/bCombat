// Exercise the real move cleanup and hand-back, controlling protection and the halt clock.
private _base = [6600, 3900, 0];
#include "contact_setup.sqf"
private _goal = _slot vectorAdd [-7,0,0];
_sub setPosATL _slot;
_sub doMove _goal;
[{ currentCommand _sub == "MOVE" }, 3, 0.05] call BCT_waitUntil;
isNil {
	bcombat_allow_contact_cover = true;
	private _intact = bcombat_fnc_owner_move_intact;
	private _probe = bcombat_fnc_close_cover_probe;
	private _knowledge = bcombat_fnc_get_target_knowledge;
	private _halt = bcombat_fnc_group_halt_state;
	bcombat_fnc_owner_move_intact = { true };
	bcombat_fnc_close_cover_probe = { [(_this select 0) distance2D _sub < 1, objNull, 1] };
	bcombat_fnc_get_target_knowledge = { [true, 1, 1, (getPosASL _sub) vectorAdd [0,120,1.5]] };
	private _clockReads = 0;
	bcombat_fnc_group_halt_state = { _clockReads = _clockReads + 1; [true,23] };
	_sub setVelocity [0,0,0];
	[[_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [[_goal,objNull,0,createHashMap],_enemy,"contact",-1]] call bcombat_fnc_task_set, "Set up the voluntary leg"] call BCT_assertTrue;
	[_sub,_ldr,_goal,[]] call bcombat_fnc_cover_claim_move;
	[_sub,_goal] call bcombat_fnc_cover_issue_move;
	[_sub,"move",["MOVE",_goal]] call bcombat_fnc_owner_note_issued;
	[[_sub,_enemy,_slot,_ldr] call bcombat_fnc_contact_keep, "A squad halt does not revoke the walk"] call BCT_assertTrue;
	[_clockReads, 0, "Travel never advances the halt clock"] call BCT_assertEqual;
	_sub setVariable ["bcombat_move_to_cover_checktime", -10];
	private _result = [_sub,_enemy,true,true,[],"hit"] call bcombat_fnc_evasive_cover;
	[_result,"stay","Hit should keep the current full cover"] call BCT_assertEqual;
	private _hold = [_sub] call bcombat_fnc_cover_hold;
	[[_sub] call bcombat_fnc_cover_owns_stop && { (_hold param [3,-1]) > time }
		&& { (_hold select 0) == _ldr && { (_hold select 1) distance2D _sub < 1 } },
		format ["Stay must hold here without rejoining %1",[_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	bcombat_allow_contact_cover = false;
	[_sub,_slot,"contact"] call bcombat_fnc_cover_begin;
	[_sub] call bcombat_fnc_cover_end_move;
	[[_sub, _hold, _ldr] call bcombat_fnc_cover_exit_reason, "contact or slot lost", "Disable releases voluntary cover"] call BCT_assertEqual;
	bcombat_allow_contact_cover = true;
	// Reuse the real STOP for a voluntary arrival. The same anchor survives a halt.
	bcombat_allow_halt_cover = true;
	[_sub] call bcombat_fnc_task_rejoin;
	[[_sub] call bcombat_fnc_cover_halt_epoch,23,"Adopt the halt in place"] call BCT_assertEqual;
	[[_sub] call bcombat_fnc_cover_owns_stop,"Preserve the owned stop"] call BCT_assertTrue;
	bcombat_fnc_group_halt_state = { [false,24] };
	[_sub] call bcombat_fnc_task_rejoin;
	[[_sub,"move"] call bcombat_fnc_owner_holds,"Release after the halt ends"] call BCT_assertFalse;
	bcombat_fnc_owner_move_intact = _intact;
	bcombat_fnc_close_cover_probe = _probe;
	bcombat_fnc_get_target_knowledge = _knowledge;
	bcombat_fnc_group_halt_state = _halt;
};
bcombat_allow_contact_cover = _savedContact;
#include "halt_cleanup.sqf"
