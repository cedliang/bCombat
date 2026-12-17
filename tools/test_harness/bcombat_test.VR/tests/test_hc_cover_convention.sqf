// Repeat at steady HC ownership. Transfer during a pending launch is covered
// separately by test_hc_locality.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
BCT_soloReply = nil;
[[], {
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_followers.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_convention.sqf";
	BCT_soloReply = [clientOwner, BCT_currentFailures];
	publicVariableServer "BCT_soloReply";
}] remoteExec ["spawn", owner HC1];
[[{ !isNil "BCT_soloReply" }, 85, 0.2] call BCT_waitUntil, "HC returned solo and paired results"] call BCT_assertTrue;
if (!isNil "BCT_soloReply") then {
	[BCT_soloReply, [owner HC1, []], "HC passed solo and paired checks"] call BCT_assertEqual;
};
BCT_soloReply = nil;
