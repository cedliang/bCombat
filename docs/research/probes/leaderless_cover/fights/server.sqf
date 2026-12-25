// initServer of the generated fight missions only (run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
private _ready = [{
	time > 0.5 && { missionNamespace getVariable ["bcombat_init_done", false] } && { missionNamespace getVariable ["cba_settings_ready", false] }
}, 60, 0.1] call BCT_waitUntil;
[_ready, "boot"] call BCT_assertTrue;
{ if (!isPlayer _x) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
[(bcombat_suppressive_fire_duration select 0) == 1.5, "the shipped burst length"] call BCT_assertTrue;
[!isNil "bcombat_fnc_cover_unled", "the build has the leaderless cover"] call BCT_assertTrue;
if (BCT_currentFailures isEqualTo []) then {
	private _ok = (call compile preprocessFileLineNumbers "llf_params.sqf") call compile preprocessFileLineNumbers "llf_fight.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "scene did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
