// initServer of the generated probe mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
diag_log "[BCOMBAT_TEST] SUITE_START";
call compile preprocessFileLineNumbers "rg_options.sqf";
call compile preprocessFileLineNumbers "tests\helpers.sqf";
RG_log = { diag_log text ("[RG] " + _this); };
BCT_currentTest = "test_probe";
waitUntil { time > 1 && { missionNamespace getVariable ["bcombat_init_done", false] } && { missionNamespace getVariable ["cba_settings_ready", false] } };
sleep 1;
{ if (!isPlayer _x) then { deleteVehicle _x } } forEach allUnits;
private _ok = call compile preprocessFileLineNumbers "rg_script.sqf";
[!isNil "_ok" && { _ok isEqualTo true }, "the script did not complete"] call BCT_assertTrue;
private _good = BCT_currentFailures isEqualTo [];
diag_log (["[BCOMBAT_TEST] FAIL test_probe: " + (BCT_currentFailures joinString ", "), "[BCOMBAT_TEST] PASS test_probe"] select _good);
diag_log format ["[BCOMBAT_TEST] SUITE_DONE total=1 passed=%1 failed=%2 skipped=0", parseNumber _good, parseNumber !_good];
