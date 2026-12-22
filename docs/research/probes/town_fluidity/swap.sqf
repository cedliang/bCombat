// Mission-only changes. Stock arms get counters. The diagnostic arms add or remove the two recovery helpers on test soldiers.
if (TF_loaded) then {
	private _helper = !(TF_arm in ["v125_nohelper"]);
	private _prototype = TF_arm select [0, 2] == "p_";
	private _refresh = !isNil "bcombat_fnc_try_refresh_formation" && { !(TF_arm in ["combined_neither", "combined_oldonly"]) } && { !_prototype };
	if (!_helper) then { bcombat_fnc_unstuck_unit = {} };
	if (TF_arm in ["combined_helper", "combined_oldonly", "combined_leader"]) then { call compile preprocessFileLineNumbers "helper125.sqf" };
	if (!_refresh && { !isNil "bcombat_fnc_try_refresh_formation" }) then { bcombat_fnc_try_refresh_formation = { false } };
	private _n = ["bcombat_fnc_unstuck_unit", [
		["_unit doFollow _follow;", " [_unit, ""follow"", _follow] call TF_order;"],
		["_unit doMove _destPos;", " [_unit, ""move"", _destPos] call TF_order;"],
		["_unit doFollow _fl;", " [_unit, ""follow"", _fl] call TF_order;"]
	]] call TF_noteOrders;
	[_n, [0, 4] select _helper, "recovery helper commands found"] call BCT_assertEqual;
	// The old helper for squad leaders alone.
	if (TF_arm == "combined_leader") then {
		TF_old = bcombat_fnc_unstuck_unit;
		bcombat_fnc_unstuck_unit = { params ["_unit"]; if (_unit == leader _unit) then { _this call TF_old } };
	};
	private _r = ["bcombat_fnc_try_refresh_formation", [["_unit doFollow (leader _unit);", " [_unit, ""refresh"", leader _unit] call TF_order;"]]] call TF_noteOrders;
	[_r, parseNumber _refresh, "refresh command found"] call BCT_assertEqual;
	// Two arms leave the switch into COMBAT to the engine's own AUTOCOMBAT. The others log each time bCombat orders it.
	if (TF_arm in ["v125_nocall", "combined_nocall"]) then { bcombat_fnc_danger = {} };
	private _a = ["bcombat_fnc_danger", [["_grp setBehaviour ""COMBAT"";", " [_unit, ""alarm"", _unit] call TF_order;"]]] call TF_noteOrders;
	[_a, parseNumber !(TF_arm in ["v125_nocall", "combined_nocall"]), "COMBAT order found"] call BCT_assertEqual;
	if (TF_arm == "strides_rest") then { bcombat_stride_leader_pause = 1e6 };
	if (TF_arm == "strides_20") then { bcombat_stride_leader_pause = 20 };
	if ("_paths" in TF_arm) then { call compile preprocessFileLineNumbers "paths.sqf" };
	if (_prototype) then { call compile preprocessFileLineNumbers "fluid.sqf" };
	bcombat_degradation_distance = -1;
	if (!isNil "bcombat_danger_max_distance") then { bcombat_danger_max_distance = -1 };
	if (!isNil "bcombat_player_positions_until") then { bcombat_player_positions_until = -1 };
};
