// initServer of the generated fight mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "ms_params.sqf") params ["_mission", "_scene"];
private _ready = [{
	time > 0.5 && { missionNamespace getVariable ["bcombat_init_done", false] } && { missionNamespace getVariable ["cba_settings_ready", false] }
}, 60, 0.1] call BCT_waitUntil;
[_ready, "bCombat must start"] call BCT_assertTrue;
private _fsm = { getText (configFile >> "CfgVehicles" >> _this >> "fsmDanger") };
diag_log text format ["[MS] CONFIG mission=%1 scene=%2 engine=%3 B_Soldier_F=%4 BCT_O_Soldier_F=%5 bcombat=%6", _mission, _scene joinString "/", productVersion,
	"B_Soldier_F" call _fsm, "BCT_O_Soldier_F" call _fsm, getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")];
diag_log text format ["[MS] SETTINGS %1", ((allVariables missionNamespace) select {
	(_x find "bcombat_allow_") == 0 || { _x in ["bcombat_enable", "bcombat_cover_mode", "bcombat_suppressive_fire_duration", "bcombat_degradation_distance"] }
} apply { [_x, missionNamespace getVariable _x] })];
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
[bcombat_enable && { bcombat_allow_cover } && { bcombat_allow_direct_hop }, "the shipped defaults"] call BCT_assertTrue;
if (BCT_currentFailures isEqualTo []) then {
	private _ok = [_mission, _scene] call compile preprocessFileLineNumbers "ms_fight.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "the scene did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
