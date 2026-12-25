// An order ends the fire pause of a soldier who lives on the headless client, where orders and waypoints reach him the same way.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
BCT_orderPauseReply = nil;
[[["doMove", "commandMove", "player", "added", "edited", "squad", "none", "speed0"], [5200, 9800, 0]], {
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	BCT_orderPauseReply = _this call compile preprocessFileLineNumbers "tests\order_pause_fixture.sqf";
	publicVariableServer "BCT_orderPauseReply";
}] remoteExec ["spawn", owner HC1];
[[{ !isNil "BCT_orderPauseReply" }, 60, 0.2] call BCT_waitUntil, "HC replied"] call BCT_assertTrue;
if (!isNil "BCT_orderPauseReply") then { { _x call BCT_assertTrue; } forEach BCT_orderPauseReply; };
BCT_orderPauseReply = nil;
