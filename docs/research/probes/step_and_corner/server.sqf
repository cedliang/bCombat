// initServer of the generated probe mission only (see run.py). Never part of the test suite.
// The scene runs on the server, or with SC_hc on the Headless Client, which then owns the soldiers. The mission's own
// clock is kept here: at SC_speed 2 the server is told the speed on every frame, and every frame's gain of mission time is
// noted. A scene is only as good as its CLOCK line: speed within 3% of what was asked, no step at the engine's ceiling of
// 0.1 s, and the frames to a mission second it was meant to have.
if (!isServer) exitWith {};
diag_log "[BCOMBAT_TEST] SUITE_START";
call compile preprocessFileLineNumbers "sc_options.sqf";
private _run = {
	call compile preprocessFileLineNumbers "sc_options.sqf";
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	call compile preprocessFileLineNumbers "sc_common.sqf";
	waitUntil { time > 1 && { !SC_mod || { missionNamespace getVariable ["bcombat_init_done", false] && { missionNamespace getVariable ["cba_settings_ready", false] } } } };
	sleep 1;
	private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
	["BOOT %1 server=%2 bcombat=%3 fps=%4 speed=%5 scene=%6 mission=%7", productVersion, isServer, [_loaded, getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")], SC_fps, SC_speed, SC_scene, SC_mission] call SC_log;
	[_loaded isEqualTo SC_mod && { isServer isEqualTo !SC_hc } && { !hasInterface }, "the wrong build or machine"] call BCT_assertTrue;
	SC_clock = [0, 0, 0, 0];
	SC_clockLast = time;
	SC_clockEh = addMissionEventHandler ["EachFrame", {
		if (SC_speed > 1) then { setAccTime SC_speed; };
		private _step = time - SC_clockLast;
		SC_clockLast = time;
		SC_clock set [0, (SC_clock select 0) + 1];
		if (_step >= 0.0999) then { SC_clock set [1, (SC_clock select 1) + 1]; };
		if (_step > (SC_clock select 2)) then { SC_clock set [2, _step]; };
	}];
	sleep 0.5;
	private _start = [diag_frameNo, diag_tickTime, time];
	SC_clock = [0, 0, 0, 0];
	if (BCT_currentFailures isEqualTo []) then {
		private _ok = call compile preprocessFileLineNumbers SC_scene;
		[!isNil "_ok" && { _ok isEqualTo true }, "the scene did not complete"] call BCT_assertTrue;
	};
	private _wall = diag_tickTime - (_start select 1);
	private _sim = time - (_start select 2);
	removeMissionEventHandler ["EachFrame", SC_clockEh];
	if (SC_speed > 1) then { setAccTime 1; };
	["CLOCK asked=%1 simPerWall=%2 framesPerSimSecond=%3 fps=%4 seconds=%5 simSeconds=%6 ceiling=%7 maxStep=%8", SC_speed, (_sim / _wall) toFixed 3,
		((diag_frameNo - (_start select 0)) / _sim) toFixed 1, ((diag_frameNo - (_start select 0)) / _wall) toFixed 1, _wall toFixed 0, _sim toFixed 0,
		SC_clock select 1, (SC_clock select 2) toFixed 3] call SC_log;
	SC_result = BCT_currentFailures;
	if (!isServer) then { publicVariableServer "SC_result"; };
};
// The machine that does not own the soldiers follows them, for scenes that ask what it sees (SC_show in common.sqf).
private _watch = { call compile preprocessFileLineNumbers "sc_options.sqf"; call compile preprocessFileLineNumbers "sc_common.sqf"; call SC_watchStart; };
if (SC_client) then { waitUntil { !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }; };
if (SC_hc) then {
	call _watch;
	[[], _run] remoteExec ["spawn", owner HC1];
} else {
	if (SC_client) then { [[], _watch] remoteExec ["call", owner HC1]; };
	{ if (!isPlayer _x && { !(_x isKindOf "HeadlessClient_F") }) then { deleteVehicle _x } } forEach allUnits;
	call _run;
};
waitUntil { sleep 0.5; !isNil "SC_result" };
if (SC_result isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", SC_result joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
