// Roadmap D3 and A6: darkness no longer cuts spotDistance twice; smoke has no day/night gate and is
// likelier for a pinned soldier.
private _date0 = date;
private _base = [8600, 8600, 0];
private _unit = [west, _base] call BCT_spawnUnit;
_unit allowDamage false;
_unit disableAI "MOVE";
[_unit] call BCT_waitUnitInit;

private _noon = [2035, 6, 24, 12, 0];
private _moonless = [2035, 6, 24, 0, 0];
private _fullMoon = [2035, 6, 9, 0, 0];

// 1. The scripted perception factor follows the light, not sunOrMoon. Night vision counts only when it is on.
setDate _noon;
sleep 1;
private _day = _unit call bcombat_fnc_visibility_multiplier;
[_day, 1, 0.01, "visibility factor should be 1 at noon without fog"] call BCT_assertNear;

removeAllAssignedItems _unit;
[hmd _unit, "", "fixture: the soldier should have no goggles"] call BCT_assertEqual;
setDate _moonless;
sleep 1;
private _dark = _unit call bcombat_fnc_visibility_multiplier;
[_dark, 0.5, 0.05, format ["visibility factor should be about 0.5 on a moonless night without NVG (got %1)", _dark]] call BCT_assertNear;

setDate _fullMoon;
sleep 1;
private _moon = _unit call bcombat_fnc_visibility_multiplier;
[_moon > _dark + 0.1 && { _moon < _day }, format ["a full moon should sit between dark and day (dark %1, moon %2, day %3)", _dark, _moon, _day]] call BCT_assertTrue;

_unit linkItem "NVGoggles";
setDate _moonless;
[{ currentVisionMode _unit == 1 }, 5, 0.2] call BCT_waitUntil;
if (currentVisionMode _unit == 1) then {
	private _nv = _unit call bcombat_fnc_visibility_multiplier;
	[_nv, 0.8, 0.05, format ["visibility factor with night vision on should be about 0.8 (got %1)", _nv]] call BCT_assertNear;
} else {
	diag_log "[BCOMBAT_TEST] test_night: AI did not switch night vision on; NV factor not checked";
};

// 2. spotDistance is the mission's value at night when unsuppressed: the engine models darkness itself.
private _baseSd = _unit getVariable "bcombat_skill_sd";
[_unit, 0] call bcombat_fnc_suppression_apply_skills;
[_unit skill "spotDistance", _baseSd, 0.001, "an unsuppressed soldier's spotDistance should not be cut at night"] call BCT_assertNear;

// 3. Smoke is not gated by night: the check runs and stamps its throttle.
private _shooter = [east, _base vectorAdd [0, 150, 0]] call BCT_spawnUnit;
_shooter allowDamage false;
_shooter disableAI "ALL";
private _savedHandle = bcombat_fnc_handle_smoke_grenade;
bcombat_fnc_handle_smoke_grenade = { false };
_unit setVariable ["bcombat_smoke_grenades_checktime", -100];
[_unit, _shooter, 150] call bcombat_fnc_react_smoke;
[(_unit getVariable ["bcombat_smoke_grenades_checktime", -100]) > 0, "the smoke check should run at night"] call BCT_assertTrue;
bcombat_fnc_handle_smoke_grenade = _savedHandle;

// 4. A pinned soldier is likelier to smoke than a calm one.
private _level0 = _unit getVariable ["bcombat_suppression_level", 0];
_unit setVariable ["bcombat_suppression_level", 0];
private _calm = [_unit] call bcombat_fnc_smoke_chance;
_unit setVariable ["bcombat_suppression_level", 80];
private _pinned = [_unit] call bcombat_fnc_smoke_chance;
_unit setVariable ["bcombat_suppression_level", _level0];
[_pinned > _calm, format ["smoke chance should rise with suppression (calm %1, pinned %2)", _calm, _pinned]] call BCT_assertTrue;
[_calm > 0, "a calm soldier should still be able to smoke"] call BCT_assertTrue;

setDate _date0;
[[_unit, _shooter]] call BCT_cleanup;
