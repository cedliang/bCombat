// Darkness no longer cuts spotDistance twice; smoke has no day/night gate and is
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

// 3. Fixed exposure and readiness have the same value in darkness.
private _curve = {
	private _pressure = [_this,20,65] call bcombat_fnc_utility_ramp;
	private _terms = [0,_pressure,0,0,6] call bcombat_fnc_cover_press_terms;
	(([_terms,1,0,true,true] call bcombat_fnc_cover_smoke_terms) select 0) - ([_terms] call bcombat_fnc_cover_press_score)
};
private _night = 35 call _curve;
[_night > 0 && { (25 call _curve) < 0 },"pressure reverses smoke against carrying on"] call BCT_assertTrue;
setDate _noon;
[35 call _curve,_night,"no additional night penalty"] call BCT_assertEqual;

setDate _date0;
[[_unit]] call BCT_cleanup;
