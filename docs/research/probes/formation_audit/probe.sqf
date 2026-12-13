// Temporary mission-only wrapper. The ordinary paired formation fixture runs unedited.
if (_hc || _mode != "normal" || !(_case in ["trace_wall_A","trace_wall_B","bypass_wall_A","bypass_wall_B"])) exitWith { false };
private _parts = _case splitString "_";
BCR_saved = bcombat_fnc_unstuck_unit;
BCR_bypass = (_parts select 0) == "bypass";
BCR_rows = [];
BCR_calls = 0;
BCR_snapshot = {
	params ["_a","_label","_info"];
	private _members = units group _a;
	private _plan = expectedDestination _a;
	private _state = _members apply {
		[_members find (formationLeader _x),_members find (formLeader _x),currentCommand _x,unitReady _x]
	};
	BCR_rows pushBack ["visit",BCR_calls,_label,time,diag_frameNo,netId _a,_members find _a,
		_members apply { netId _x },_members find (leader _a),local _a,alive _a,
		_plan param [1,""],if (_plan isEqualTo []) then { -1 } else { _a distance (_plan select 0) },
		velocity _a,_state,_info];
};
call compile preprocessFileLineNumbers "trace.sqf";
bcombat_fnc_unstuck_unit = {
	private _actor = _this select 0;
	if (side _actor != west || { count units group _actor != 4 }) exitWith { _this call BCR_saved };
	BCR_calls = BCR_calls + 1;
	[_actor,"entry",[]] call BCR_snapshot;
	if (!BCR_bypass) then { _this call BCR_body };
	[_actor,"exit",[]] call BCR_snapshot;
};
private _travel = {
	private _case = "combat_wall_" + (_parts select 2);
	call compile preprocessFileLineNumbers "travel.sqf"
};
private _ok = call _travel;
bcombat_fnc_unstuck_unit = BCR_saved;
private _restored = bcombat_fnc_unstuck_unit isEqualTo BCR_saved;
["audit",BCR_bypass,BCR_calls,_restored] call BCR_log;
{ _x call BCR_log } forEach BCR_rows;
_ok && _restored && BCR_calls > 0
