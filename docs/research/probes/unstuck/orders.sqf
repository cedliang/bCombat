private _ahead = objNull;
sleep 0.45;
{
	private _label = (_x getVariable "BCR_lane") select 0;
	if (_label == "release") then { _cover = _x };
	if (_label == "ahead") then { _ahead = _x } else {
		if !(_x in BCR_late) then { _x call BCR_order };
	};
} forEach BCR_lanes;
private _planned = [{
	currentCommand _cover == "MOVE" && { (expectedDestination _cover) param [1,""] == "LEADER PLANNED" }
}, 1.8, 0.02] call BCT_waitUntil;
private _spot = ((_cover getVariable "BCR_lane") select 1) vectorAdd [4 * BCR_sign, 6, 0];
private _started = _planned && {
	[_cover, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_spot, objNull, 2]]] call bcombat_fnc_task_set
};
[_cover, "task", [_planned, _started]] call BCR_snapshot;
[_started, "cover dispatch"] call BCT_assertTrue;
waitUntil { time >= _anchor + bcombat_features_clock - 0.08 };
_ahead call BCR_order;
