// Observe before reveal. A true sighting, danger time and shared report have different authority.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_smoke_grenades,bcombat_smoke_grenades_distance,bcombat_smoke_grenades_timeout];
bcombat_degradation_distance = -1;
bcombat_allow_smoke_grenades = true;
private _cases = [];
{
	private _base = [1200+3000*(_forEachIndex mod 2),1300+3000*floor (_forEachIndex/2),0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _v = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
	[_u] call BCB_prepPassive;
	[_v] call BCB_prepUnarmed;
	_v disableAI "ALL";
	_u setUnitPos "UP";
	_u setDir 0;
	_u addMagazine "SmokeShell";
	_u selectThrowable "SmokeShell";
	_cases pushBack [_u,_v,_x];
} forEach ["release","ignore","move","windup","assigned","retarget"];
{
	_x params ["_u","_v"];
	[[_u] call BCT_waitUnitInit,"observer ready"] call BCT_assertTrue;
	diag_log format ["smoke before reveal %1",_u targetKnowledge _v];
	_u reveal [_v,4];
	if (((_u targetKnowledge _v) select 2) < 0) then {
		[[_u,_u targetKnowledge _v] call bcombat_fnc_smoke_fix,[],"reveal without last sight is insufficient"] call BCT_assertEqual;
	};
	diag_log format ["smoke after reveal %1",_u targetKnowledge _v];
} forEach _cases;
private _friend = [west,[1203,1420,0]] call BCT_spawnUnit;
_friend disableAI "ALL";
{
	_x params ["_u","_v","_action"];
	if (_action in ["assigned","retarget"]) then {
		_u disableAI "PATH";
		_u doTarget _v;
	};
} forEach _cases;
sleep 4;
private _loaded = bcombat_fnc_throw_loaded;
private _windup = (_cases select 3) select 0;
private _retarget = (_cases select 5) select 0;
BCT_waitingThrower = [_windup,_retarget];
BCT_realLoaded = _loaded;
bcombat_fnc_throw_loaded = { !((_this select 0) in BCT_waitingThrower) && { _this call BCT_realLoaded } };
{
	_x params ["_u","_v","_action"];
	isNil {
		if (_action in ["assigned","retarget"]) then {
			[assignedTarget _u,_v,"assignment at admission "+_action] call BCT_assertEqual;
		};
		private _raw = _u targetKnowledge _v;
		private _order = [_u] call bcombat_fnc_order_snapshot;
		private _status = [];
		private _evidence = [_v,_raw,true];
		private _propose = { [_u,_v,_evidence,_order,_status] call bcombat_fnc_smoke_proposal };
		private _offer = call _propose;
		[_offer isNotEqualTo [],format ["personal sight permits a proposal %1 t=%2 raw=%3 status=%4",_action,time,_raw,_status]] call BCT_assertTrue;
		if (_offer isEqualTo []) exitWith {};
		if (_action == "release") then {
			diag_log format ["smoke fix %1 raw=%2 time=%3",_offer,_raw,time];
			{
				_x params ["_i","_value"];
				private _changed = +_raw;
				_changed set [_i,_value];
				[[_u,_changed] call bcombat_fnc_smoke_fix,[],format ["reject invalid evidence %1",_x]] call BCT_assertEqual;
			} forEach [[1,false],[2,time-2],[2,-1],[4,sideUnknown],[5,-1],[5,25],[6,[0,0,0]],[7,true]];
			[[_u,_v,[_v,_raw,false],_order,[]] call bcombat_fnc_smoke_proposal,[],"no current sight"] call BCT_assertEqual;
			[[_u,_v,[],_order,[]] call bcombat_fnc_smoke_proposal,[],"bearing alone"] call BCT_assertEqual;
			private _range = (_offer select 0) select 1;
			{
				bcombat_smoke_grenades_distance = _x;
				[call _propose,[],"strict range endpoint"] call BCT_assertEqual;
			} forEach [[_range,250,0],[75,_range,0]];
			bcombat_smoke_grenades_distance = [55,140,0];
			[(call _propose) isNotEqualTo [],"custom range"] call BCT_assertTrue;
			bcombat_smoke_grenades_distance = _saved select 2;
			_u disableAI "FIREWEAPON";
			[call _propose,[],"mission fire lock"] call BCT_assertEqual;
			_u enableAI "FIREWEAPON";
			_u setVariable ["bcombat_lof_blocked",true];
			[call _propose,[],"own fire inhibit"] call BCT_assertEqual;
			_u setVariable ["bcombat_lof_blocked",nil];
			_u setVariable ["bcombat_lof_suppress_until",time+1];
			[call _propose,[],"retained burst"] call BCT_assertEqual;
			_u setVariable ["bcombat_lof_suppress_until",nil];
			_u reveal [_friend,4];
			bcombat_smoke_grenades_distance = [75,250,10];
			[call _propose,[],"friendly clearance veto"] call BCT_assertEqual;
			bcombat_smoke_grenades_distance = _saved select 2;
			private _wall = createVehicle ["Land_Stone_8m_F",_u modelToWorld [0,15,0],[],0,"CAN_COLLIDE"];
			_wall setDir 90;
			{
				_v setVelocity [_x,0,0];
				[call _propose,[],"hidden velocity cannot license smoke"] call BCT_assertEqual;
			} forEach [0,4,0];
			_wall setPosATL [300,300,0];
			deleteVehicle _wall;
		};
		[[_u,_v,_offer] call bcombat_fnc_smoke_admit,"","admitted"] call BCT_assertEqual;
		[[_u,"smoke"] call bcombat_fnc_throw_slot_free,"pending group slot"] call BCT_assertFalse;
		[[_u,"frag"] call bcombat_fnc_throw_slot_free,"frag independent"] call BCT_assertTrue;
		bcombat_smoke_grenades_timeout = [30,0];
		[[_u,"smoke"] call bcombat_fnc_throw_slot_free,"zero group cooldown ignores pending tasks"] call BCT_assertTrue;
		bcombat_smoke_grenades_timeout = _saved select 3;
		switch (_action) do {
			case "ignore": { (group _u) ignoreTarget _v; };
			case "move": { _u doMove (_u modelToWorld [50,0,0]); };
		};
	};
} forEach _cases;
[[{ getForcedSpeed _windup == 0 },3,0.02] call BCT_waitUntil,"entered smoke windup"] call BCT_assertTrue;
_windup forceSpeed 2;
_windup disableAI "FIREWEAPON";
[[{ !isNil { _retarget getVariable "bcombat_throw_override" } },2,0.02] call BCT_waitUntil,"assigned windup"] call BCT_assertTrue;
[assignedTarget _retarget,(_cases select 5) select 1,"windup preserves target"] call BCT_assertEqual;
private _other = [east,_retarget modelToWorld [12,120,0]] call BCT_spawnUnit;
_other disableAI "ALL";
_retarget reveal [_other,4];
_retarget doTarget _other;
[[{ !([_retarget] call bcombat_fnc_has_task) },2,0.05] call BCT_waitUntil,"yield to changed target before load timeout"] call BCT_assertTrue;
[assignedTarget _retarget,_other,"keep replacement target"] call BCT_assertEqual;
[[_retarget,(_cases select 5) select 1] call bcombat_fnc_smoke_permitted,"cannot interrupt another assignment"] call BCT_assertFalse;
[{ _cases findIf { [_x select 0] call bcombat_fnc_has_task } < 0 },9,0.05] call BCT_waitUntil;
bcombat_fnc_throw_loaded = _loaded;
BCT_waitingThrower = nil;
BCT_realLoaded = nil;
[getForcedSpeed _windup,2,"new speed limit survives cleanup"] call BCT_assertEqual;
[_windup checkAIFeature "FIREWEAPON","new fire lock survives"] call BCT_assertFalse;
{
	_x params ["_u","_v","_action"];
	private _fired = _action in ["release","assigned"];
	private _msg = format ["smoke %1 log %2",_action,[_u] call BCT_ownerEntries];
	[!isNil { _u getVariable "bcombat_smoke_grenade_time" },_fired,_msg] call BCT_assertEqual;
	[!isNil { (group _u) getVariable "bcombat_smoke_grenade_time" },_fired,_msg] call BCT_assertEqual;
	[isNil { _u getVariable "bcombat_throw_override" },_msg] call BCT_assertTrue;
	[_u checkAIFeature "FSM",_msg] call BCT_assertTrue;
	[[_u,_v]] call BCT_cleanup;
} forEach _cases;
[[_friend,_other]] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_smoke_grenades = _saved select 1;
bcombat_smoke_grenades_distance = _saved select 2;
bcombat_smoke_grenades_timeout = _saved select 3;
