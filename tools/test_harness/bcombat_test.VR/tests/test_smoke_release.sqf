// Isolate task release from sensing and animation timing. Other cases exercise
// real hostile observation and FiredMan. Never replace task ownership or cleanup.
private _saved = [bcombat_enable,+bcombat_allowed_units,bcombat_fnc_throw_loaded];
private _dummy = [west,[2210,3850,0]] call BCT_spawnUnit;
_dummy disableAI "ALL";
call BCT_beginThrowControl;
bcombat_fnc_throw_loaded = { false };
{
	private _u = [west,[2210+20*_forEachIndex,3730,0]] call BCT_spawnUnit;
	[[_u] call BCT_waitUnitInit,"windup subject ready"] call BCT_assertTrue;
	_u addMagazine "SmokeShell";
	_u disableAI "TARGET";
	if (_x == "cap") then { _u forceSpeed 2; };
	private _args = [_u,_dummy,"smoke"] call BCT_throwArgs;
	[[_u,"bcombat_fnc_task_throw",bcombat_task_prio_throw,_args] call bcombat_fnc_task_set,"queue "+_x] call BCT_assertTrue;
	[[{ !isNil { _u getVariable "bcombat_throw_override" } },2,0.02] call BCT_waitUntil,"windup "+_x] call BCT_assertTrue;
	[getForcedSpeed _u,[0,2] select (_x == "cap"),"pause respects cap "+_x] call BCT_assertEqual;
	switch (_x) do {
		case "zeus": { _u setVariable ["BIS_fnc_moduleRemoteControl_owner",_u]; };
		case "disable": { bcombat_enable = false; };
		case "scope": { bcombat_allowed_units = [objNull]; };
		case "death": { _u setDamage 1; };
		case "cap": { [_u] call bcombat_fnc_task_clear; };
		case "lock": { _u disableAI "PATH"; };
		case "timeout": { _u removeMagazines "SmokeShell"; };
	};
	[[{ !([_u] call bcombat_fnc_has_task) },7,0.05] call BCT_waitUntil,"released "+_x] call BCT_assertTrue;
	bcombat_enable = _saved select 0;
	bcombat_allowed_units = _saved select 1;
	_u setVariable ["BIS_fnc_moduleRemoteControl_owner",nil];
	[isNil { _u getVariable "bcombat_throw_override" } && { isNil { _u getVariable "bcombat_task_ai_state" } },"cleanup "+_x] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_smoke_grenade_time" },"no charge "+_x] call BCT_assertTrue;
	if (alive _u) then {
		[getForcedSpeed _u,[-1,2] select (_x == "cap"),"speed restored "+_x] call BCT_assertEqual;
		[_u checkAIFeature "TARGET","mission TARGET lock retained "+_x] call BCT_assertFalse;
		[_u checkAIFeature "AUTOTARGET" && { _u checkAIFeature "FSM" },"owned features restored "+_x] call BCT_assertTrue;
	};
	[[_u]] call BCT_cleanup;
} forEach ["zeus","disable","scope","death","cap","lock","timeout"];
bcombat_fnc_throw_loaded = _saved select 2;

// A canceled task can leave a short-lived issued override. Replay a matching
// event using an inert local marker. It must consume that identity exactly once.
private _u = [west,[2250,3800,0]] call BCT_spawnUnit;
[[_u] call BCT_waitUnitInit,"event fixture ready"] call BCT_assertTrue;
private _marker = createVehicleLocal ["Sign_Sphere10cm_F",[2253,3800,0],[],0,"CAN_COLLIDE"];
private _clock = "bcombat_smoke_grenade_time";
private _key = "bcombat_throw_override";
private _event = { [_u,"Throw",_this,"","","",_marker] call bcombat_fnc_eh_fired };
isNil {
	{
		_u setVariable [_key,["smoke","SmokeShellMuzzle",120,_x,time]];
		"SmokeShellMuzzle" call _event;
		[isNil { _u getVariable _clock },"pre-issue or expired event cannot charge"] call BCT_assertTrue;
	} forEach [-1,time-2.1];
	_u setVariable [_key,["smoke","SmokeShellMuzzle",120,time,time]];
	[_u] call bcombat_fnc_task_throw_cleanup;
	[[_u,_dummy] call bcombat_fnc_smoke_permitted,"unresolved override blocks another smoke"] call BCT_assertFalse;
	[[_u,"smoke"] call bcombat_fnc_throw_slot_free,"issued smoke still holds group slot"] call BCT_assertFalse;
	[[_u,"bcombat_fnc_task_throw",bcombat_task_prio_throw,[_dummy,"frag",""]] call bcombat_fnc_task_set,
		"new task cannot replace the unresolved event"] call BCT_assertFalse;
	"OtherMuzzle" call _event;
	[isNil { _u getVariable _clock },"different muzzle"] call BCT_assertTrue;
	"SmokeShellMuzzle" call _event;
	[_u getVariable [_clock,-1],time,"late matching event"] call BCT_assertEqual;
	[(group _u) getVariable [_clock,-1],time,"group clock"] call BCT_assertEqual;
	[isNil { _u getVariable _key },"event consumed"] call BCT_assertTrue;
	"SmokeShellMuzzle" call _event;
	[count ([_u,"fired"] call BCT_ownerEntries),1,"duplicate ignored"] call BCT_assertEqual;
};
call BCT_endThrowControl;
[[_u,_dummy,_marker]] call BCT_cleanup;
