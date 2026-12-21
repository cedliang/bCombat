// Exercise native intervention at steady HC ownership. Separately
// transfer with the local speed snapshot outstanding in both directions.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } },10,0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _hc = owner HC1;
BCT_codexReply = nil;
[[], {
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	call compile preprocessFileLineNumbers "tests\test_attack_codex.sqf";
	BCT_codexReply = [clientOwner,BCT_currentFailures];
	publicVariableServer "BCT_codexReply";
}] remoteExec ["spawn",_hc];
[[{ !isNil "BCT_codexReply" },45,0.2] call BCT_waitUntil,"HC attack trials complete"] call BCT_assertTrue;
if (!isNil "BCT_codexReply") then {
	[BCT_codexReply,[_hc,[]],"HC performs local interventions"] call BCT_assertEqual;
};
BCT_codexReply = nil;
private _u = [west,[5190,5800,0]] call BCT_spawnUnit;
private _g = group _u;
[[_u,8] call BCT_waitUnitInit,"transfer unit ready"] call BCT_assertTrue;
// Isolate transport from the three-second tactical timeout.
isNil {
	[_u,"bcombat_cover_pause",[],true,bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
	_u forceSpeed bcombat_cover_pause_speed;
};
[_g setGroupOwner _hc,"send paused unit"] call BCT_assertTrue;
[[{ !local _u && {owner _u == _hc} },25] call BCT_waitUntil,"on HC"] call BCT_assertTrue;
[!isNil { _u getVariable "bcombat_cover_pause" },"departing machine retains restoration"] call BCT_assertTrue;
[[_u], {
	params ["_u"];
	private _until = diag_tickTime+6;
	waitUntil { diag_tickTime >= _until || { local _u && { _u getVariable ["bcombat_init_done",false] } } };
	BCT_codexReply = [local _u,getForcedSpeed _u,isNil {_u getVariable "bcombat_cover_pause"},[_u,"move"] call bcombat_fnc_owner_holds];
	publicVariableServer "BCT_codexReply";
}] remoteExec ["spawn",_hc];
[[{ !isNil "BCT_codexReply" },12] call BCT_waitUntil,"HC speed report"] call BCT_assertTrue;
if (!isNil "BCT_codexReply") then {
	[BCT_codexReply,[true,-1,true,false],"no pause travelled"] call BCT_assertEqual;
};
BCT_codexReply = nil;
[_g setGroupOwner 2,"return to server"] call BCT_assertTrue;
[[{ local _u && {isNil { _u getVariable "bcombat_cover_pause" }} && {getForcedSpeed _u == -1} },30] call BCT_waitUntil,
	"local speed restored on return"] call BCT_assertTrue;
[[_u,_g]] call BCT_cleanup;
