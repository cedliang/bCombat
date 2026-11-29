// Baseline contract test: Headless Client locality handoff (skips cleanly when HC1 is not connected).

// Wait briefly in case HC1 is still finishing initial loopback connect.
private _hcReady = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;

if (!_hcReady) exitWith {
	["HC1 not connected"] call BCT_skip;
};

private _hcOwner = owner HC1;

// Probe HC1 directly to verify R2 role detection, headless debug defaults, and synced CBA Settings.
BCT_hcProbeResult = nil;
[{
	BCT_hcProbeResult = [
		!isNil "bcombat_init_done" && { bcombat_init_done },
		call bcombat_fnc_get_role,
		bcombat_debug_enable,
		bcombat_debug_chat,
		bcombat_smoke_grenades_additional_number,
		bcombat_smoke_grenades_distance,
		bcombat_smoke_grenades_timeout
	];
	publicVariableServer "BCT_hcProbeResult";
}] remoteExec ["call", _hcOwner];

private _probeReceived = [{ !isNil "BCT_hcProbeResult" }, 8, 0.1] call BCT_waitUntil;
[_probeReceived, "HC1 should respond to settings/role probe"] call BCT_assertTrue;
if (_probeReceived) then {
	BCT_hcProbeResult params [
		"_hcInitDone",
		"_hcRole",
		"_hcDebugEnable",
		"_hcDebugChat",
		"_hcSmokeAdd",
		"_hcSmokeDist",
		"_hcSmokeTimeout"
	];
	[_hcInitDone, "bcombat_init_done should be true on HC1"] call BCT_assertTrue;
	[_hcRole, "HC", "bcombat_fnc_get_role should return HC on Headless Client"] call BCT_assertEqual;
	[_hcDebugEnable, "bcombat_debug_enable should default to true on HC1"] call BCT_assertTrue;
	[_hcDebugChat, "bcombat_debug_chat should be false on HC1"] call BCT_assertFalse;
	[_hcSmokeAdd, 0, "bcombat_smoke_grenades_additional_number should be 0 on HC1"] call BCT_assertEqual;
	[_hcSmokeDist, [75, 250, 0], "bcombat_smoke_grenades_distance should be [75, 250, 0] on HC1"] call BCT_assertEqual;
	[_hcSmokeTimeout, [30, 10], "bcombat_smoke_grenades_timeout should be [30, 10] on HC1"] call BCT_assertEqual;
};
BCT_hcProbeResult = nil;

private _unit = [west, [2500, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize on server before HC transfer"] call BCT_assertTrue;
[local _unit, "unit should initially be local to server"] call BCT_assertTrue;

private _grp = group _unit;
private _transferIssued = _grp setGroupOwner _hcOwner;
[_transferIssued, "setGroupOwner to HC1 should return true"] call BCT_assertTrue;

private _transferred = [{ !isNull _unit && { !local _unit } && { owner _unit == _hcOwner } }, 10, 0.2] call BCT_waitUntil;
[_transferred, "unit locality should transfer to HC1"] call BCT_assertTrue;
[alive _unit, "unit should remain alive after HC transfer"] call BCT_assertTrue;

// Give HC a brief tick to verify zero runtime script errors on the transferred unit.
sleep 1;

[[_unit]] call BCT_cleanup;
