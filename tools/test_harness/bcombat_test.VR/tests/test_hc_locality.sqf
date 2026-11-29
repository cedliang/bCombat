// Baseline contract test: Headless Client locality handoff (skips cleanly when HC1 is not connected).

// Wait briefly in case HC1 is still finishing initial loopback connect.
private _hcReady = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;

if (!_hcReady) exitWith {
	["HC1 not connected"] call BCT_skip;
};

private _hcOwner = owner HC1;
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
