// Run the same physical checks on the machine that owns the AI.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } },10,0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
BCT_strideReply = nil;
[[], {
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	call compile preprocessFileLineNumbers "tests\test_cover_stride.sqf";
	BCT_strideReply = [clientOwner,BCT_currentFailures];
	publicVariableServer "BCT_strideReply";
}] remoteExec ["spawn",owner HC1];
[[{ !isNil "BCT_strideReply" },72,0.2] call BCT_waitUntil,"HC returned running orders"] call BCT_assertTrue;
if (!isNil "BCT_strideReply") then {
	[BCT_strideReply,[owner HC1,[]],"HC passed running orders"] call BCT_assertEqual;
};
BCT_strideReply = nil;
