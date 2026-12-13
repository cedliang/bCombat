[[] call bcombat_fnc_alertness, 0, "Missing unit has no alertness"] call BCT_assertEqual;
[[25, 60, 30] call bcombat_fnc_alert_decay, 6.25, 0.001, "Two half-lives"] call BCT_assertNear;
[[80, 10] call bcombat_fnc_alert_gain, 82, 0.001, "Diminishing returns"] call BCT_assertNear;

// Two morale channels. Perception events (first contact, a casualty, a distant explosion) raise
// alertness and open the crouch window, and never touch suppression or aim. Fire-induced events (a hit, a close
// explosion) still suppress. Alertness decays on read. Enemy gunfire heard raises every listener's alertness (case 7).

private _origDangerMaxDist = bcombat_danger_max_distance;
bcombat_danger_max_distance = -1;

private _unit = [west, [7900, 4600, 0]] call BCT_spawnUnit;
private _enemy = [east, [7930, 4600, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "PATH";
	(group _x) setCombatMode "BLUE";
} forEach [_unit, _enemy];
_unit setDir 90;
_enemy setDir 270;

private _init = ([_unit, 8] call BCT_waitUnitInit) && { [_enemy, 8] call BCT_waitUnitInit };
[_init, "both units should initialize"] call BCT_assertTrue;

private _skill = 0.5;
private _reset = {
	[_unit] call bcombat_fnc_suppression_end;
	_unit setVariable ["bcombat_alert", nil];
	_unit setVariable ["bcombat_skill", _skill];
	_unit setUnitPosWeak "AUTO";
	_unit setVariable ["bcombat_stance", nil];
};
private _baseAc = _unit getVariable "bcombat_skill_ac";

// 1. First contact: alertness, the crouch window, no suppression and no aim penalty.
_unit reveal [_enemy, 4];
private _seen = [{ ((_unit targetKnowledge _enemy) select 2) >= 0 }, 30, 0.2] call BCT_waitUntil;
if (!_seen) exitWith {
	["unit never saw the enemy; first-contact case cannot run"] call BCT_skip;
	bcombat_danger_max_distance = _origDangerMaxDist;
	[[_unit, _enemy]] call BCT_cleanup;
};

private _contact = [];
isNil {
	call _reset;
	[_unit, [[0, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_process_danger_queue;
	_contact = [
		_unit getVariable ["bcombat_suppression_level", -1],
		[_unit] call bcombat_fnc_alert_raw,
		[_unit] call bcombat_fnc_suppression_is_active,
		[_unit] call bcombat_fnc_alert_source,
		_unit skill "aimingAccuracy"
	];
};
_contact params ["_cLevel", "_cAlert", "_cActive", "_cSource", "_cAc"];
[_cLevel, 0, "first contact must not add suppression"] call BCT_assertEqual;
[_cAlert, bcombat_alert_contact, 0.5, "first contact should raise alertness by bcombat_alert_contact, unscaled by skill"] call BCT_assertNear;
[_cActive, "first contact should open the stance window"] call BCT_assertTrue;
[_cSource select 0, "contact", "alertness should name its source"] call BCT_assertEqual;
[_cAc, _baseAc, 0.005, "first contact must leave aiming accuracy alone"] call BCT_assertNear;
[(_cSource select 1) isNotEqualTo [], format ["a seen enemy should leave a perceived anchor (got %1)", _cSource]] call BCT_assertTrue;

private _crouched = [{ unitPos _unit == "Middle" }, 4, 0.1] call BCT_waitUntil;
[_crouched, format ["first contact should crouch the soldier (unitPos=%1)", unitPos _unit]] call BCT_assertTrue;
sleep 1.5;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "the window's ticks must not raise suppression"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "aim must stay at baseline through the alert window"] call BCT_assertNear;

// 2. A dead squadmate: alertness, not suppression.
private _casualty = [];
isNil {
	call _reset;
	[_unit, [[5, getPosATL _unit, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
	_casualty = [_unit getVariable ["bcombat_suppression_level", -1], [_unit] call bcombat_fnc_alert_raw];
};
[_casualty select 0, 0, "a casualty must not add suppression"] call BCT_assertEqual;
[_casualty select 1, bcombat_alert_casualty, 0.5, "a casualty should raise alertness by bcombat_alert_casualty"] call BCT_assertNear;

// 3. Fire-induced events still suppress: a hit, and a close explosion. A distant explosion only alerts.
private _hit = [];
isNil {
	call _reset;
	[_unit, [[2, getPosATL _unit, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
	_hit = [_unit getVariable ["bcombat_suppression_level", -1], [_unit] call bcombat_fnc_alert_raw];
};
[_hit select 0, ceil ((bcombat_penalty_wounded * (1 - _skill)) max 1), "a hit should still suppress"] call BCT_assertEqual;
[_hit select 1, 0, "a hit should not raise alertness"] call BCT_assertEqual;

private _near = [];
private _far = [];
isNil {
	call _reset;
	[_unit, [[4, (getPosATL _unit) vectorAdd [10, 0, 0], time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
	_near = [_unit getVariable ["bcombat_suppression_level", -1], [_unit] call bcombat_fnc_alert_raw];
	call _reset;
	[_unit, [[4, (getPosATL _unit) vectorAdd [0, 60, 0], time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
	_far = [_unit getVariable ["bcombat_suppression_level", -1], [_unit] call bcombat_fnc_alert_raw, [_unit] call bcombat_fnc_alert_source];
};
[(_near select 0) > 0, format ["an explosion 10 m away should suppress (level=%1)", _near select 0]] call BCT_assertTrue;
[_near select 1, 0, "an explosion 10 m away should not raise alertness"] call BCT_assertEqual;
[_far select 0, 0, "an explosion 60 m away must not suppress"] call BCT_assertEqual;
[_far select 1, bcombat_alert_noise, 0.5, "an explosion 60 m away should raise alertness by bcombat_alert_noise"] call BCT_assertNear;
[(_far select 2) select 0, "explosion", "a distant explosion should name its source"] call BCT_assertEqual;

// 4. Decay on read, and diminishing returns when events stack.
isNil {
	call _reset;
	_unit setVariable ["bcombat_alert", [40, time - bcombat_alert_half_life, "contact", [], -1]];
};
[[_unit] call bcombat_fnc_alert_raw, 20, 0.5, "alertness should halve after one half-life"] call BCT_assertNear;
isNil {
	_unit setVariable ["bcombat_alert", [50, time, "contact", [], -1]];
	[_unit, 50, "casualty"] call bcombat_fnc_alert_raise;
};
[[_unit] call bcombat_fnc_alert_raw, 75, 0.5, "stacked alertness should accumulate with diminishing returns"] call BCT_assertNear;

// 5. A zero setting turns the event off entirely: no alertness and no stance window.
private _origContact = bcombat_alert_contact;
bcombat_alert_contact = 0;
private _off = [];
isNil {
	call _reset;
	[_unit, [[0, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_process_danger_queue;
	_off = [[_unit] call bcombat_fnc_alert_raw, [_unit] call bcombat_fnc_suppression_is_active];
};
bcombat_alert_contact = _origContact;
[_off select 0, 0, "bcombat_alert_contact = 0 should raise no alertness"] call BCT_assertEqual;
[_off select 1, "bcombat_alert_contact = 0 should open no stance window"] call BCT_assertFalse;

// 6. Group escalation keeps its old skill gate: a casualty (25) escalates an average soldier's group to COMBAT
// (25 x (1 - 0.5) > 5) but not a skilled one's (25 x (1 - 0.9) <= 5). Alertness itself is not skill-scaled.
// Fresh soldiers far from the enemy: one that knows an enemy stays in COMBAT whatever setBehaviour says.
private _escalated = [];
private _calm = [];
{
	private _s = _x;
	private _u = [west, [7900, 5400 + _forEachIndex * 200, 0]] call BCT_spawnUnit;
	_u allowDamage false;
	_u allowFleeing 0;
	_u disableAI "PATH";
	_calm pushBack _u;
	if !([_u, 8] call BCT_waitUnitInit) then { continue; };
	(group _u) setBehaviour "AWARE";
	sleep 0.5;
	isNil {
		_u setVariable ["bcombat_skill", _s];
		private _before = behaviour _u;
		[_u, [[5, getPosATL _u, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
		_escalated pushBack [_s, _before, behaviour _u, [_u] call bcombat_fnc_alert_raw];
	};
} forEach [0.9, 0.5];
[count _escalated == 2, "both escalation-case soldiers should initialize"] call BCT_assertTrue;
if (count _escalated == 2) then {
	_escalated params ["_skilled", "_average"];
	[_skilled select 1, "AWARE", "the skilled soldier's group should start AWARE"] call BCT_assertEqual;
	[_skilled select 2, "AWARE", "a casualty must not escalate a skilled soldier's group (skill 0.9)"] call BCT_assertEqual;
	[_skilled select 3, bcombat_alert_casualty, 0.5, "a skilled soldier is still alerted in full"] call BCT_assertNear;
	[_average select 1, "AWARE", "the average soldier's group should start AWARE"] call BCT_assertEqual;
	[_average select 2, "COMBAT", "a casualty should escalate an average soldier's group (skill 0.5)"] call BCT_assertEqual;
};
[_calm] call BCT_cleanup;

// Effective readiness must not leak into the event accumulator. The engine owns the identity.
// Control only the knowledge timestamps, so this does not depend on visibility refreshing every tick.
isNil {
	call _reset;
	_unit reveal [_enemy, 4];
	[_unit findNearestEnemy _unit, _enemy, "Watch fixture needs a known enemy"] call BCT_assertEqual;
	private _savedKnowledge = bcombat_fnc_get_target_knowledge;
	private _ageTest = 9.99;
	private _rangeTest = 150;
	private _errorTest = 30;
	bcombat_fnc_get_target_knowledge = { [true, _ageTest, _errorTest, (getPosASL _unit) vectorAdd [_rangeTest,0,1]] };
	_unit setVariable ["bcombat_alert", [25, time - 60, "contact", [], -1]];
	private _expiry = _unit getVariable ["bcombat_suppression_timeout_mid", -1];
	[[_unit] call bcombat_fnc_alertness, 20, "Fresh precise contact supports readiness"] call BCT_assertEqual;
	[[_unit] call bcombat_fnc_alertness, 20, "Same-time reads are stable"] call BCT_assertEqual;
	[[_unit] call bcombat_fnc_alert_raw, 6.25, 0.001, "Watching does not refresh raw alert"] call BCT_assertNear;
	private _savedGain = bcombat_alert_contact;
	bcombat_alert_contact = 0;
	[[_unit] call bcombat_fnc_alertness, 6.25, 0.001, "Disabled contact ignores the floor"] call BCT_assertNear;
	bcombat_alert_contact = _savedGain;
	[_unit, 8, "gunfire"] call bcombat_fnc_alert_raise;
	[[_unit] call bcombat_fnc_alert_raw, 13.75, 0.001, "Gain starts from raw readiness"] call BCT_assertNear;
	{
		_ageTest = _x select 0;
		_errorTest = _x select 1;
		_rangeTest = _x select 2;
		[[_unit] call bcombat_fnc_alertness, 13.75, 0.001, format ["Expired or uncertain contact %1", _x]] call BCT_assertNear;
	} forEach [[10,1,30],[-1,1,30],[1,6.1,30],[1,1,151]];
	[_unit getVariable ["bcombat_suppression_timeout_mid", -1], _expiry, "Watching cannot alter posture expiry"] call BCT_assertEqual;
	bcombat_fnc_get_target_knowledge = _savedKnowledge;
};

// 7. Background gunfire: every soldier who hears an enemy shot gains alertness, the leader's men too; a shot from his
// own side, his own included, gives half. The gain falls with the square of the distance over the hearing range and
// scales with loudness; shots within one window coalesce. It neither suppresses nor opens the crouch window.
[["B_556x45_Ball"] call bcombat_fnc_ammo_loudness, 35 / 40, 0.001, "5.56 mm should be 35/40 as loud as a rifle round"] call BCT_assertNear;
[["B_127x99_Ball"] call bcombat_fnc_ammo_loudness, 3, 0.001, ".50 cal should be 3 times as loud"] call BCT_assertNear;
[["NoSuchAmmo_xyz"] call bcombat_fnc_ammo_loudness, 1, 0.001, "an unknown ammo class should count as an ordinary rifle round"] call BCT_assertNear;

private _member = (group _unit) createUnit ["B_Soldier_F", [7900, 4610, 0], [], 0, "NONE"];
_member allowDamage false;
_member allowFleeing 0;
_member disableAI "PATH";
private _friend = [west, [7900, 4700, 0]] call BCT_spawnUnit;
_friend allowDamage false;
_friend disableAI "PATH";
private _bgInit = ([_member, 8] call BCT_waitUnitInit) && { [_friend, 8] call BCT_waitUnitInit };
[_bgInit, "background gunfire listeners should initialize"] call BCT_assertTrue;
[leader _member != _member, "the squadmate must not lead its group"] call BCT_assertTrue;

private _shotFrom = (getPosATL _member) vectorAdd [45, 0, 0];
private _expect = { params ["_d", "_r", "_l"]; bcombat_alert_gunfire * _l * (1 - _d / _r) ^ 2 };
private _clear = {
	{
		[_x] call bcombat_fnc_suppression_end;
		_x setVariable ["bcombat_alert", nil];
		_x setVariable ["bcombat_alert_gunfire_window", nil];
	} forEach [_unit, _member, _friend];
};
private _bg = [];
isNil {
	call _clear;
	// G1: one rifle shot 45 m away, hearing range 450 m.
	[_enemy, objNull, _shotFrom, 450, 1] call bcombat_fnc_soundalert;
	_bg pushBack [
		[_member] call bcombat_fnc_alert_raw,
		_member getVariable ["bcombat_suppression_level", -1],
		[_member] call bcombat_fnc_suppression_is_active,
		([_member] call bcombat_fnc_alert_source) select 0
	];
	// G2: the same shot again within the window adds nothing; a louder one adds only the excess.
	[_enemy, objNull, _shotFrom, 450, 1] call bcombat_fnc_soundalert;
	_bg pushBack ([_member] call bcombat_fnc_alert_raw);
	[_enemy, objNull, _shotFrom, 450, 2] call bcombat_fnc_soundalert;
	_bg pushBack ([_member] call bcombat_fnc_alert_raw);
	// G3: once the window has passed, the next shot counts again, with diminishing returns.
	_member setVariable ["bcombat_alert_gunfire_window", [time - bcombat_alert_gunfire_window - 0.01, 0]];
	[_enemy, objNull, _shotFrom, 450, 1] call bcombat_fnc_soundalert;
	_bg pushBack ([_member] call bcombat_fnc_alert_raw);
	// G4: a shot at the edge of hearing range is worth far less; a grenade relay (loudness 0) gives no gain.
	call _clear;
	[_enemy, objNull, (getPosATL _member) vectorAdd [360, 0, 0], 450, 1] call bcombat_fnc_soundalert;
	_bg pushBack ([_member] call bcombat_fnc_alert_raw);
	call _clear;
	[_enemy, objNull, _shotFrom, 450] call bcombat_fnc_soundalert;
	_bg pushBack ([_member] call bcombat_fnc_alert_raw);
};
_bg params ["_g1", "_g2same", "_g2loud", "_g3", "_g4far", "_g4grenade"];
_g1 params ["_g1Alert", "_g1Level", "_g1Window", "_g1Source"];
private _distM = (_member distance _shotFrom);
private _one = [_distM, 450, 1] call _expect;
[_g1Alert, _one, 0.05, format ["G1: a squadmate should gain the shot's alertness (expected %1)", _one]] call BCT_assertNear;
[_g1Level, 0, "G1: heard gunfire must not suppress"] call BCT_assertEqual;
[_g1Window, "G1: background gunfire must not open the crouch window"] call BCT_assertFalse;
[_g1Source, "gunfire", "G1: background gunfire should name its source"] call BCT_assertEqual;
[_g2same, _g1Alert, 0.01, "G2: the same shot again within the window should add nothing"] call BCT_assertNear;
private _two = [_distM, 450, 2] call _expect;
private _loudExpect = _g1Alert + (100 - _g1Alert) * (_two - _one) / 100;
[_g2loud, _loudExpect, 0.05, format ["G2: a louder shot within the window should add only its excess (expected %1)", _loudExpect]] call BCT_assertNear;
private _g3Expect = _g2loud + (100 - _g2loud) * _one / 100;
[_g3, _g3Expect, 0.05, format ["G3: after the window, a shot should count again with diminishing returns (expected %1)", _g3Expect]] call BCT_assertNear;
[_g4far < _one / 5, format ["G4: a shot near the edge of hearing range should count far less (%1 vs %2)", _g4far, _one]] call BCT_assertTrue;
[_g4grenade, 0, "G4: a relay without loudness should raise no alertness"] call BCT_assertEqual;

// G5: a friendly shot and the soldier's own shot give the friendly weight, with no anchor on the friendly shooter.
private _g5f = [];
isNil {
	call _clear;
	[_friend, objNull, _shotFrom, 450, 1] call bcombat_fnc_soundalert;
	_g5f pushBack [[_member] call bcombat_fnc_alert_raw, [_member] call bcombat_fnc_alert_source];
	call _clear;
	[_member, objNull, getPosATL _member, 450, 1] call bcombat_fnc_soundalert;
	_g5f pushBack [[_member] call bcombat_fnc_alert_raw, [_unit] call bcombat_fnc_alert_raw];
	[[_member] call bcombat_fnc_alert_source, ["gunfire", [], -1], "Own shots cannot borrow a known enemy position"] call BCT_assertEqual;
};
[(_g5f select 0) select 1, ["gunfire", [], -1], "Friendly reports supply no fix"] call BCT_assertEqual;
(_g5f select 0) params ["_fAlert", "_fSource"];
private _fExpect = [_distM, 450, bcombat_alert_gunfire_friendly] call _expect;
[_fAlert, _fExpect, 0.05, format ["G5: a friendly shot should give the friendly weight (expected %1)", _fExpect]] call BCT_assertNear;
[(_fSource select 1) isEqualTo [] || { (_fSource select 1) distance2D (getPosASL _friend) > 5 }, format ["G5: a friendly shot must not anchor on the friendly shooter (%1)", _fSource]] call BCT_assertTrue;
(_g5f select 1) params ["_ownAlert", "_ownLeader"];
[_ownAlert, bcombat_alert_gunfire * bcombat_alert_gunfire_friendly, 0.05, "G5: a soldier's own shot should give the friendly weight at full strength"] call BCT_assertNear;
[_ownLeader > 0, "G5: his leader beside him should hear the shot too"] call BCT_assertTrue;

// G6: no gain when the listener's hearing is disabled, or when the setting is 0.
private _g5 = [];
isNil {
	call _clear;
	_member disableAI "HEARING";
	[_enemy, objNull, _shotFrom, 450, 1] call bcombat_fnc_soundalert;
	_g5 pushBack ([_member] call bcombat_fnc_alert_raw);
	_member enableAI "HEARING";
	private _origGunfire = bcombat_alert_gunfire;
	bcombat_alert_gunfire = 0;
	[_enemy, objNull, _shotFrom, 450, 1] call bcombat_fnc_soundalert;
	_g5 pushBack ([_member] call bcombat_fnc_alert_raw);
	bcombat_alert_gunfire = _origGunfire;
};
[_g5 select 0, 0, "G6: a soldier whose hearing is disabled should not be alerted by gunfire"] call BCT_assertEqual;
[_g5 select 1, 0, "G6: bcombat_alert_gunfire = 0 should raise no alertness"] call BCT_assertEqual;
// Force only pre-reveal uncertainty. Use the live leader and the real relay handler.
isNil {
	private _original = [bcombat_fnc_knprec, bcombat_alert_noise, bcombat_alert_gunfire];
	bcombat_fnc_knprec = { 10 };
	{
		_x params ["_bgGain", "_notice", "_expected", "_kind"];
		call _clear;
		bcombat_alert_noise = _notice;
		bcombat_alert_gunfire = _bgGain;
		[_enemy, objNull, getPosATL _unit, 50, 1, _kind] call bcombat_fnc_soundalert;
		[(_unit getVariable ["bcombat_alert", []]) param [0, 0], _expected, 0.01, format ["One hearing contribution for %1", _x]] call BCT_assertNear;
		[[_unit] call bcombat_fnc_suppression_is_active, _notice > 0, "Only leader notice supplies posture"] call BCT_assertEqual;
		if (_kind == "grenade") then {
			[isNil { _unit getVariable "bcombat_alert_gunfire_window" }, "Grenades do not consume the gunfire window"] call BCT_assertTrue;
		};
	} forEach [[8,10,10,"gunshot"],[8,0,8,"gunshot"],[0,10,10,"gunshot"],[0,0,0,"gunshot"],[16,10,16,"gunshot"],[16,10,10,"grenade"]];
	bcombat_fnc_knprec = _original select 0;
	bcombat_alert_noise = _original select 1;
	bcombat_alert_gunfire = _original select 2;
};
call _clear;
[[_member, _friend]] call BCT_cleanup;

call _reset;
bcombat_danger_max_distance = _origDangerMaxDist;
[[_unit, _enemy]] call BCT_cleanup;
