// Each subject is the second actor, initially held with doStop. Its leader
// gets the same maintenance as usual, including on a bypassed subject's team.
sleep 0.45;
{
	private _leader = leader _x;
	private _label = (_x getVariable "BCR_lane") select 0;
	private _request = switch (_label) do {
		case "leaderStop": { doStop _leader; -1 };
		case "leaderNear": { 9 };
		case "leaderFar";
		case "spaced";
		case "prior": { 42 };
		default { 0 };
	};
	if (_request > 0) then {
		_leader doMove ((getPosATL _leader) vectorAdd [0, -_request, 0]);
	};
	[_x, "partner", [netId _leader, local _leader, [_leader] call bcombat_fnc_is_ai_unit,
		_x distance _leader, _request, currentCommand _leader, (units group _x) isEqualTo [_leader, _x]]] call BCR_snapshot;
	if (_label == "prior") then { _x call BCR_order };
} forEach BCR_lanes;
waitUntil { time >= _anchor + bcombat_features_clock - 0.16 };
{
	if (((_x getVariable "BCR_lane") select 0) != "prior") then { _x call BCR_order };
} forEach BCR_lanes;
