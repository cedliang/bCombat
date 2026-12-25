// Real subordinate ATTACK, with and without earlier movement orders.
// The bounded pause checks isolate restoration from stochastic geometry.
[[{ missionNamespace getVariable ["cba_settings_ready",false] },8] call BCT_waitUntil,"settings ready"] call BCT_assertTrue;
private _saved = [bcombat_degradation_distance,bcombat_allow_halt_cover,bcombat_allow_driven_movement,bcombat_allow_initiative,bcombat_allowed_sides];
bcombat_degradation_distance = -1;
bcombat_allowed_sides = [west];
bcombat_allow_halt_cover = false;
bcombat_allow_driven_movement = false;
bcombat_allow_initiative = false;
// Use the ordinary expiry scale. A blind pause decays after incoming
// rounds stop. An actual opening can still win without suppression.
[([60,0.5,0,true,false,0] call bcombat_fnc_cover_expiry_choice) select 0, "screened recovery","recover under fire"] call BCT_assertEqual;
[([60,0.5,0,true,false,7] call bcombat_fnc_cover_expiry_choice) select 0, "resume","blind shelter fades"] call BCT_assertEqual;
[([60,0.5,0,true,true,7] call bcombat_fnc_cover_expiry_choice) select 0, "screened opening","engage as pressure fades"] call BCT_assertEqual;
[([60,0.5,0,true,false] call bcombat_fnc_cover_expiry_choice) select 0, "screened recovery","ordinary expiry keeps its value"] call BCT_assertEqual;
private _cleanup = [];
private _lanes = [];
// The engine keeps state tied to a place after a fight there. Where earlier tests fought it could leave a
// stopped soldier out of the ATTACK this test needs (docs/research/suite_reliability.md). The three fighting
// lanes therefore stand in the band y 250-1000 m, which no other test uses. test_hc_attack_codex runs this
// file on the headless client earlier in the same mission, so its lanes take the gaps between the server's.
// The pause lane needs no engine ATTACK.
private _laneX = [[1500,4100,6700],[2800,5400,8000]] select (!isServer);
{
	private _p = if (_x == "pause") then { [1210,4230,0] } else { [_laneX select _forEachIndex,600,0] };
	private _g = createGroup [west,true];
	private _l = _g createUnit ["B_Soldier_F",_p vectorAdd [-6,0,0],[],0,"NONE"];
	private _u = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
	private _e = [east,_p vectorAdd [0,[90,1500] select (_x=="pause"),0]] call BCT_spawnUnit;
	{ _x allowDamage false; _x allowFleeing 0; _x setDir 0; } forEach [_u,_l,_e];
	_l disableAI "PATH";
	_e disableAI "MOVE";
	_e disableAI "FIREWEAPON";
	_e setUnitPos "UP";
	_g setBehaviour "COMBAT";
	_g setCombatMode "RED";
	if (_x != "fresh") then { doStop _u; };
	_lanes pushBack [_x,_u,_e,_p];
	_cleanup append [_l,_u,_e,_g,group _e];
} forEach ["fresh","stop","move","pause"];
{
	_x params ["_kind","_u","_e"];
	[[_u,8] call BCT_waitUnitInit,"actor initialized"] call BCT_assertTrue;
	if (_kind=="pause") then { continue; };
	group _u reveal [_e,4];
	_u doFire _e;
} forEach _lanes;
private _engageFrom = time;
private _ready = [{
	(_lanes select [0,3]) findIf { !([_x select 1] call bcombat_fnc_in_engine_attack) } < 0
},16,0.1] call BCT_waitUntil;
// Each lane's command, behaviour, mode, knowledge, assigned target and speed, to tell a slow engagement from none.
[_ready,format ["native engagement present (after %1 s: %2)",(time - _engageFrom) toFixed 1,(_lanes select [0,3]) apply {
	_x params ["_kind","_u","_e"];
	[_kind,currentCommand _u,behaviour _u,unitCombatMode _u,(_u knowsAbout _e) toFixed 1,assignedTarget _u == _e,(vectorMagnitude velocity _u) toFixed 1,
		"leader",currentCommand leader _u,unitReady _u,[_u] call bcombat_fnc_task_get_name,(([_u] call BCT_ownerEntries) select [0 max (count ([_u] call BCT_ownerEntries) - 3),3])]
}]] call BCT_assertTrue;
if (_ready) then {
	{
		_x params ["_kind","_u","_e","_p"];
		if (_kind == "pause") then { continue; };
		isNil {
			if (_kind == "move") then { _u doMove (_p vectorAdd [-55,0,0]); };
			_u setVariable ["bcombat_move_to_cover_checktime", -1];
			[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
				[[_p vectorAdd [17,0,0],objNull,1,createHashMap],_e,"hit",-1,time + 10]] call bcombat_fnc_task_set;
		};
	} forEach _lanes;
	(_lanes select 0) params ["","_fresh"];
	(_lanes select 1) params ["","_stop","_stopEnemy"];
	(_lanes select 2) params ["","_move","_moveEnemy","_base"];
	private _issued = [{ ([_fresh,"interrupted"] call BCT_ownerEntries) isNotEqualTo [] },4,0.05] call BCT_waitUntil;
	[_issued && { unitCombatMode _fresh == "RED" && { combatMode group _fresh == "RED" } },
		format ["mode restored with no delayed ownership %1",[_fresh] call BCT_ownerEntries]] call BCT_assertTrue;
	[(_fresh getVariable ["bcombat_move_to_cover_checktime",-1]) > time,"issued travel spends its cooldown"] call BCT_assertTrue;
	_fresh setUnitCombatMode "GREEN";
	[_fresh] call bcombat_fnc_task_clear;
	[unitCombatMode _fresh,"GREEN","task cleanup leaves later fire policy"] call BCT_assertEqual;
	[[{ !([_stop] call bcombat_fnc_cover_moving) && { !([_move] call bcombat_fnc_cover_moving) } },5] call BCT_waitUntil,
		"yielded to hidden orders"] call BCT_assertTrue;
	[_stop getVariable ["bcombat_move_to_cover_checktime",0],-1,"hidden STOP wins before the travel cooldown"] call BCT_assertEqual;
	// ATTACK can already have stacked again. Confirm the real order
	// once the harmless target is gone, even if the label changed.
	{ _x allowDamage true; _x setDamage 1; } forEach [_stopEnemy,_moveEnemy];
	[!([_stop,"move"] call bcombat_fnc_owner_holds) && { [{currentCommand _stop == "STOP"},8] call BCT_waitUntil }
		&& { ([_stop,"yielded"] call BCT_ownerEntries) isNotEqualTo [] },
		format ["buried STOP has no cleanup command %1",[_stop] call BCT_ownerEntries]] call BCT_assertTrue;
	[[{ !([_move,"move"] call bcombat_fnc_owner_holds) && { (expectedDestination _move select 0) distance2D (_base vectorAdd [-55,0,0]) < 2 } },5] call BCT_waitUntil,
		format ["private Move survives even if the point lagged %1",[_move] call BCT_ownerEntries]] call BCT_assertTrue;
};
private _u = (_lanes select 3) select 1;
private _e = (_lanes select 3) select 2;
private _g = group _u;
private _duty = [_g,leader _u,currentWaypoint _g,count waypoints _g,_g call bcombat_fnc_group_get_waypoint];
isNil {
	_g setBehaviour "COMBAT";
	_u setUnitCombatMode "RED";
	[_u,leader _u,getPosATL _u,[]] call bcombat_fnc_cover_claim_move;
	[_u,"move",["STOP",getPosATL _u]] call bcombat_fnc_owner_note_issued;
	[_u,time+8,time+16,8,_e] call bcombat_fnc_cover_hold_begin;
	private _hold = [_u] call bcombat_fnc_cover_hold;
	private _led = bcombat_fnc_is_player_led;
	bcombat_fnc_is_player_led = { true };
	[[_u,_duty] call bcombat_fnc_can_pause_attack,"no player Engage restraint"] call BCT_assertFalse;
	bcombat_fnc_is_player_led = _led;
	_u disableAI "PATH";
	[[_u,_duty] call bcombat_fnc_can_pause_attack,"PATH veto"] call BCT_assertFalse;
	_u enableAI "PATH";
	// Force the physical precondition for this check only. The benchmark measures natural stops.
	private _attack = bcombat_fnc_in_engine_attack;
	private _choice = bcombat_fnc_cover_attack_choice;
	bcombat_fnc_in_engine_attack = {true};
	bcombat_fnc_cover_attack_choice = { ["screened recovery",_e] };
	_u setVelocity [0,0,0];
	[_u,_hold,(getPosATL _u) vectorAdd [5,0,0],_duty,-1,-1,objNull] call bcombat_fnc_cover_attack_check;
	[getForcedSpeed _u,-1,"cleanup claim cannot recall an absent soldier"] call BCT_assertEqual;
	[_u,_hold,getPosATL _u,_duty,-1,-1,objNull] call bcombat_fnc_cover_attack_check;
	[getForcedSpeed _u,bcombat_cover_pause_speed,"acquired despite buried STOP"] call BCT_assertEqual;
	bcombat_fnc_cover_attack_choice = _choice;
	bcombat_fnc_in_engine_attack = _attack;
	_u forceSpeed 0;
	[_u,"move"] call bcombat_fnc_owner_release;
	[getForcedSpeed _u,0,"later mission zero preserved"] call BCT_assertEqual;
	[isNil {_u getVariable "bcombat_cover_pause"},"cap ownership released"] call BCT_assertTrue;
	_u forceSpeed -1;
	// A real departure loses cover benefits without forfeiting STOP cleanup.
	private _here = getPosATL _u;
	[_u,leader _u,_here,[]] call bcombat_fnc_cover_claim_move;
	[_u,"move",["STOP",_here]] call bcombat_fnc_owner_note_issued;
	[_u,time+8,time+16,8,_e] call bcombat_fnc_cover_hold_begin;
	private _next = [_u] call bcombat_fnc_cover_hold;
	[_u,"bcombat_cover_pause",[],true,bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
	_u forceSpeed bcombat_cover_pause_speed;
	_u setPosATL (_here vectorAdd [4,0,0]);
	[_u,_hold,_here,_duty,-1,-1,objNull] call bcombat_fnc_cover_attack_check;
	[getForcedSpeed _u,bcombat_cover_pause_speed,"stale callback cannot release a new pause"] call BCT_assertEqual;
	[_u,_next,_here,_duty,-1,time+2,_e] call bcombat_fnc_cover_attack_check;
	[getForcedSpeed _u,-1,"physical departure releases speed"] call BCT_assertEqual;
	[[_u] call bcombat_fnc_cover_owns_stop,"still owes STOP cleanup"] call BCT_assertTrue;
	_u setPosATL _here;
	[[_u] call bcombat_fnc_cover_at_hold,"passing the old spot cannot revive the hold"] call BCT_assertFalse;
	[[_u] call bcombat_fnc_can_extend_cover,"no extension after departure"] call BCT_assertFalse;
	[_u,"move"] call bcombat_fnc_owner_release;
	// Exercise restoration even when there is no further maintenance pass.
	{
		[_u,"bcombat_cover_pause",[],true,bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
		_u forceSpeed bcombat_cover_pause_speed;
		switch (_x) do {
			case "claim": { [_u,leader _u,getPosATL _u,[]] call bcombat_fnc_cover_claim_move; };
			case "release": { [_u,"move"] call bcombat_fnc_owner_release; };
			case "mission": { _u forceSpeed 2; [_u,"new restriction"] call bcombat_fnc_cover_unpause; };
			case "death": { _u allowDamage true; _u setDamage 1; };
		};
		if (_x != "death") then {
			[isNil { _u getVariable "bcombat_cover_pause" },"snapshot retired on "+_x] call BCT_assertTrue;
			[getForcedSpeed _u,[-1,2] select (_x=="mission"),"speed after "+_x] call BCT_assertEqual;
			_u forceSpeed -1;
		};
	} forEach ["claim","release","mission","death"];
};
[[{!alive _u && {isNil { _u getVariable "bcombat_cover_pause" }}},4] call BCT_waitUntil,"death retires the local snapshot"] call BCT_assertTrue;
[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_driven_movement = _saved select 2;
bcombat_allow_initiative = _saved select 3;
bcombat_allowed_sides = _saved select 4;
