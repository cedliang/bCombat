// A real formation step, real cover solver, and a real walk to the selected low wall.
private _base = [6100, 3500, 0];
#include "contact_setup.sqf"
// This pose belongs to the fixture. Contact travel must not change it.
_sub setUnitPosWeak "Middle";
_sub setVariable ["bcombat_stance","Middle"];
// Pose changes can outlast the leader's first formation step. Require the
// moving fixture again before asking the real admission policy to act.
private _posed = [{
	stance _sub == "CROUCH" && { vectorMagnitude velocity _ldr >= 0.5 }
		&& { [_sub] call bcombat_fnc_in_formation }
}, 4, 0.05] call BCT_waitUntil;
[_posed, "Moving formation still required after crouch"] call BCT_assertTrue;
private _moved = "";
private _dest = [];
private _deadline = time + 20;
private _before = getForcedSpeed _sub;
isNil {
	_sub setPosATL _slot;
	_sub setVariable ["bcombat_owner_log", []];
	_sub setVariable ["bcombat_move_to_cover_checktime", _deadline];
	[[_sub, _enemy] call bcombat_fnc_contact_try, "", "Opt-out makes no search"] call BCT_assertEqual;
	bcombat_allow_contact_cover = true;
	// Same wall, same clear standing peek. It cannot also shield a standing body.
	private _standing = [_sub,_enemy,false,"contact",-1,bcombat_task_prio_initiative] call bcombat_fnc_cover_situation;
	_standing set ["stance","STAND"];
	private _options = [_standing,[]] call bcombat_fnc_cover_choose;
	[(_options select 2) isEqualTo [], "Never credit a contact walk with an unissued crouch"] call BCT_assertTrue;
	_moved = [_sub, _enemy] call bcombat_fnc_contact_try;
	_dest = [_sub] call bcombat_fnc_cover_target;
	[_sub getVariable "bcombat_move_to_cover_checktime", _deadline, "Keep reactive cooldown independent"] call BCT_assertEqual;
	[isNil { _sub getVariable "bcombat_evasive_cover" }, "No incoming reaction cache"] call BCT_assertTrue;
	[isNil { _sub getVariable "bcombat_cover_press_at" }, "No synthetic Press commitment"] call BCT_assertTrue;
	[_moved, "move", format ["Expected contact cover. cmd=%1 plan=%2 slot=%3 log=%4 note=%5 valid=%6 bounds=%7",currentCommand _sub,expectedDestination _sub,_slot,[_sub] call BCT_ownerEntries,_sub getVariable ["bcombat_cover_decision",[]],[_sub,_enemy,[],true] call bcombat_fnc_contact_valid,[_sub,_enemy] call bcombat_fnc_contact_bounds]] call BCT_assertEqual;
};
if (_moved == "move") then {
	// Hold the slot still for this arrival check. The moving-slot case runs in the benchmark.
	_ldr disableAI "PATH";
	private _moving = [{ ([_sub] call bcombat_fnc_cover_issued_move) isNotEqualTo [] }, 3, 0.05] call BCT_waitUntil;
	[_moving, format ["Normal walk expected %1", [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	[_sub checkAIFeature "TARGET" && { _sub checkAIFeature "AUTOTARGET" } && { getForcedSpeed _sub == _before }
		&& { !([_sub] call bcombat_fnc_hop_active) }, "No sprint overrides"] call BCT_assertTrue;
	[[_sub, _enemy] call bcombat_fnc_contact_try, "", "No second dispatch"] call BCT_assertEqual;
	// The protected low destination is the best response to fire from the same bearing.
	isNil {
		private _handle = (_sub getVariable ["bcombat_task", []]) param [0,scriptNull];
		[_sub getVariable "bcombat_move_to_cover_checktime", _deadline, "contact issue leaves prior commitment alone"] call BCT_assertEqual;
		_sub setVariable ["bcombat_move_to_cover_checktime", -10];
		private _answer = [_sub, _enemy, true, true, [], "hit"] call bcombat_fnc_evasive_cover;
		_deadline = time + 10;
		[_sub getVariable "bcombat_move_to_cover_checktime", _deadline, "issued adoption commits immediately"] call BCT_assertEqual;
		[_answer, "continue", format ["Reconsider the live destination %1", _sub getVariable ["bcombat_cover_decision", []]]] call BCT_assertEqual;
		[((_sub getVariable ["bcombat_task", []]) param [0,scriptNull]) isEqualTo _handle, "Continue must keep the task"] call BCT_assertTrue;
		[(_sub getVariable "bcombat_task") select 2, bcombat_task_prio_cover, "Continue must promote the live task"] call BCT_assertEqual;
		[[_sub,"trigger",""] call bcombat_fnc_cover_field,"hit","The hit now owns the walk"] call BCT_assertEqual;
		[[_sub,bcombat_task_prio_return_fire] call bcombat_fnc_owner_may_act,"Return fire cannot displace reactive cover"] call BCT_assertFalse;
		bcombat_allow_contact_cover = false;
	};
	private _done = [{ !([_sub] call bcombat_fnc_has_task) }, 13, 0.1] call BCT_waitUntil;
	[_sub getVariable "bcombat_move_to_cover_checktime", _deadline, "arrival does not re-charge adoption"] call BCT_assertEqual;
	private _entries = [_sub] call BCT_ownerEntries;
	[_done && { _entries findIf { (_x select 2) == "holding" } >= 0 }, format ["Arrival should lead to an ordinary hold %1 dest=%2 pos=%3", _entries,_dest,getPosATL _sub]] call BCT_assertTrue;
	[{ (_x select 2) == "requested" } count _entries, 1, "One move per commitment"] call BCT_assertEqual;
	[[_sub] call bcombat_fnc_cover_halt_epoch, -1, "No halt epoch"] call BCT_assertEqual;
	[[_sub,"trigger",""] call bcombat_fnc_cover_field,"hit","A promoted hold survives pilot disable"] call BCT_assertEqual;
	[_sub, time - 1, time - 1] call bcombat_fnc_cover_hold_begin;
	[_sub] call bcombat_fnc_task_rejoin;
	[!([_sub, "move"] call bcombat_fnc_owner_holds), "Release on expiry"] call BCT_assertTrue;
};
bcombat_allow_contact_cover = _savedContact;
#include "halt_cleanup.sqf"
