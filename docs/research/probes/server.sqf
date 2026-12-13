// This initServer exists only in the generated research mission.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
BCR_log = { diag_log text format ["[BCR] %1", _this] };
BCR_clearStock = {
	// The stock mission can leave an ordinary AI next to the client logic.
	// Inventory and remove just that fixture group before observing global events.
	private _slot = missionNamespace getVariable ["HC1", objNull];
	private _stock = allUnits select { _x != _slot };
	["roster", _stock apply { [netId _x, typeOf _x, getPosATL _x, isPlayer _x, local _x] }] call BCR_log;
	if (_stock findIf {
		isPlayer _x || { !local _x } || { typeOf _x != "B_Soldier_F" } || { _x distance2D [1011, 1011] > 12 }
	} >= 0) exitWith { false };
	[_stock] call BCT_cleanup;
	sleep 0.5;
	allUnits findIf { _x != _slot } < 0
};
(call compile preprocessFileLineNumbers "params.sqf") params ["_mode", "_case", "_window", "_cycles", "_hc"];
private _native = _mode == "native";
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
private _cba = isClass (configFile >> "CfgPatches" >> "cba_main");
private _fsm = getText (configFile >> "CfgVehicles" >> "CAManBase" >> "fsmDanger");
private _overridden = (toLower _fsm) find "bcombat" >= 0;
private _settingNames = ["bcombat_enable", "bcombat_allow_reveal", "bcombat_allow_hearing",
	"bcombat_allow_cqb_radar", "bcombat_degradation_distance", "bcombat_allowed_sides"];
private _save = [];
private _ready = [{
	time > 0.5 && { _native || { missionNamespace getVariable ["bcombat_init_done", false]
		&& { missionNamespace getVariable ["cba_settings_ready", false] } } }
}, 20, 0.1] call BCT_waitUntil;
[_ready && { _loaded == !_native } && { _cba == _loaded } && { _overridden == _loaded },
	"boot, CBA, mod and danger FSM must match arm"] call BCT_assertTrue;
diag_log text format ["[BCR CONFIG] %1 | %2 | %3 | %4", productVersion, _fsm,
	getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),
	getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")];
if (_hc) then {
	[[{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 20, 0.1] call BCT_waitUntil, "HC join"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	if (_loaded) then {
		_save = _settingNames apply { missionNamespace getVariable _x };
		if (_mode == "excluded") then { bcombat_allowed_sides = [civilian] };
		if (_mode == "noReveal") then { bcombat_allow_reveal = false };
		if (_mode == "detail") then { bcombat_degradation_distance = -1 };
	};
	["setup", _mode, _case, _window, _cycles, clientOwner, _hc, time, _loaded, _cba, _overridden,
		if (_loaded) then { _settingNames apply { str (missionNamespace getVariable _x) } } else { [] }] call BCR_log;
	private _ok = call compile preprocessFileLineNumbers "probe.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "fixture did not complete"] call BCT_assertTrue;
	if (_loaded) then {
		{ missionNamespace setVariable [_x, _save select _forEachIndex] } forEach _settingNames;
	};
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
