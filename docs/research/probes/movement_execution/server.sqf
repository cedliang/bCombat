// initServer of the generated movement-execution missions only.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "params.sqf") params ["_probe", "_mode", "_case", "_window", "_rotation", "_param", "_hc"];
[[{ time > 0.5 && { missionNamespace getVariable ["bcombat_init_done", false] }
	&& { missionNamespace getVariable ["cba_settings_ready", false] } }, 20, 0.1] call BCT_waitUntil, "boot"] call BCT_assertTrue;
[allUnits select { !isPlayer _x && { _x != missionNamespace getVariable ["HC1", objNull] } }] call BCT_cleanup;
if (_mode == "excluded") then { bcombat_allowed_sides = [civilian] };
bcombat_degradation_distance = -1;
// One JSON row of [key, value] pairs per subject.
MX_row = { diag_log text ("[ROW] " + toJSON _this) };
if (_hc) then {
	[[{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 30, 0.1] call BCT_waitUntil, "HC join"] call BCT_assertTrue;
};
call compile preprocessFileLineNumbers "common.sqf";
if (BCT_currentFailures isEqualTo []) then {
	private _ok = call compile preprocessFileLineNumbers format ["probe_%1.sqf", _probe];
	[!isNil "_ok" && { _ok isEqualTo true }, "fixture did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
