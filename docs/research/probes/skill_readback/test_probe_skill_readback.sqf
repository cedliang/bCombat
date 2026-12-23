// Runs skill_readback.sqf on the server and, when one is connected, on a Headless Client for soldiers local to it.
private _report = {
	params ["_machine", "_result"];
	_result params ["_fps", "_events", "_rows", "_traces"];
	diag_log text format ["[BCOMBAT_TEST] INFO readback %1 fps=%2 suppressed_events=%3 rows=%4", _machine, _fps toFixed 1, _events, count _rows];
	{ diag_log text format ["[BCOMBAT_TEST] INFO readback %1 row %2", _machine, _x joinString " "] } forEach _rows;
	{ diag_log text format ["[BCOMBAT_TEST] INFO readback %1 trace %2 %3", _machine, _x select 0, _x select 1] } forEach _traces;
};
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
["server", [[2000, 2000, 0], 30] call compile preprocessFileLineNumbers "tests\skill_readback.sqf"] call _report;
if (_hc) then {
	BCT_skHC = nil;
	[[], {
		BCT_skHC = [[2000, 3000, 0], 30] call compile preprocessFileLineNumbers "tests\skill_readback.sqf";
		publicVariableServer "BCT_skHC";
	}] remoteExec ["spawn", owner HC1];
	[[{ !isNil "BCT_skHC" }, 120, 0.5] call BCT_waitUntil, "the Headless Client reported"] call BCT_assertTrue;
	if (!isNil "BCT_skHC") then { ["client", BCT_skHC] call _report };
} else {
	diag_log text "[BCOMBAT_TEST] INFO readback client none";
};
