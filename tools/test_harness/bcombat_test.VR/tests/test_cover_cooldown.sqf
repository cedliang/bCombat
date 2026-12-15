// Exercise a real collection and a late lock. Keep the same geometry for
// the hit exception and for an explicit request after ordinary expiry.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_smoke_grenades,bcombat_allow_halt_cover,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_debug_enable = true;
private _cleanup = [];
private _pair = {
	params ["_x0","_offset"];
	private _base = [_x0, 3150, 0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _v = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
	[_u] call BCB_prepPassive;
	[_v] call BCB_prepUnarmed;
	_v disableAI "ALL";
	_u setDir 0;
	_u setUnitPos "UP";
	private _wall = createVehicle ["Land_Stone_8m_F",_base vectorAdd [_offset,0,0],[],0,"CAN_COLLIDE"];
	_wall setDir 0;
	_cleanup append [_u,_v,_wall];
	[[_u] call BCT_waitUnitInit,"cooldown subject initialized"] call BCT_assertTrue;
	_u reveal [_v,4];
	[_u,_v,_wall]
};
([4230,22] call _pair) params ["_actor","_enemy"];
private _contacts = [[4540,7] call _pair, [4860,7] call _pair];
private _old = [west,[5100,3150,0]] call BCT_spawnUnit;
private _dead = [west,[5340,3150,0]] call BCT_spawnUnit;
_cleanup append [_old,_dead];
{ [[_x] call BCT_waitUnitInit,"replacement subject initialized"] call BCT_assertTrue; } forEach [_old,_dead];
[[{ ([_actor,_enemy] call bcombat_fnc_get_threat_anchor) select 0 },5] call BCT_waitUntil,"initial knowledge"] call BCT_assertTrue;

private _at = -1;
isNil {
	_at = time;
	_actor setVariable ["bcombat_suppression_level",100];
	private _collect = bcombat_fnc_cover_collect;
	private _count = 0;
	bcombat_fnc_cover_collect = { _count = _count + 1; _this call _collect };
	[_actor,_enemy] call BCB_closePass;
	bcombat_fnc_cover_collect = _collect;
	[_count,1,"real incoming search"] call BCT_assertEqual;
	[[_actor] call bcombat_fnc_task_get_name,"bcombat_fnc_task_move_to_cover","incoming cover admitted"] call BCT_assertEqual;
	[_actor getVariable "bcombat_move_to_cover_checktime",time,"only search budget at admission"] call BCT_assertEqual;
	_actor disableAI "PATH";
	// Two admissions in this frame have the same absolute deadline. Try
	// issuing with the displaced handle while its successor is pending.
	{
		private _s = [_x,objNull,false,"request",-1,bcombat_task_prio_initiative] call bcombat_fnc_cover_situation;
		private _spot = (getPosATL _x) vectorAdd [19,0,0];
		[[_s,[_spot,objNull,0,createHashMap]] call bcombat_fnc_cover_dispatch,"move","admit earlier task"] call BCT_assertEqual;
		if (_x == _dead) then {
			_x setDamage 1;
		} else {
			private _first = _x getVariable "bcombat_task";
			_x setVariable ["BCT_firstAt",time];
			_s set ["priority",bcombat_task_prio_cover];
			private _next = (getPosATL _x) vectorAdd [-19,0,0];
			[[_s,[_next,objNull,0,createHashMap]] call bcombat_fnc_cover_dispatch,"move","preempt into new task"] call BCT_assertEqual;
			[[_x,_first select 0,_first select 3,[]] call bcombat_fnc_cover_launch,"old handle cannot commit"] call BCT_assertFalse;
			[isNil { _x getVariable "bcombat_move_to_cover_checktime" },"same-frame replacement still pending"] call BCT_assertTrue;
		};
	} forEach [_old,_dead];
};
[[{ !([_actor] call bcombat_fnc_has_task) },3,0.01] call BCT_waitUntil,"late PATH refusal ended"] call BCT_assertTrue;
isNil {
	[_actor getVariable "bcombat_move_to_cover_checktime",_at,"refusal kept the original search budget"] call BCT_assertEqual;
	[_actor,_enemy] call BCB_closePass;
	[((_actor getVariable "bcombat_cover_decision") select 5) select 3,"locked","continued lock prevents another search"] call BCT_assertEqual;
	_actor enableAI "PATH";
	[time - _at < 1,"still inside short budget"] call BCT_assertTrue;
	[_actor,_enemy] call BCB_closePass;
	[((_actor getVariable "bcombat_cover_decision") select 5) select 3,"throttled","ordinary incoming remains throttled"] call BCT_assertEqual;
	[[_actor,_enemy,true,true,[],"hit"] call bcombat_fnc_evasive_cover,"move","a hit may reopen an ordinary search"] call BCT_assertEqual;
	[_actor] call bcombat_fnc_task_clear;
	_at = time;
};
private _adoptAt = -1;
isNil {
	_adoptAt = time;
	{
		// Use an idle command so that owner_move_intact can accept the
		// pending order. The issued formation walk has its own live test.
		_x params ["_u","_v","_wall"];
		private _spot = (getPosATL _wall) vectorAdd [0,-1.3,0];
		_u setVariable ["bcombat_move_to_cover_checktime",time + 20];
		[[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_initiative,[[_spot,_wall,0,createHashMap],_v,"contact"]] call bcombat_fnc_task_set,
			"contact task accepted"] call BCT_assertTrue;
		private _handle = (_u getVariable "bcombat_task") select 0;
		[[_u,_v,true,true,[],"hit"] call bcombat_fnc_evasive_cover,"continue","adopt the protected contact destination"] call BCT_assertEqual;
		[(_u getVariable "bcombat_task") select 0,_handle,"same pending task"] call BCT_assertEqual;
		[_u getVariable "bcombat_move_to_cover_checktime",time + 20,"held option preserved the old stamp before issue"] call BCT_assertEqual;
		if (_forEachIndex == 0) then { _u disableAI "COVER"; };
	} forEach _contacts;
};
waitUntil { time - _at > 1.25 };
[[_actor,"moving"] call BCT_ownerEntries,[],"no movement on refusal or cancellation"] call BCT_assertEqual;
[isNil { _actor getVariable "bcombat_cover_retry" } && { !([_actor] call bcombat_fnc_has_task) },"no automatic retry"] call BCT_assertTrue;
[_actor getVariable "bcombat_move_to_cover_checktime",_at,"cancelled hit retained its search stamp"] call BCT_assertEqual;
private _requestAt = -1;
isNil {
	_requestAt = time;
	[[_actor,_enemy] call bcombat_fnc_react_cover,"explicit request after short budget"] call BCT_assertTrue;
	[_actor getVariable "bcombat_move_to_cover_checktime",time,"explicit search only while pending"] call BCT_assertEqual;
};
[[{ ([_actor] call bcombat_fnc_cover_issued_move) isNotEqualTo [] },4,0.02] call BCT_waitUntil,"explicit walk actually issued"] call BCT_assertTrue;
[_actor getVariable "bcombat_move_to_cover_checktime",_requestAt + 10,"original explicit deadline"] call BCT_assertEqual;
[_actor] call bcombat_fnc_task_clear;
[_actor getVariable "bcombat_move_to_cover_checktime",_requestAt + 10,"post-issue cancellation keeps commitment"] call BCT_assertEqual;
[!alive _dead && { isNil { _dead getVariable "bcombat_move_to_cover_checktime" } } && { !([_dead] call bcombat_fnc_has_task) }
	&& { ([_dead,"moving"] call BCT_ownerEntries) isEqualTo [] },"death before launch leaves no movement or deadline"] call BCT_assertTrue;
[[{ (getPosATL _old select 0) < 5097 },6] call BCT_waitUntil,"only successor travels west"] call BCT_assertTrue;
[count ([_old,"moving"] call BCT_ownerEntries),1,"one native launch"] call BCT_assertEqual;
[_old getVariable "bcombat_move_to_cover_checktime",((_old getVariable "BCT_firstAt") + 10),"successor owns deadline"] call BCT_assertEqual;
{
	private _u = _x select 0;
	private _blocked = _forEachIndex == 0;
	[([_u,"moving"] call BCT_ownerEntries) isEqualTo [],_blocked,"only unlocked adoption starts"] call BCT_assertEqual;
	[_u getVariable "bcombat_move_to_cover_checktime",_adoptAt + ([10,20] select _blocked),"adoption charges from promotion only if started"] call BCT_assertEqual;
} forEach _contacts;
{ [_x] call bcombat_fnc_task_clear; } forEach [_old, _contacts select 0 select 0, _contacts select 1 select 0];
[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_smoke_grenades = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_debug_enable = _saved select 3;
