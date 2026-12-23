// Runs skill_echo.sqf on the server and, when one is connected, on a Headless Client for soldiers local to it.
private _report = {
	params ["_machine", "_result"];
	diag_log text format ["[BCOMBAT_TEST] INFO echo %1 fps=%2", _machine, (_result select 0) toFixed 1];
	{ diag_log text format ["[BCOMBAT_TEST] INFO echo %1 %2", _machine, _x] } forEach (_result select 1);
};
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
["server", [[2000, 2000, 0], 20] call compile preprocessFileLineNumbers "tests\skill_echo.sqf"] call _report;
if (_hc) then {
	BCT_seHC = nil;
	[[], {
		BCT_seHC = [[2000, 3000, 0], 20] call compile preprocessFileLineNumbers "tests\skill_echo.sqf";
		publicVariableServer "BCT_seHC";
	}] remoteExec ["spawn", owner HC1];
	[[{ !isNil "BCT_seHC" }, 240, 0.5] call BCT_waitUntil, "the Headless Client reported"] call BCT_assertTrue;
	if (!isNil "BCT_seHC") then { ["client", BCT_seHC] call _report };
};
