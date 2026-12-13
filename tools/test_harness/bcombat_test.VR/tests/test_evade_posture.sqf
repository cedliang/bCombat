// Nowhere to go ("crouch when no cover is in reach", ported from an older evade-triggers test): a soldier standing
// in open ground under close fire, with no cover in reach, gets low through the suppression posture window (the
// stance_set window), and a mission stance order is left alone.
private _savedDetail = bcombat_degradation_distance;
private _savedSmoke = bcombat_allow_smoke_grenades;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
// No smoke throw may replace the reaction under test.
bcombat_allow_smoke_grenades = false;

private _subject = [west, [7000, 7400, 0]] call BCT_spawnUnit;
_subject allowDamage false;
_subject allowFleeing 0;
removeAllWeapons _subject;
_subject disableAI "AUTOCOMBAT";
(group _subject) setBehaviour "COMBAT";
(group _subject) setCombatMode "BLUE";

private _enemy = [east, [7000, 7420, 0]] call BCT_spawnUnit;
_enemy allowDamage false;
_enemy disableAI "ALL";
_enemy setDir 180;

{ [[_x, 8] call BCT_waitUnitInit, "nowhere-to-go fixture should initialize"] call BCT_assertTrue; } forEach [_subject, _enemy];
_subject reveal [_enemy, 4];
sleep 1;

private _sendClosePass = {
	params ["_unit", "_shooter"];
	_unit setVariable ["bcombat_suppression_time", -2];
	_unit setVariable ["bcombat_evasive_cover", nil];
	_unit setVariable ["bcombat_move_to_cover_checktime", -10];
	isNil { [_unit, _shooter, getPosATL _shooter, 1] call bcombat_fnc_bullet_incoming; };
};

// Standing in the open, no cover in reach: no cover move, and the soldier gets low.
_subject setUnitPos "UP";
private _stood = [{ stance _subject == "STAND" }, 8, 0.05] call BCT_waitUntil;
[_stood, format ["nowhere-to-go fixture: the soldier should start standing (stance=%1)", stance _subject]] call BCT_assertTrue;
_subject setUnitPos "AUTO";
[_subject, _enemy] call _sendClosePass;
[[_subject] call bcombat_fnc_task_get_name, "", "nowhere to go: with nowhere to go there should be no cover move"] call BCT_assertEqual;
private _low = [{ stance _subject in ["CROUCH", "PRONE"] }, 3, 0.05] call BCT_waitUntil;
[_low, format ["nowhere to go: in open ground under close fire the soldier should get low (stance=%1)", stance _subject]] call BCT_assertTrue;

// A mission stance order is respected: a second soldier, ordered up, stays up.
private _ordered = [west, [7040, 7400, 0]] call BCT_spawnUnit;
_ordered allowDamage false;
_ordered allowFleeing 0;
removeAllWeapons _ordered;
_ordered disableAI "AUTOCOMBAT";
(group _ordered) setBehaviour "COMBAT";
(group _ordered) setCombatMode "BLUE";
_ordered setUnitPos "UP";
[[_ordered, 8] call BCT_waitUnitInit, "nowhere-to-go ordered fixture should initialize"] call BCT_assertTrue;
_ordered reveal [_enemy, 4];
private _standing = [{ stance _ordered == "STAND" }, 8, 0.05] call BCT_waitUntil;
[_standing, format ["nowhere-to-go fixture: the ordered soldier should stand (stance=%1)", stance _ordered]] call BCT_assertTrue;
[_ordered, _enemy] call _sendClosePass;
private _dropped = [{ stance _ordered in ["CROUCH", "PRONE"] }, 2.5, 0.05] call BCT_waitUntil;
[_dropped, format ["nowhere to go: under a mission stance order the soldier should stay up (stance=%1)", stance _ordered]] call BCT_assertFalse;
[toUpper (unitPos _ordered), "UP", "nowhere to go: the mission's stance order should be unchanged"] call BCT_assertEqual;
[[_ordered]] call BCT_cleanup;

bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_degradation_distance = _savedDetail;
[[_subject, _enemy]] call BCT_cleanup;
