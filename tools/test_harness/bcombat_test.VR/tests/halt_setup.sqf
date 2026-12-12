// The halt posture (lib/halt.sqf). Once a squad has halted in combat, a soldier in the open takes cover
// near its formation slot (the leader near where it stands) and holds it until the squad moves on. The fixture is a
// leader and one member, BLUE so nobody fires, with an unarmed enemy 120 m north in the open. Walls are placed
// relative to the member's slot once the squad has settled. Calls to halt_try run inside isNil, so the maintenance
// tick cannot act between a case's set-up and its call. The solver's "hold" intent and the halt hold's threat memory
// are in test_halt_cover_rules.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedAllow = bcombat_allow_halt_cover;
private _savedMode = bcombat_cover_mode;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedInitiative = bcombat_allow_initiative;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
// The initiative layer would add peeks and bursts from the holds; this test is about the posture alone.
bcombat_allow_initiative = false;
// Off until the fixture has settled, so the maintenance tick does not move anyone before the walls stand.
bcombat_allow_halt_cover = false;


private _grp = createGroup [west, true];
private _ldr = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
private _sub = _grp createUnit ["B_Soldier_F", _base vectorAdd [5, -5, 0], [], 0, "NONE"];
private _enemy = [east, _base vectorAdd [0, 120, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
{
	_x allowDamage false;
	_x allowFleeing 0;
} forEach [_ldr, _sub];
_grp setBehaviour "COMBAT";
_grp setCombatMode "BLUE";
private _walls = [];
private _cleanup = [_ldr, _sub, _enemy, _grp, group _enemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _enemy];
{ _x reveal [_enemy, 4]; } forEach [_ldr, _sub];

private _fresh = [{
	([_sub, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	_known && { _age >= 0 } && { _age < 2 } && { ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }
}, 10, 0.1] call BCT_waitUntil;
[_fresh, "fixture: the member should perceive and place the enemy"] call BCT_assertTrue;
