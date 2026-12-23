// initServer of the generated cover-under-attack mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
private _ready = [{
	time > 0.5 && { missionNamespace getVariable ["bcombat_init_done", false] } && { missionNamespace getVariable ["cba_settings_ready", false] }
}, 60, 0.1] call BCT_waitUntil;
[_ready, "bCombat must be ready"] call BCT_assertTrue;
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
if (BCT_currentFailures isEqualTo []) then {
	private _params = call compile preprocessFileLineNumbers "cua_params.sqf";
	private _ok = _params call compile preprocessFileLineNumbers "cua_lanes.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "lanes did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
