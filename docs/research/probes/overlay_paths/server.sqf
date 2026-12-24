// initServer of the probe mission.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
OP_mod = isClass (configFile >> "CfgPatches" >> "bcombat");
OP_log = { diag_log text format ["[OP] %1", _this] };
[{ time > 1 && { !OP_mod || { missionNamespace getVariable ["bcombat_init_done", false] && { missionNamespace getVariable ["cba_settings_ready", false] } } } }, 30, 0.1] call BCT_waitUntil;
// The stock mission's own soldiers.
[allUnits select { !(_x isKindOf "VirtualMan_F") }] call BCT_cleanup;
["setup", productVersion select 2, productVersion select 3, "mod", OP_mod] call OP_log;
if (OP_mod) then { bcombat_degradation_distance = -1 };
call compile preprocessFileLineNumbers "probe.sqf";
diag_log "[BCOMBAT_TEST] PASS test_probe";
diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
