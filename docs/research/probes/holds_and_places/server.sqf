// initServer of the generated probe mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
diag_log "[BCOMBAT_TEST] SUITE_START";
call compile preprocessFileLineNumbers "hp_options.sqf";
call compile preprocessFileLineNumbers "tests\helpers.sqf";
call compile preprocessFileLineNumbers "hp_place.sqf";
BCT_currentTest = "test_probe";
waitUntil { time > 1 && { !HP_mod || { missionNamespace getVariable ["bcombat_init_done", false] && { missionNamespace getVariable ["cba_settings_ready", false] } } } };
sleep 1;
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
(format ["BOOT engine=%1 world=%2 bcombat=%3 version=%4 hc=%5 mission=%6", (productVersion select 2) + (productVersion select 3) / 1e6, worldName, _loaded,
	getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr"), HP_hc, HP_mission]) call HP_log;
[_loaded isEqualTo HP_mod, "the wrong build"] call BCT_assertTrue;
if (HP_hc) then {
	private _there = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 90, 0.5] call BCT_waitUntil;
	[_there, "the Headless Client did not connect"] call BCT_assertTrue;
};
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
private _start = [diag_frameNo, diag_tickTime, time];
if (BCT_currentFailures isEqualTo []) then {
	private _ok = call compile preprocessFileLineNumbers "hp_script.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "the scene did not complete"] call BCT_assertTrue;
};
private _wall = diag_tickTime - (_start select 1);
(format ["PERF fps=%1 simPerWall=%2 seconds=%3", ((diag_frameNo - (_start select 0)) / _wall) toFixed 1, ((time - (_start select 2)) / _wall) toFixed 3, _wall toFixed 0]) call HP_log;
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
