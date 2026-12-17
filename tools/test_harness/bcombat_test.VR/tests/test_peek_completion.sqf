// Use the real task, its reservation and command observer. Force an early
// sweep and the less common member stop result separately.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _actors = createHashMap;
private _all = [];
private _lanes = ["sweep","fire","watch","replace","native"];
{
	private _base = [900 + _forEachIndex * 290,6000,0];
	private _pair = [_base] call BCT_screened;
	_pair params ["_u","_target"];
	_all append _pair;
	_u disableAI "AUTOTARGET";
	(group _u) enableAttack false;
	if (_x != "sweep") then {
		private _leader = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [-6,-4,0],[],0,"NONE"];
		{ _leader disableAI _x; } forEach ["PATH","AUTOTARGET","FIREWEAPON","FSM"];
		(group _u) selectLeader _leader;
		_all pushBack _leader;
	};
	_u setVariable ["BCT_lane",_x];
	_u setVariable ["BCT_target",_target];
	_u setVariable ["BCT_step",_base vectorAdd [0,-40,0]];
	_actors set [_x,_u];
} forEach _lanes;
[[{ _lanes findIf { currentCommand (_actors get _x) != "" } < 0 },4] call BCT_waitUntil,"empty starting commands"] call BCT_assertTrue;

// Also check an exit before a plan can be confirmed. It cannot leave a
// spent step for a later cover task, nor stop the pending command.
private _pending = [west,[2600,6000,0]] call BCT_spawnUnit;
_all pushBack _pending;
[[_pending] call BCT_waitUnitInit,"pending actor ready"] call BCT_assertTrue;
isNil {
	[_pending,scriptNull,[2600,5950,0]] call bcombat_fnc_owner_peek_move;
	[(expectedDestination _pending) select 1,"DoNotPlan","pending fixture before first plan"] call BCT_assertEqual;
	[[_pending,scriptNull] call bcombat_fnc_task_peek_stop_walk,"no authority before plan"] call BCT_assertFalse;
	[[_pending] call bcombat_fnc_owner_has_peek,"cancelled issue discarded"] call BCT_assertFalse;
	[currentCommand _pending,"MOVE","unconfirmed walk not stopped"] call BCT_assertEqual;
};

BCT_savedShift = bcombat_fnc_initiative_shift_free;
BCT_savedIssue = bcombat_fnc_owner_peek_move;
BCT_savedStop = bcombat_fnc_task_peek_stop_walk;
BCT_savedSet = bcombat_fnc_task_set;
// Isolate member execution from the picker's formation-slot exclusion.
bcombat_fnc_initiative_shift_free = {
	((_this select 0) getVariable ["BCT_lane",""]) in ["fire","watch","replace","native"] || { _this call BCT_savedShift }
};
bcombat_fnc_owner_peek_move = {
	_this call BCT_savedIssue;
	private _u = _this select 0;
	if (_u getVariable ["BCT_lane",""] == "sweep") then {
		[(expectedDestination _u) select 1,"DoNotPlan","sweep before first plan"] call BCT_assertEqual;
		call (BCT_evidenceSaved select 0);
		[[_u] call bcombat_fnc_owner_has_peek,"sweep preserves the pending step"] call BCT_assertTrue;
		[[_u] call bcombat_fnc_owner_peek_intact,"pending step cannot be spent"] call BCT_assertFalse;
		_u setVariable ["BCT_swept",true];
	};
};
bcombat_fnc_task_peek_stop_walk = {
	if (canSuspend) exitWith { [bcombat_fnc_task_peek_stop_walk,_this] call CBA_fnc_directCall };
	params ["_u","_handle"];
	// Arma generally detaches a moving member. Exercise the other exit
	// explicitly with the real end check and real move to the soldier's feet.
	if !(_u getVariable ["BCT_lane",""] in ["fire","watch","replace"]) exitWith { _this call BCT_savedStop };
	if !([_u,_handle] call bcombat_fnc_owner_end_peek) exitWith { false };
	[_u != leader _u,"member at exit"] call BCT_assertTrue;
	_u doMove (ASLToAGL (getPosASL _u));
	_u setVariable ["BCT_exit",[canSuspend,currentCommand _u]];
	true
};
bcombat_fnc_task_set = {
	private _ok = _this call BCT_savedSet;
	_this params ["_u","_task"];
	if (_task == "bcombat_fnc_task_fire" && { _ok } && { (_this select 3) select 0 == (_u getVariable ["BCT_target",objNull]) }) then {
		_u setVariable ["BCT_fire",true];
	};
	_ok
};
{
	private _u = _actors get _x;
	private _target = _u getVariable "BCT_target";
	[[_u,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,[_u getVariable "BCT_step",_target,"Middle",eyePos _target]]
		call bcombat_fnc_task_set,_x + " admitted"] call BCT_assertTrue;
} forEach _lanes;
[[{ _lanes findIf {
	private _u = _actors get _x;
	!([_u] call bcombat_fnc_owner_has_peek) || { (expectedDestination _u) select 1 != "LEADER PLANNED" }
} < 0 },3,0.02] call BCT_waitUntil,"live walks reach first plan"] call BCT_assertTrue;
[(_actors get "sweep") getVariable ["BCT_swept",false],"real sweep exercised"] call BCT_assertTrue;
private _show = {
	private _target = _this getVariable "BCT_target";
	_target setPosATL ((getPosATL _this) vectorAdd [8,6,0]);
};
{ (_actors get _x) call _show; } forEach ["fire","native"];
{
	private _u = _actors get _x;
	[[{ _u getVariable ["BCT_fire",false] },3] call BCT_waitUntil,_x + " visible target admitted to fire"] call BCT_assertTrue;
} forEach ["fire","native"];
private _replace = _actors get "replace";
private _watch = _actors get "watch";
private _sweep = _actors get "sweep";
[[{ [_watch,_replace,_sweep] findIf { !(_x getVariable ["bcombat_peek_watch",false]) } < 0 },8,0.03] call BCT_waitUntil,
	"timeout leads to a look after the sweep and both member stops"] call BCT_assertTrue;
private _east = getPosATL _replace vectorAdd [80,0,0];
_replace doMove _east;
_replace call _show;
// Leave time for at least one normal watch poll after the immediate handoff.
sleep 0.55;
[_watch getVariable ["bcombat_peek_watch",false],"owned look survives member stop settling"] call BCT_assertTrue;
_watch call _show;
[[{ _watch getVariable ["BCT_fire",false] },2] call BCT_waitUntil,"new sight during member look reaches fire"] call BCT_assertTrue;
[[{ !([_replace] call bcombat_fnc_has_task) && { ((expectedDestination _replace) select 0) distance2D _east < 0.1 } },3] call BCT_waitUntil,
	"personal replacement cancels watch and keeps its point"] call BCT_assertTrue;
[_replace getVariable ["BCT_fire",false],"no handoff over later Move"] call BCT_assertFalse;
{
	private _u = _actors get _x;
	[_u getVariable ["BCT_exit",[]],[false,"MOVE"],_x + " ends inside the handoff with MOVE still visible"] call BCT_assertEqual;
	[[_u] call bcombat_fnc_owner_has_peek,_x + " member leaves no spent leader evidence"] call BCT_assertFalse;
} forEach ["fire","watch","replace"];
{
	private _u = _actors get _x;
	diag_log format ["[BCOMBAT_TEST] INFO peek completion %1 member %2 command %3 exit %4 fire %5 log %6",_x,_u != leader _u,currentCommand _u,_u getVariable ["BCT_exit",[]],_u getVariable ["BCT_fire",false],[_u] call BCT_ownerEntries];
} forEach _lanes;
bcombat_fnc_initiative_shift_free = BCT_savedShift;
bcombat_fnc_owner_peek_move = BCT_savedIssue;
bcombat_fnc_task_peek_stop_walk = BCT_savedStop;
bcombat_fnc_task_set = BCT_savedSet;
BCT_savedShift = nil;
BCT_savedIssue = nil;
BCT_savedStop = nil;
BCT_savedSet = nil;
{ [_actors get _x] call bcombat_fnc_task_clear; } forEach _lanes;
[_all] call BCT_cleanup;
call BCT_endEvidence;
