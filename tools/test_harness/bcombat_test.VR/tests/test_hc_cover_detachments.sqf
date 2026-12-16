// Run the same physical checks on the machine that owns the AI.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } },10,0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
BCT_rolesReply = nil;
[[], {
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_detachments.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_anchor_order.sqf";
	BCT_rolesReply = [clientOwner,BCT_currentFailures];
	publicVariableServer "BCT_rolesReply";
}] remoteExec ["spawn",owner HC1];
[[{ !isNil "BCT_rolesReply" },85,0.2] call BCT_waitUntil,"HC returned three-member assignments"] call BCT_assertTrue;
if (!isNil "BCT_rolesReply") then {
	[BCT_rolesReply,[owner HC1,[]],"HC passed three-member assignments"] call BCT_assertEqual;
};
BCT_rolesReply = nil;
