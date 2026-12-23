// initServer of the generated first-contact arms mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "fca_params.sqf") params ["_launch", "_mission", "_fps", "_scene", "_arms", "_waves", "_coverOn"];
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
private _ready = [{
	time > 0.5 && { !_loaded || { missionNamespace getVariable ["bcombat_init_done", false]
		&& { missionNamespace getVariable ["cba_settings_ready", false] } } }
}, 60, 0.1] call BCT_waitUntil;
[_ready && { _loaded == (_launch != "native") }, "boot and mod must match the launch"] call BCT_assertTrue;
private _fsm = { getText (configFile >> "CfgVehicles" >> _this >> "fsmDanger") };
diag_log text format ["[FCA] CONFIG launch=%1 mission=%2 fps=%3 scene=%4 arms=%5 waves=%6 cover=%7 engine=%8 B_Soldier_F=%9 O_Soldier_F=%10 BCT_B=%11 BCT_O=%12 bcombat=%13",
	_launch, _mission, _fps, _scene, _arms joinString "/", _waves, _coverOn, productVersion, "B_Soldier_F" call _fsm, "O_Soldier_F" call _fsm,
	"BCT_B_Soldier_F" call _fsm, "BCT_O_Soldier_F" call _fsm, getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")];
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
if (_loaded) then {
	diag_log text format ["[FCA] SETTINGS %1", [
		"bcombat_enable", "bcombat_suppressive_fire_duration", "bcombat_suppressive_fire_duration_infantry", "bcombat_allow_cover",
		"bcombat_allow_fire_back", "bcombat_allow_suppressive_fire", "bcombat_allow_initiative", "bcombat_degradation_distance",
		"bcombat_penalty_bullet", "bcombat_danger_distance", "bcombat_allowed_sides"
	] apply { [_x, missionNamespace getVariable _x] }];
	[bcombat_enable == (_launch != "off"), "enable setting must match the launch"] call BCT_assertTrue;
	[(bcombat_suppressive_fire_duration select 0) == 1.5, "the shipped burst length"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	private _ok = [_launch, _mission, _scene, _arms, _waves, _coverOn] call compile preprocessFileLineNumbers "fca_arms.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "scene did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
