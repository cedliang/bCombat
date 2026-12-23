// initServer of the generated unseen-fire probe mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "uf_params.sqf") params ["_arm", "_case", ["_params", []], ["_onHC", false]];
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
diag_log text format ["[UF CONFIG] arm=%1 case=%2 hc=%3 engine=%4 fsm=%5 cba=%6 bcombat=%7", _arm, _case, _onHC, productVersion, _fsm,
	getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),
	getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")];
// The stock mission can start an ordinary soldier next to the client slot.
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
sleep 0.5;
// The probe proper, on this machine. No players here, so every soldier runs at full detail, as one near a player does.
UF_main = {
	params ["_params"];
	if (isClass (configFile >> "CfgPatches" >> "bcombat")) then {
		bcombat_degradation_distance = -1;
		bcombat_player_positions_until = -1;
	};
	UF_params = _params;
	private _ok = call compile preprocessFileLineNumbers "uf_probe.sqf";
	!isNil "_ok" && { _ok isEqualTo true }
};
if (BCT_currentFailures isEqualTo []) then {
	private _ok = false;
	if (_onHC) then {
		private _joined = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 60, 0.25] call BCT_waitUntil;
		[_joined, "the headless client must join"] call BCT_assertTrue;
		if (_joined) then {
			sleep 3;
			UF_hcResult = nil;
			[[_params, UF_main], {
				params ["_p", "_main"];
				waitUntil { sleep 0.2; time > 1 && { !(isClass (configFile >> "CfgPatches" >> "bcombat")) || { missionNamespace getVariable ["bcombat_init_done", false] } } };
				UF_hcResult = [_p] call _main;
				publicVariableServer "UF_hcResult";
			}] remoteExec ["spawn", owner HC1];
			waitUntil { sleep 0.5; !isNil "UF_hcResult" };
			_ok = UF_hcResult;
		};
	} else {
		_ok = [_params] call UF_main;
	};
	[_ok, "fixture did not complete"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
