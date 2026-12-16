// Repeat at steady HC ownership. Transfer during a pending launch is covered
// separately by test_hc_locality.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
BCT_routeReply = nil;
[[], {
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	private _count = call compile preprocessFileLineNumbers "tests\test_cover_launch_waypoints.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_peer.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_followers.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_order_gap.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_replan.sqf";
	BCT_routeReply = [clientOwner, _count, BCT_currentFailures];
	publicVariableServer "BCT_routeReply";
}] remoteExec ["spawn", owner HC1];
[[{ !isNil "BCT_routeReply" }, 180, 0.2] call BCT_waitUntil, "HC returned waypoint results"] call BCT_assertTrue;
if (!isNil "BCT_routeReply") then {
	[BCT_routeReply, [owner HC1, 36, []], "HC owned and passed waypoint, paired and reconsidered departures"] call BCT_assertEqual;
};
BCT_routeReply = nil;
