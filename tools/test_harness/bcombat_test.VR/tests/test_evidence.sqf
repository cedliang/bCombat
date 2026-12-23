// Legacy reads combine the two clocks only for readers that already did so.
private _pos = [5550,4440,-2];
private _now = 100;
{
	_x params ["_group","_unit"];
	private _known = _group || _unit;
	{
		_x params ["_s","_d","_age"];
		private _raw = [_group,_unit,_s,_d,east,3,+_pos,false];
		private _before = +_raw;
		[[_raw,_now] call bcombat_fnc_knowledge_from_raw,[_known,_age,[1000,3] select _known,_pos],"legacy fields"] call BCT_assertEqual;
		[_raw,_before,"read-only projection"] call BCT_assertEqual;
	} forEach [[-1,-1,-1],[-1,0,-1],[0,0,100],[99,98,1],[40,99,1],[90,0,10],[88,0,12],[40,0,60],[101,0,0],[-1,102,0]];
} forEach [[false,false],[true,false],[false,true],[true,true]];
private _u = [west,[5550,4380,0]] call BCT_spawnUnit;
{
	_x params ["_age","_error","_ok"];
	private _k = [true,_age,_error,+_pos];
	private _result = [_u,_k] call bcombat_fnc_anchor_from_knowledge;
	[_result select 0,_ok,"anchor age and precision"] call BCT_assertEqual;
	[_k select 3,_pos,"height correction must not move source"] call BCT_assertEqual;
} forEach [[-1,0,true],[60,14,true],[60.1,1,false],[2,15,true],[2,75,false]];
[[10,0,50] call bcombat_fnc_precise_fix,"ten seconds ends a precise fix"] call BCT_assertFalse;
[[9.99,10,50] call bcombat_fnc_precise_fix,"inclusive range error"] call BCT_assertTrue;
[[objNull,_u] call bcombat_fnc_get_target_knowledge,[false,-1,1000,[]],"null observer"] call BCT_assertEqual;
private _raw = [true,true,99,100,east,1,+_pos,false];
private _fix = [_u,_raw,_now] call bcombat_fnc_sight_fix;
[_fix,[99,_pos,1],"inclusive one second, danger does not date the point"] call BCT_assertEqual;
(_fix select 1) set [2,100];
[_raw select 6,_pos,"independent snapshot"] call BCT_assertEqual;
{
	_x params ["_field","_value"];
	private _bad = +_raw;
	_bad set [_field,_value];
	[[_u,_bad,_now] call bcombat_fnc_sight_fix,[],format ["invalid observation %1",_bad]] call BCT_assertEqual;
} forEach [[1,false],[2,-1],[2,0],[2,98.9],[2,101],[4,west],[4,sideUnknown],[5,-1],[5,1000],
	[6,[]],[6,[0,0,0]],[6,[0,1]],[6,[1,2,"bad"]],[7,true]];
{ [[_u,_x,_now] call bcombat_fnc_sight_fix,[],"malformed or missing ignore flag"] call BCT_assertEqual } forEach [[],_raw select [0,7]];
_raw set [2,100];
_raw set [0,false];
[[_u,_raw,_now] call bcombat_fnc_sight_fix,[100,_pos,1],"new sight does not require group report"] call BCT_assertEqual;
private _e = [east,[5550,4414,0]] call BCT_spawnUnit;
_e disableAI "ALL";
_u setDir 0;
_u disableAI "FSM";
_u disableAI "MOVE";
_u disableAI "FIREWEAPON";
(group _u) setCombatMode "BLUE";
[_u] call BCT_waitUnitInit;
private _sweep = bcombat_fnc_maintenance_tick;
bcombat_fnc_maintenance_tick = {};
// The observer can share with a fully active, screened groupmate.
private _wall = createVehicle ["Land_Cargo20_blue_F",[5530,4397,0],[],0,"CAN_COLLIDE"];
private _peer = (group _u) createUnit ["B_Soldier_F",[5510,4380,0],[],0,"NONE"];
_peer setPosATL [5510,4380,0];
_peer disableAI "MOVE";
_peer disableAI "FIREWEAPON";
_peer setDir 180;
[_peer] call BCT_waitUnitInit;
_u doTarget _e;
private _observed = [{
	[_u] call bcombat_fnc_observe_focus;
	((_u getVariable ["bcombat_last_sight",[]]) param [3,[]]) isNotEqualTo []
},10] call BCT_waitUntil;
[_observed,format ["visible focus should qualify %1 %2",assignedTarget _u,_u targetKnowledge _e]] call BCT_assertTrue;
if (_observed) then {
	private _original = +(_u getVariable "bcombat_last_sight");
	_original params ["","","_stamp","_point"];
	private _goal = [_point select 0,_point select 1,0];
	{
		_x params ["_age","_answer"];
		// The rare failure here returned a point where none was due. Name the age and the inputs.
		[[_u,_e,_original,_stamp+_age] call bcombat_fnc_chase_point,_answer,format ["search lifetime at age %1 (seen %2 now %3 memory %4 s, sight %5, time %6)",
			_age,_stamp toFixed 4,(_stamp+_age) toFixed 4,bcombat_target_memory_seconds,_original,time toFixed 3]] call BCT_assertEqual;
	} forEach [[-0.1,[]],[0,_goal],[10,_goal],[11.99,_goal],[12,[]],[60,[]]];
	[[_u,_u,_original,_stamp] call bcombat_fnc_chase_point,[],"mismatched actor"] call BCT_assertEqual;
	isNil {
		private _spent = +_original;
		_spent set [5,true];
		_u setVariable ["bcombat_last_sight",_spent];
		[_u] call bcombat_fnc_observe_focus;
		[_u getVariable "bcombat_last_sight",_spent,"same sight cannot rearm"] call BCT_assertEqual;
		[[_u,_e,_spent,time] call bcombat_fnc_chase_point,[],"consumed sight"] call BCT_assertEqual;
	};
	[[{
		[_u] call bcombat_fnc_observe_focus;
		private _s = _u getVariable ["bcombat_last_sight",[]];
		(_s param [2,-1]) > _stamp && {!(_s param [5,true])}
	},5] call BCT_waitUntil,"newer personal sight rearms"] call BCT_assertTrue;
	[[{(_peer targetKnowledge _e) select 0},6] call BCT_waitUntil,"seeing groupmate provided a report"] call BCT_assertTrue;
	_peer doTarget _e;
	private _report = _peer targetKnowledge _e;
	diag_log text format ["screened peer %1",_report];
	[[_peer,_e] call bcombat_fnc_is_visible,"peer has no current view"] call BCT_assertFalse;
	[(_report select 2) <= 0,"peer had no sight of its own"] call BCT_assertTrue;
	[_peer] call bcombat_fnc_observe_focus;
	[(_peer getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"group report cannot become personal sight"] call BCT_assertEqual;
	private _other = [east,[5570,4414,0]] call BCT_spawnUnit;
	_other disableAI "ALL";
	_u doTarget _other;
	[[{assignedTarget _u == _other},3] call BCT_waitUntil,"changed focus"] call BCT_assertTrue;
	[_u,_e,1] call bcombat_fnc_observe_focus;
	[(_u getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"old engagement sees a switch without donating its view"] call BCT_assertEqual;
	_u setVariable ["bcombat_last_sight",+_original];
	[_u] call bcombat_fnc_observe_focus;
	[(_u getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"switch invalidates old focus"] call BCT_assertEqual;
	[[_other]] call BCT_cleanup;
	_u doTarget _e;
	isNil {
		_u setVariable ["bcombat_last_sight",+_original];
		(group _u) ignoreTarget [_e,true];
		[_u] call bcombat_fnc_observe_focus;
		(group _u) ignoreTarget [_e,false];
		_u reveal [_e,4];
		[_u] call bcombat_fnc_observe_focus;
		[(_u getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"unignore and boost do not restore sight"] call BCT_assertEqual;
		private _sides = bcombat_allowed_sides;
		private _enabled = bcombat_enable;
		{
			_u setVariable ["bcombat_last_sight",+_original];
			bcombat_enable = _x;
			bcombat_allowed_sides = [east];
			call bcombat_fnc_maintenance_release_out_of_scope;
			bcombat_enable = _enabled;
			bcombat_allowed_sides = _sides;
			[_u] call bcombat_fnc_observe_focus;
			[(_u getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"no reuse after disable or exclusion"] call BCT_assertEqual;
		} forEach [false,true];
		_u setVariable ["bcombat_last_sight",+_original];
		_u setVariable ["BIS_fnc_moduleRemoteControl_owner",_e];
		[_u] call bcombat_fnc_observe_focus;
		_u setVariable ["BIS_fnc_moduleRemoteControl_owner",nil];
		[(_u getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"takeover"] call BCT_assertEqual;
	};
	_u setVariable ["bcombat_last_sight",+_original];
	// These fractional stamps round down when the deadline is converted back to an age.
	private _trialSight = +_original;
	{
		_trialSight set [2, _x];
		private _deadline = _x + 12;
		[[_u,_e,_trialSight,_deadline - 0.01] call bcombat_fnc_chase_point,_goal,"search valid before deadline"] call BCT_assertEqual;
		[[_u,_e,_trialSight,_deadline] call bcombat_fnc_chase_point,[],format ["search expires at deadline for sight %1",_x]] call BCT_assertEqual;
		[[_u,_e,_trialSight,_deadline + 0.01] call bcombat_fnc_chase_point,[],"search expired after deadline"] call BCT_assertEqual;
	} forEach [5.002, 15.001, 29.002, 60.004, 120.003];

	_u setDamage 1;
	[[{isNil {_u getVariable "bcombat_last_sight"}},2] call BCT_waitUntil,"death retires local sight"] call BCT_assertTrue;
};
bcombat_fnc_maintenance_tick = _sweep;
[[_u,_e,_peer,_wall]] call BCT_cleanup;
