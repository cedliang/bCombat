// initServer of the generated fire-effect probe mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "fe_params.sqf") params ["_arm", "_case", ["_params", []]];
FE_arm = _arm;
FE_case = _case;
FE_params = _params;
private _native = _arm == "native";
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
private _cba = isClass (configFile >> "CfgPatches" >> "cba_main");
private _fsm = getText (configFile >> "CfgVehicles" >> "CAManBase" >> "fsmDanger");
private _ready = [{
	time > 0.5 && { _native || { missionNamespace getVariable ["bcombat_init_done", false]
		&& { missionNamespace getVariable ["cba_settings_ready", false] } } }
}, 30, 0.1] call BCT_waitUntil;
[_ready && { _loaded == !_native } && { _cba == _loaded } && { ((toLower _fsm) find "bcombat" >= 0) == _loaded },
	"boot, CBA, mod and danger FSM must match the arm"] call BCT_assertTrue;
diag_log text format ["[FE CONFIG] arm=%1 case=%2 engine=%3 fsm=%4 cba=%5 bcombat=%6 params=%7", _arm, _case, productVersion, _fsm,
	getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),
	getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr"), _params];
// The stock mission can start an ordinary soldier next to the client slot.
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
if (BCT_currentFailures isEqualTo []) then {
	if (_loaded) then {
		// No players: run every soldier at full detail, as soldiers near a player are.
		bcombat_degradation_distance = -1;
		bcombat_player_positions_until = -1;
		diag_log text format ["[FE SETTINGS] %1", [
			"bcombat_enable", "bcombat_penalty_bullet", "bcombat_penalty_flanking", "bcombat_penalty_enemy_unknown",
			"bcombat_penalty_recovery", "bcombat_incoming_bullet_timeout", "bcombat_danger_distance",
			"bcombat_danger_max_distance", "bcombat_allow_suppressive_fire", "bcombat_suppressive_fire_distance",
			"bcombat_suppressive_fire_duration", "bcombat_allow_fire_back", "bcombat_allow_cover",
			"bcombat_allow_smoke_grenades", "bcombat_allow_prone_rolls", "bcombat_allowed_sides"
		] apply { [_x, missionNamespace getVariable _x] }];
	};
	call compile preprocessFileLineNumbers "fe_common.sqf";
	private _ok = call compile preprocessFileLineNumbers "fe_probe.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "fixture did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
