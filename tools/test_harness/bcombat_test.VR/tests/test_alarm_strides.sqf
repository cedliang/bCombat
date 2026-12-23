// Long strides under Arma's alarm: a leader who has stood on the squad's MOVE route switches AUTOCOMBAT off for the
// planning moment, so his order shows and Arma plans the route ahead. Nobody gets an order.
//   G1-G9  guards: the setting, his pause, a recent round, hit or suppression, his own sighting, a mission lock,
//          an order of SAFE, a follower, the tries from one spot, and the case that may stride
//   G10    a leader well ahead of his squad waits for it
//   S1-S2  the moment itself, ordered AWARE and ordered COMBAT: lock off, order kept or borrowed, a long path,
//          everything given back
//   E1-E5  exits that give the lock back: a round in the moment, bCombat switched off, a change of group, a death,
//          and a moment in which Arma plans nothing, which must be short and start a new pause
// The squad is ordered AWARE or COMBAT by the test; Arma's alarm comes from an opponent who stays known behind walls.
// Maintenance would keep starting strides of its own, so the settings are on only inside each check.
private _saved = [bcombat_allow_long_strides, bcombat_allow_alarm_strides, bcombat_stride_leader_pause, bcombat_stride_alarm_pause];
bcombat_allow_long_strides = false;
bcombat_allow_alarm_strides = false;
bcombat_stride_leader_pause = 0;
bcombat_stride_alarm_pause = 0;
// His own strides leave the squad behind. Only G10 is about that.
private _lead = bcombat_stride_alarm_lead;
bcombat_stride_alarm_lead = 1e5;

private _base = [3500, 600, 0];
private _g = createGroup [west, true];
private _team = [];
for "_i" from 0 to 5 do {
	private _pos = _base vectorAdd [[0, 5, -5, 10, -10, 15] select _i, -5 * _i, 0];
	private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
	_u setPosATL _pos;
	_u setDir 0;
	_u allowDamage false;
	_team pushBack _u;
};
{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _team;
_g setBehaviour "AWARE";
_g setCombatMode "YELLOW";
// With rounds to fire, a leader on his way past the walls can pause to shoot at them or be sent to attack.
_g enableAttack false;
{
	private _u = _x;
	{ _u removeMagazine _x } forEach magazines _u;
	_u setAmmo [currentWeapon _u, 0];
} forEach _team;
private _wp = _g addWaypoint [_base vectorAdd [0, 350, 0], 0];
_wp setWaypointType "MOVE";

// The opponent never moves or fires. Seen for 5 s, then out of sight inside a ring of walls, alive and known.
private _enemy = [east, _base vectorAdd [10, 60, 0]] call BCT_spawnUnit;
_enemy setPosATL (_base vectorAdd [10, 60, 0]);
_enemy allowDamage false;
{ _enemy disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
(group _enemy) setCombatMode "BLUE";
private _hide = _base vectorAdd [80, 160, 0];
// Tall walls: a leader who can see the place he believes the opponent to be is engaged, and may not plan.
private _walls = [[0, 2.3, 0], [0, -2.3, 0], [2.3, 0, 90], [-2.3, 0, 90]] apply {
	private _w = createVehicle ["Land_CncWall4_F", _hide vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"];
	_w setDir (_x select 2);
	_w
};
(leader _g) reveal [_enemy, 4];
[[{ combatBehaviour _g == "COMBAT" }, 10, 0.1] call BCT_waitUntil, "Arma's alarm went up"] call BCT_assertTrue;
sleep 4;
// The opponent goes behind the walls and the squad is told so. A reveal alone can leave an older belief standing, and a
// leader who can see the place he believes the opponent to be is rightly held.
private _vanish = {
	_enemy setPosATL _hide;
	_enemy setUnitPos "DOWN";
	{ _x forgetTarget _enemy } forEach units _g;
	(leader _g) reveal [_enemy, 4];
};
call _vanish;
// Their own shots and the sighting must be older than the quiet time.
sleep (bcombat_stride_alarm_quiet + 1);
[combatBehaviour _g, "COMBAT", "the alarm stays up with a living enemy out of sight"] call BCT_assertEqual;

// Runs _code unscheduled on the leader when he is free to plan, with both settings on.
private _with = {
	params ["_label", "_code", ["_order", "AWARE"]];
	_g setBehaviour _order;
	private _done = [{
		private _ok = false;
		isNil {
			bcombat_allow_long_strides = true;
			bcombat_allow_alarm_strides = true;
			private _l = leader _g;
			if (combatBehaviour _g == "COMBAT" && { [_l] call bcombat_fnc_can_stride }) then { _l call _code; _ok = true };
			bcombat_allow_long_strides = false;
			bcombat_allow_alarm_strides = false;
		};
		_ok
	}, 40, 0.02] call BCT_waitUntil;
	[_done, format ["%1 (refused: %2)", _label, [leader _g] call bcombat_fnc_stride_alarm_refusal]] call BCT_assertTrue;
	_done
};

["G9 a stopped leader under the alarm", {
	private _l = _this;
	private _no = { [[_l] call bcombat_fnc_can_stride, _this] call BCT_assertFalse };
	bcombat_allow_alarm_strides = false;
	"G1 experimental setting off" call _no;
	bcombat_allow_alarm_strides = true;
	bcombat_stride_alarm_pause = 30;
	"G2 leader has not stood long enough" call _no;
	bcombat_stride_alarm_pause = 0;
	_l setVariable ["bcombat_suppression_time", time - 2];
	"G3 a round passed him 2 s ago" call _no;
	_l setVariable ["bcombat_suppression_time", nil];
	_l setVariable ["bcombat_last_hit", time - 2];
	"G3 he was hit 2 s ago" call _no;
	_l setVariable ["bcombat_last_hit", nil];
	_l setVariable ["bcombat_suppression_level", 11];
	"G3 still suppressed" call _no;
	_l setVariable ["bcombat_suppression_level", 0];
	_l disableAI "AUTOCOMBAT";
	"G5 the mission switched AUTOCOMBAT off" call _no;
	[[_l] call bcombat_fnc_stride_try, "G5 no stride under a mission lock"] call BCT_assertFalse;
	[_l checkAIFeature "AUTOCOMBAT", "G5 the mission's lock is left alone"] call BCT_assertFalse;
	_l enableAI "AUTOCOMBAT";
	_g setBehaviour "SAFE";
	"G6 an order of SAFE" call _no;
	_g setBehaviour "AWARE";
	private _stood = _l getVariable "bcombat_stride_stood";
	_stood set [2, bcombat_stride_alarm_tries];
	"G8 enough tries from this spot" call _no;
	_stood set [2, 0];
	bcombat_stride_alarm_lead = _lead;
	private _mates = (units _g) select { _x != _l };
	private _places = _mates apply { getPosATL _x };
	{ _x setPosATL ((getPosATL _l) vectorAdd [0, -bcombat_stride_alarm_lead - 5, 0]) } forEach _mates;
	"G10 his squad is too far behind" call _no;
	[[_l] call bcombat_fnc_stride_alarm_refusal, "lead", "G10 the reason is his lead"] call BCT_assertEqual;
	{ _x setPosATL ((getPosATL _l) vectorAdd [0, -bcombat_stride_alarm_lead + 5, 0]) } forEach _mates;
	[[_l] call bcombat_fnc_can_stride, "G10 his squad is close enough"] call BCT_assertTrue;
	{ _x setPosATL (_places select _forEachIndex) } forEach _mates;
	bcombat_stride_alarm_lead = 1e5;
	private _follower = (units _g) select { _x != _l } select 0;
	[[_follower] call bcombat_fnc_can_stride, "G7 a follower keeps Arma's trips under the alarm"] call BCT_assertFalse;
	[[_l] call bcombat_fnc_can_stride, "G9 free again"] call BCT_assertTrue;
}] call _with;

// G4: an enemy in his own sight. The opponent stands up in the open in front of the leader until he has seen him.
private _l = leader _g;
_enemy setPosATL ((getPosATL _l) getPos [45, getDir _l]);
_enemy setUnitPos "UP";
private _seen = [{ ((_l targetKnowledge _enemy) param [2, -1]) > time - 1 }, 15, 0.1] call BCT_waitUntil;
if (_seen) then {
	isNil {
		bcombat_allow_long_strides = true;
		bcombat_allow_alarm_strides = true;
		[[_l] call bcombat_fnc_stride_alarm_quiet, "G4 an enemy in his own sight"] call BCT_assertFalse;
		bcombat_allow_long_strides = false;
		bcombat_allow_alarm_strides = false;
	};
} else {
	diag_log "[BCOMBAT_TEST] INFO G4 the leader never saw the opponent; case not checked";
};
call _vanish;
sleep (bcombat_stride_alarm_quiet + 1);

// S1, S2: the moment itself. About one moment in five gives no path at all (docs/plans/alarm_strides.md), so each order
// gets up to four. Everything else must hold in every one of them.
BCT_alarmPaths = [];
{
	private _order = _x;
	private _subject = objNull;
	for "_try" from 1 to 4 do {
		private _planned = [format ["S %1 a leader who plans", _order], {
			_subject = _this;
			BCT_alarmPaths = [];
			_this setVariable ["BCT_pathEh", _this addEventHandler ["PathCalculated", {
				params ["_u", "_path"];
				if (!isNil { _u getVariable "bcombat_stride" }) then { BCT_alarmPaths pushBack (_u distance2D (_path select -1)) };
			}]];
			private _before = [currentCommand _this, expectedDestination _this];
			[[_this] call bcombat_fnc_stride_try, "stride starts under the alarm"] call BCT_assertTrue;
			[_this checkAIFeature "AUTOCOMBAT", "AUTOCOMBAT off for the moment"] call BCT_assertFalse;
			[combatBehaviour _this, "AWARE", "his order reads AWARE"] call BCT_assertEqual;
			[[currentCommand _this, expectedDestination _this], _before, "no order given"] call BCT_assertEqual;
			[(units _g) findIf { _x != _subject && { !(_x checkAIFeature "AUTOCOMBAT") } }, -1, "nobody else is touched"] call BCT_assertEqual;
		}, _order] call _with;
		if (!_planned) then { break };
		[[{ isNil { _subject getVariable "bcombat_stride" } }, 2, 0.01] call BCT_waitUntil, "stride ends"] call BCT_assertTrue;
		[_subject checkAIFeature "AUTOCOMBAT", format ["S %1 AUTOCOMBAT given back", _order]] call BCT_assertTrue;
		[isNil { _subject getVariable "bcombat_stride_ai_state" }, "nothing left to restore"] call BCT_assertTrue;
		[combatBehaviour _subject, _order, format ["S %1 his order is as it was", _order]] call BCT_assertEqual;
		[behaviour _subject, "COMBAT", "the alarm applies to him again"] call BCT_assertEqual;
		private _logged = ((_subject getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "stride" }) apply { _x select 2 };
		[_logged select [count _logged - 2, 2], ["planning", "walking"], "the decision log names both steps"] call BCT_assertEqual;
		_subject removeEventHandler ["PathCalculated", _subject getVariable "BCT_pathEh"];
		_subject setVariable ["bcombat_stride_stood", nil];
		// Give his walk time to end before the next case needs him standing.
		sleep 1;
		if (BCT_alarmPaths isNotEqualTo []) then { break };
	};
	[BCT_alarmPaths isNotEqualTo [] && { selectMax BCT_alarmPaths > 60 }, format ["S %1 planned well beyond the next cover %2", _order, BCT_alarmPaths]] call BCT_assertTrue;
} forEach ["AWARE", "COMBAT"];

// E1-E4: exits that must give the lock back.
private _subject = objNull;
["E1 a round in the moment", {
	_subject = _this;
	[_this] call bcombat_fnc_stride_try;
	// No shooter, so bCombat's own reaction stays out and only the round's arrival counts.
	[_this, objNull, getPosATL _enemy, 3, objNull] call bcombat_fnc_bullet_incoming;
	[isNil { _this getVariable "bcombat_stride" }, "E1 the round ends the moment at once"] call BCT_assertTrue;
	[_this checkAIFeature "AUTOCOMBAT", "E1 AUTOCOMBAT back in the same frame"] call BCT_assertTrue;
}] call _with;

["E2 bCombat switched off in the moment", {
	_subject = _this;
	[_this] call bcombat_fnc_stride_try;
	bcombat_enable = false;
}] call _with;
[[{ _subject checkAIFeature "AUTOCOMBAT" }, 2, 0.02] call BCT_waitUntil, "E2 AUTOCOMBAT back with bCombat off"] call BCT_assertTrue;
bcombat_enable = true;
_subject setVariable ["bcombat_stride_stood", nil];

// The path handler is taken away, so the moment has to run out by itself.
private _begun = 0;
["E5 a moment without a path", {
	_subject = _this;
	bcombat_stride_alarm_pause = 5;
	(_this getVariable "bcombat_stride_stood") set [0, time - 6];
	[[_this] call bcombat_fnc_stride_try, "E5 stride starts after the pause"] call BCT_assertTrue;
	_begun = time;
	_this removeEventHandler ["PathCalculated", (_this getVariable "bcombat_stride") select 1];
	(_this getVariable "bcombat_stride_stood") params ["_since", "", "_tries"];
	[[_since, _tries], [time, 1], "E5 a try starts a new pause and is counted"] call BCT_assertEqual;
}] call _with;
[[{ isNil { _subject getVariable "bcombat_stride" } }, 2, 0.01] call BCT_waitUntil, "E5 the moment runs out"] call BCT_assertTrue;
[time - _begun < 0.6, format ["E5 AUTOCOMBAT was off for a fraction of a second (%1 s)", time - _begun]] call BCT_assertTrue;
[_subject checkAIFeature "AUTOCOMBAT", "E5 AUTOCOMBAT back"] call BCT_assertTrue;
bcombat_stride_alarm_pause = 0;
_subject setVariable ["bcombat_stride_stood", nil];
sleep 1;

["E3 a change of group in the moment", {
	_subject = _this;
	[_this] call bcombat_fnc_stride_try;
	[_this] joinSilent grpNull;
}] call _with;
[[{ _subject checkAIFeature "AUTOCOMBAT" }, 2, 0.02] call BCT_waitUntil, "E3 AUTOCOMBAT back after leaving the squad"] call BCT_assertTrue;
[isNil { _subject getVariable "bcombat_stride_ai_state" }, "E3 nothing left to restore"] call BCT_assertTrue;
private _gone = group _subject;
[_subject] joinSilent _g;
deleteGroup _gone;
sleep 1;

["E4 a death in the moment", {
	_subject = _this;
	[_this] call bcombat_fnc_stride_try;
	_this setDamage 1;
}] call _with;
sleep 1.5;
[isNil { _subject getVariable "bcombat_stride" } && { isNil { _subject getVariable "bcombat_stride_ai_state" } }, "E4 record and snapshot cleared on death"] call BCT_assertTrue;

[_team + [_enemy] + _walls] call BCT_cleanup;
bcombat_allow_long_strides = _saved select 0;
bcombat_allow_alarm_strides = _saved select 1;
bcombat_stride_leader_pause = _saved select 2;
bcombat_stride_alarm_pause = _saved select 3;
bcombat_stride_alarm_lead = _lead;
BCT_alarmPaths = nil;
