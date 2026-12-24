// initServer of the generated probe mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
diag_log "[BCOMBAT_TEST] SUITE_START";
call compile preprocessFileLineNumbers "ms_options.sqf";
private _run = {
	call compile preprocessFileLineNumbers "ms_options.sqf";
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	call compile preprocessFileLineNumbers "ms_common.sqf";
	waitUntil { time > 1 && { !MS_mod || { missionNamespace getVariable ["bcombat_init_done", false] && { missionNamespace getVariable ["cba_settings_ready", false] } } } };
	sleep 1;
	private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
	["BOOT %1 server=%2 bcombat=%3 fps=%4", productVersion, isServer, [_loaded, getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")], MS_fps] call MS_log;
	[_loaded isEqualTo MS_mod && { isServer isEqualTo !MS_hc } && { !hasInterface }, "the wrong build or machine"] call BCT_assertTrue;
	private _start = [diag_frameNo, diag_tickTime, time];
	if (BCT_currentFailures isEqualTo []) then {
		private _ok = call compile preprocessFileLineNumbers "ms_script.sqf";
		[!isNil "_ok" && { _ok isEqualTo true }, "the scene did not complete"] call BCT_assertTrue;
	};
	private _wall = diag_tickTime - (_start select 1);
	["PERF fps=%1 simPerWall=%2 seconds=%3", ((diag_frameNo - (_start select 0)) / _wall) toFixed 1, ((time - (_start select 2)) / _wall) toFixed 3, _wall toFixed 0] call MS_log;
	MS_result = BCT_currentFailures;
	if (!isServer) then { publicVariableServer "MS_result"; };
};
if (MS_hc) then {
	waitUntil { !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } };
	[[], _run] remoteExec ["spawn", owner HC1];
} else {
	{ if (!isPlayer _x) then { deleteVehicle _x } } forEach allUnits;
	call _run;
};
waitUntil { sleep 0.5; !isNil "MS_result" };
if (MS_result isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", MS_result joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
