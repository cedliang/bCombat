// Fresh dedicated server with the same helpers, Altis world and shipped settings as the benchmark.
if (!isServer) exitWith {};
diag_log "[BCOMBAT_TEST] SUITE_START";
call compile preprocessFileLineNumbers "tests\helpers.sqf";
BCT_currentTest = "test_probe";
waitUntil { time > 1 && { missionNamespace getVariable ["bcombat_init_done", false] } && { missionNamespace getVariable ["cba_settings_ready", false] } };
sleep 1;
{ if (!isPlayer _x) then { deleteVehicle _x; }; } forEach allUnits;
private _ok = call compile preprocessFileLineNumbers "town.sqf";
[!isNil "_ok" && { _ok isEqualTo true }, "script did not finish"] call BCT_assertTrue;
private _good = BCT_currentFailures isEqualTo [];
diag_log (["[BCOMBAT_TEST] FAIL test_probe: " + (BCT_currentFailures joinString ", "), "[BCOMBAT_TEST] PASS test_probe"] select _good);
diag_log format ["[BCOMBAT_TEST] SUITE_DONE total=1 passed=%1 failed=%2 skipped=0", parseNumber _good, parseNumber !_good];
