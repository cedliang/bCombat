// initServer.sqf of the generated Altis missions. Never part of the default suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "params.sqf") params ["_scene", "_arm", "_block", "_seed"];
TF_scene = _scene;
TF_arm = _arm;
TF_block = _block;
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
private _ready = [{
	time > 0.5 && { !_loaded || { missionNamespace getVariable ["bcombat_init_done", false] } }
		&& { missionNamespace getVariable ["cba_settings_ready", false] }
}, 40, 0.1] call BCT_waitUntil;
[_ready && { worldName == "Altis" } && { _loaded == (_arm != "native") }, "boot, world and addon must match the arm"] call BCT_assertTrue;
// The harness mission carries two riflemen beside its headless slot. On Altis that spot is open sea.
[allUnits select { !isPlayer _x }] call BCT_cleanup;
diag_log text format ["[TF] config %1", [productVersion select 2, productVersion select 3, worldName, _scene, _arm, _block, _seed,
	getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")]];
if (BCT_currentFailures isEqualTo []) then {
	if (_loaded) then {
		// No players here, so distance scaling would switch the mod to its light checks. Same for every arm.
		bcombat_degradation_distance = -1;
	};
	// A script error ends the scene early instead of hanging until the timeout.
	TF_done = false;
	private _run = [_seed] spawn compile preprocessFileLineNumbers (format ["%1.sqf", _scene]);
	waitUntil { sleep 0.5; scriptDone _run };
	[TF_done, "scene did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
