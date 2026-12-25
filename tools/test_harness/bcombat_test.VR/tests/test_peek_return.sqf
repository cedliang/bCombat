// Real task issue and cleanup. Long screened steps leave time to change
// one order. The benchmark repeats normal three-metre initiative shifts.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _hops = bcombat_allow_driven_movement;
bcombat_allow_driven_movement = false;
private _pending = ["before","cancel","stop"];
private _returning = ["spent","mid","sameMid","veto","once","sibling","parallel"];
private _private = ["same","near","edge"];
private _withdraw = ["leader","group","player","control","lock","masked","dead","scope","newStop"];
private _lanes = _pending + _returning + _private + _withdraw + ["look","member"];
private _all = [];
private _actors = createHashMap;
private _start = {
	params ["_u"];
	[_u,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,
		[_u getVariable "step",_u getVariable "enemy","Middle",eyePos (_u getVariable "enemy")]] call bcombat_fnc_task_set
};
private _planned = {
	params ["_u","_point"];
	currentCommand _u == "MOVE" && { (expectedDestination _u) select 1 == "LEADER PLANNED" }
		&& { ((expectedDestination _u) select 0) distance2D _point < 0.1 }
};
private _cover = {
	params ["_u"];
	private _pos = getPosATL _u vectorAdd [-8,0,0];
	[[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_pos,objNull,2]]] call bcombat_fnc_task_set,
		"cover admitted"] call BCT_assertTrue;
};
{
	private _base = [860 + 85 * _forEachIndex,5970,0];
	private _pair = [_base] call BCT_screened;
	_pair params ["_u","_t"];
	(group _u) setCombatMode "BLUE";
	(group _u) enableAttack false;
	_u disableAI "AUTOTARGET";
	_all append _pair;
	_u setVariable ["step",_base vectorAdd [0,-40,0]];
	_u setVariable ["enemy",_t];
	_actors set [_x,_u];
	if (_x in _returning || { _x in ["leader","member"] }) then {
		private _mates = [];
		{
			private _mate = (group _u) createUnit ["B_Soldier_F",_base vectorAdd _x,[],0,"NONE"];
			{ _mate disableAI _x; } forEach ["FIREWEAPON","AUTOTARGET","FSM"];
			_mates pushBack _mate;
		} forEach [[-6,-6,0],[8,-4,0],[29,-8,0],[-25,-6,0],[14,1,0]];
		_all append _mates;
		_u setVariable ["mates",_mates];
		(group _u) selectLeader _u;
	};
} forEach _lanes;
private _walking = _lanes - _pending - ["member"];
[[{ _lanes findIf { !unitReady (_actors get _x) } < 0 },4] call BCT_waitUntil,"all actors ready"] call BCT_assertTrue;
{
	private _u = _actors get _x;
	isNil {
		_u setVariable ["bcombat_stance","Middle"];
		[[_u] call _start,_x + " peek admitted"] call BCT_assertTrue;
		if (_x in _pending) then {
			if (_x == "stop") then { doStop _u; } else { _u doMove (_u getVariable "step"); };
			if (_x == "cancel") then { [_u] call bcombat_fnc_task_clear; };
		};
	};
} forEach (_lanes - ["member"]);
[[{ _walking findIf {
	private _u = _actors get _x;
	!([_u,_u getVariable "step"] call _planned && { [_u] call bcombat_fnc_owner_has_peek })
} < 0 },2,0.02] call BCT_waitUntil,"actual local steps planned"] call BCT_assertTrue;
{
	private _u = _actors get _x;
	private _mates = _u getVariable "mates";
	doStop (_mates select 1);
	doStop (_mates select 4);
	(_mates select 2) doMove (_u getPos [110,90]);
	(_mates select 3) doMove (_u getPos [110,270]);
} forEach _returning;
[[{ _returning findIf {
	private _mates = (_actors get _x) getVariable "mates";
	currentCommand (_mates select 1) != "STOP" || { currentCommand (_mates select 4) != "STOP" }
} < 0 },1,0.02] call BCT_waitUntil,"two stopped members"] call BCT_assertTrue;
{
	private _u = _actors get _x;
	{ ((_u getVariable "mates") select _x) doFollow _u; } forEach [1,4];
	[[_u] call bcombat_fnc_owner_has_peek,_x + " sibling clears spare the leader"] call BCT_assertTrue;
} forEach _returning;
{
	private _u = _actors get _x;
	[[_u] call bcombat_fnc_has_task,_x + " no pending task"] call BCT_assertFalse;
	[isNil { _u getVariable "bcombat_debug_last_move" },_x + " no actual issue"] call BCT_assertTrue;
	[_u getVariable ["bcombat_stance",""],"Middle",_x + " never owned this stance"] call BCT_assertEqual;
	if (_x == "stop") then {
		[currentCommand _u,"STOP","pre-launch Stop stays"] call BCT_assertEqual;
	} else {
		[[_u,_u getVariable "step"] call _planned,_x + " pre-launch replacement stays"] call BCT_assertTrue;
	};
} forEach _pending;
{
	private _u = _actors get _x;
	private _p = (_u getVariable "step") vectorAdd [_forEachIndex,0,0];
	_u setVariable ["private",_p];
	_u doMove _p;
	[[_u] call bcombat_fnc_owner_has_peek,_x + " personal clear inside doMove breaks continuity"] call BCT_assertFalse;
} forEach (_private + ["look"]);
{
	private _u = _actors get _x;
	isNil {
		switch (_x) do {
			case "leader": {
				(group _u) selectLeader ((_u getVariable "mates") select 0);
				(group _u) selectLeader _u;
			};
			case "group": { [_u] joinSilent group (_actors get "before"); };
			case "dead": { _u setDamage 1; };
			case "lock": { _u disableAI "PATH"; };
			case "control": { _u setVariable ["BIS_fnc_moduleRemoteControl_owner",_u getVariable "enemy"]; };
			case "newStop": { doStop _u; };
			case "scope": {
				private _allowed = bcombat_allowed_units;
				bcombat_allowed_units = allUnits - [_u];
				call bcombat_fnc_maintenance_release_out_of_scope;
				bcombat_allowed_units = _allowed;
			};
			case "player";
			case "masked": {
				private _key = ["bcombat_fnc_is_player_led","bcombat_fnc_in_engine_attack"] select (_x == "masked");
				private _original = missionNamespace getVariable _key;
				missionNamespace setVariable [_key,{ true }];
				[_u] call bcombat_fnc_task_clear;
				missionNamespace setVariable [_key,_original];
			};
		};
		[_u] call bcombat_fnc_task_clear;
		[[_u] call bcombat_fnc_owner_has_peek,_x + " interrupted authority withdrawn"] call BCT_assertFalse;
		[([_u,"peek"] call bcombat_fnc_owner_log_last) param [4,""],"none",_x + " no cleanup command"] call BCT_assertEqual;
	};
} forEach _withdraw;
[[{ _returning findIf {
	private _u = _actors get _x;
	private _mates = _u getVariable "mates";
	formLeader (_mates select 1) != _u || { formLeader (_mates select 4) != _u }
} < 0 },1.5,0.02] call BCT_waitUntil,"two members rejoin each leader"] call BCT_assertTrue;
[[{ _private findIf {
	private _u = _actors get _x;
	!([_u,_u getVariable "private"] call _planned)
} < 0 },1,0.02] call BCT_waitUntil,"settled private replacements"] call BCT_assertTrue;
{ [_actors get _x] call _cover; } forEach _private;
{
	private _u = _actors get _x;
	isNil {
		private _step = _u getVariable "step";
		if (_x in ["sibling","parallel"]) exitWith {
			((_u getVariable "mates") select 1) doMove (_u getPos [120,90]);
			if (_x == "parallel") then { _u doMove _step; };
		};
		private _handle = (_u getVariable ["bcombat_task",[]]) param [0,scriptNull];
		if (_x == "once") then {
			[_u,_handle] call bcombat_fnc_task_peek_stop_walk;
			[_u] call bcombat_fnc_task_clear;
			[{ (_x select 1) == "peek" && { (_x select 4) == "doFollow self" } } count ([_u] call BCT_ownerEntries),1,
				"walk exit and cleanup release once"] call BCT_assertEqual;
		} else {
			[_u] call _cover;
		};
		[[_u,_step] call _planned && { [_u] call bcombat_fnc_owner_has_peek },_x + " surviving plan after self-follow"] call BCT_assertTrue;
		switch (_x) do {
			case "mid": { _u doMove (_step vectorAdd [90,0,0]); };
			case "sameMid": { _u doMove _step; };
			case "veto": { _u disableAI "PATH"; };
			case "once": { _u doMove _step; };
		};
	};
} forEach _returning;
private _sibling = _actors get "sibling";
private _parallel = _actors get "parallel";
[[{ !([_parallel] call bcombat_fnc_owner_has_peek) },1,0.02] call BCT_waitUntil,
	"concurrent member order cannot hide a same-point personal replacement"] call BCT_assertTrue;
[[_parallel,_parallel getVariable "step"] call _planned,"private step preserved after concurrent orders"] call BCT_assertTrue;
[[_sibling] call bcombat_fnc_owner_has_peek,"one sibling peeling off leaves leader evidence intact"] call BCT_assertTrue;
[_sibling] call bcombat_fnc_task_clear;
private _spent = _actors get "spent";
[[{ ([_spent] call bcombat_fnc_cover_hold) isNotEqualTo [] },3,0.02] call BCT_waitUntil,"first detour claimed"] call BCT_assertTrue;
[([_spent] call bcombat_fnc_cover_hold) param [2,[]],[],"spent peek never captured"] call BCT_assertEqual;
[([_spent,"peek"] call bcombat_fnc_owner_log_last) param [2,""],"retired","confirmed issue consumed at claim"] call BCT_assertEqual;
[[{ ["veto","mid","look"] findIf { [_actors get _x] call bcombat_fnc_has_task } < 0 },1.5] call BCT_waitUntil,
	"refusals and private replacement leave no look running"] call BCT_assertTrue;
private _mid = _actors get "mid";
[[_mid,(_mid getVariable "step") vectorAdd [90,0,0]] call _planned,"private order between admission and issue"] call BCT_assertTrue;
[isNil { (_actors get "look") getVariable "bcombat_peek_watch" },"no watch after losing the step"] call BCT_assertTrue;
[currentCommand (_actors get "newStop"),"STOP","new Stop survives cleanup"] call BCT_assertEqual;
{
	private _u = _actors get _x;
	[[_u] call bcombat_fnc_owner_has_peek,_x + " no surviving evidence"] call BCT_assertFalse;
	[[_u,"move"] call bcombat_fnc_owner_holds,_x + " no claim after refusal"] call BCT_assertFalse;
} forEach ["veto","once","mid"];
// A member's personal issue can be checked directly without granting it
// permission to step out of its slot through the initiative picker.
private _member = ((_actors get "member") getVariable "mates") select 0;
private _p = _member getPos [45,180];
isNil { [_member,scriptNull,_p] call bcombat_fnc_owner_peek_move; };
[[{ [_member,_p] call _planned },2] call BCT_waitUntil,"member step planned"] call BCT_assertTrue;
[[_member,scriptNull] call bcombat_fnc_task_peek_stop_walk,"member cleanup allowed once"] call BCT_assertTrue;
[[_member] call bcombat_fnc_owner_has_peek,"member cannot leave a spent leader step"] call BCT_assertFalse;
// A same-point order between admission and launch can still be replanning
// when checked. Only a recorded launch veto with the personal Move intact
// can bypass the hold. Settled private orders must always take the detour.
private _replay = +_private;
private _late = _actors get "sameMid";
[[{ !([_late] call bcombat_fnc_has_task) || { [_late,"move"] call bcombat_fnc_owner_holds } },3] call BCT_waitUntil,
	"late replacement reached the launch decision"] call BCT_assertTrue;
private _outcome = [_late,"cover"] call bcombat_fnc_owner_log_last;
if ((_outcome param [2,""]) == "abandoned" && { (_outcome param [5,""]) == "new order before launch" }) then {
	private _point = _late getVariable "step";
	[[_late,"move"] call bcombat_fnc_owner_holds,"veto leaves no claim"] call BCT_assertFalse;
	[(_outcome select 4) == "none" && { ([_late] call BCT_ownerEntries) findIf { (_x select 1) == "cover" && { (_x select 2) == "moving" } } < 0 },
		"veto never issued the diversion"] call BCT_assertTrue;
	[[{ [_late,_point] call _planned || { _late distance2D _point <= 1.5 } },3] call BCT_waitUntil,
		"late private order intact after launch veto"] call BCT_assertTrue;
} else {
	_replay pushBack "sameMid";
};
diag_log format ["[BCOMBAT_TEST] INFO peek late replacement at launch %1",_outcome];
[[{ _replay findIf {
	private _u = _actors get _x;
	!([_u] call bcombat_fnc_cover_owns_stop) || { [_u] call bcombat_fnc_has_task } || { currentCommand _u != "STOP" }
} < 0 },14] call BCT_waitUntil,"private holds reached"] call BCT_assertTrue;
{
	private _u = _actors get _x;
	private _expected = _u getVariable ["private",_u getVariable "step"];
	[([_u] call bcombat_fnc_cover_hold) param [2,[]],_expected,_x + " actual private point captured"] call BCT_assertEqual;
	[_u,time - 2,time - 1] call bcombat_fnc_cover_hold_begin;
	[_u] call bcombat_fnc_task_rejoin;
	[([_u,"cover"] call bcombat_fnc_owner_log_last) param [4,""],"doMove prior move",_x + " personal replay"] call BCT_assertEqual;
} forEach _replay;
[[{ _replay findIf {
	private _u = _actors get _x;
	!([_u,_u getVariable ["private",_u getVariable "step"]] call _planned)
} < 0 },3] call BCT_waitUntil,"private plans actually resumed"] call BCT_assertTrue;
[[{ !([_spent] call bcombat_fnc_has_task) },11] call BCT_waitUntil,"first detour completed"] call BCT_assertTrue;
[[_spent,"move"] call bcombat_fnc_owner_holds,"free arrival releases without a private hold"] call BCT_assertFalse;
[_spent] call _cover;
[[{ [_spent,"move"] call bcombat_fnc_owner_holds },3,0.02] call BCT_waitUntil,"second detour starts"] call BCT_assertTrue;
[([_spent] call bcombat_fnc_cover_hold) param [2,[]],[],"second detour cannot inherit a spent step"] call BCT_assertEqual;
[_spent] call bcombat_fnc_task_clear;
[_all] call BCT_cleanup;
bcombat_allow_driven_movement = _hops;
call BCT_endEvidence;
