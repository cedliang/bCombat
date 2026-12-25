// What a man in cover can see and shoot at, for 10 s from the begin of each hold after his first leader has fallen. It only
// watches. Goes behind leaderless_arms.sqf and in front of fight.sqf (run.py --extra leaderless_arms.sqf leaderless_sight.sqf).
//
//   [LS] H  number, field, man, arm (1 has the part), nobody leads (1) or an ordinary hold (0), mission time, weapon
//   [LS] S  five times a second, "|" between the fields (names in leaderless_sight.py): number, seconds from the hold, the man, and
//           behind them each living enemy near him, "," between his fields
//   [LS] X  the watch is over: number, seconds, why
//
// Lines: 0 to 1, checkVisibility. From his eye, from his shoulder as bCombat's line-of-fire check takes it, and from where his
// rifle is now, to the enemy's head or chest, the better of the two; then from eye and shoulder to the place he believes the enemy at.
// "Kneeling" and "upright" are the eye's line from 1.15 and 1.6 m over the ground where he is.
LS_n = 0;
LS_open = [];
LS_id = { params ["_x"]; if (isNull _x) then { -1 } else { (_x getVariable ["MS_id", [-1, 99]]) select 1 } };
LS_line = {
	params ["_from", "_to", "_lod", "_unit", "_foe"];
	private _best = 0;
	{ _best = _best max ([_unit, _lod, _foe] checkVisibility [_from, _x]); } forEach _to;
	_best toFixed 2
};
LS_foe = {
	params ["_unit", "_foe", "_eye", "_shoulder", "_rifle", "_mates", "_kneeling", "_upright"];
	(_unit targetKnowledge _foe) params ["_group", "_own", "_seen", "_endangered", "", "_error", "_believed"];
	private _known = _group || _own;
	private _true = [eyePos _foe, aimPos _foe];
	// The believed place is one point. Head and chest lie over it as over the enemy's true one.
	private _there = if (_known) then { _true apply { _believed vectorAdd (_x vectorDiff (aimPos _foe)) } } else { [] };
	private _to = (aimPos _foe) vectorDiff _shoulder;
	private _length = vectorMagnitude _to;
	private _way = vectorNormalized _to;
	private _mate = _mates findIf {
		private _at = (aimPos _x) vectorDiff _shoulder;
		private _along = _at vectorDotProduct _way;
		_along > 0.3 && { _along < _length } && { vectorMagnitude (_at vectorDiff (_way vectorMultiply _along)) < 0.6 }
	};
	[
		[_foe] call LS_id, parseNumber _group, parseNumber _own, (_unit knowsAbout _foe) toFixed 1,
		([999, time - _seen] select (_seen > 0)) toFixed 2, ([999, time - _endangered] select (_endangered > 0)) toFixed 1,
		(if (_known) then { _believed distance (aimPos _foe) } else { -1 }) toFixed 2, (if (_known) then { (_believed select 2) - ((aimPos _foe) select 2) } else { 0 }) toFixed 2,
		_length toFixed 0,
		[_eye, _true, "VIEW", _unit, _foe] call LS_line, [_shoulder, _true, "FIRE", _unit, _foe] call LS_line, [_rifle, _true, "FIRE", _unit, _foe] call LS_line,
		[_eye, _there, "VIEW", _unit, _foe] call LS_line, [_shoulder, _there, "FIRE", _unit, _foe] call LS_line,
		[_kneeling, _true, "VIEW", _unit, _foe] call LS_line, [_upright, _true, "VIEW", _unit, _foe] call LS_line,
		(acos (((_unit weaponDirection currentWeapon _unit) vectorCos _to) min 1 max -1)) toFixed 0,
		parseNumber (_mate >= 0)
	] joinString ","
};
LS_sample = {
	params ["_watch"];
	_watch params ["_n", "_unit", "_begun", "_place"];
	private _eye = eyePos _unit;
	private _shoulder = [_unit] call bcombat_fnc_lof_muzzle_pos;
	private _rifle = (_unit modelToWorldVisualWorld (_unit selectionPosition "righthand")) vectorAdd ((_unit weaponDirection currentWeapon _unit) vectorMultiply 0.6);
	private _foes = allUnits select { alive _x && { _x distance2D _unit < 600 } && { [side group _x, side group _unit] call BIS_fnc_sideIsEnemy } };
	private _mates = (units group _unit) select { alive _x && { _x != _unit } };
	(weaponState _unit) params ["", "", "", "", ["_ammo", -1], ["_round", 0], ["_magazine", 0]];
	private _state = _unit getVariable "bcombat_fire_state";
	private _task = [_unit] call bcombat_fnc_task_get_name;
	private _aim = aimPos _unit;
	private _feet = getPosASL _unit;
	diag_log text ("[LS] S " + (([
		_n, (time - _begun) toFixed 2, stance _unit, (animationState _unit) call MS_anim, unitPos _unit, _unit getVariable ["bcombat_stance", ""],
		(vectorMagnitude velocity _unit) toFixed 1, (_unit distance2D _place) toFixed 2, (getForcedSpeed _unit) toFixed 2,
		["over", "held"] select ([_unit, "move"] call bcombat_fnc_owner_holds), parseNumber ([_unit] call bcombat_fnc_is_leaderless), parseNumber ([_unit] call bcombat_fnc_cover_moving),
		currentCommand _unit, (expectedDestination _unit) param [1, ""],
		[assignedTarget _unit] call LS_id, [getAttackTarget _unit] call LS_id,
		(_task splitString "_") param [3, ""], if (isNil "_state") then { -1 } else { [_state getOrDefault ["enemy", objNull]] call LS_id },
		if (isNil "_state") then { "" } else { [parseNumber (_state getOrDefault ["visible", false]), parseNumber (_state getOrDefault ["directActive", false]), parseNumber (_state getOrDefault ["engaged", false])] joinString "" },
		parseNumber (_unit getVariable ["bcombat_lof_blocked", false]), parseNumber ((_unit getVariable ["bcombat_lof_suppress_until", 0]) > time),
		(["FIREWEAPON", "TARGET", "AUTOTARGET", "WEAPONAIM"] apply { parseNumber (_unit checkAIFeature _x) }) joinString "",
		round (_unit getVariable ["bcombat_suppression_level", 0]), (getSuppression _unit) toFixed 2, (damage _unit) toFixed 2,
		_ammo, _round toFixed 2, _magazine toFixed 2, unitCombatMode _unit, behaviour _unit,
		count (MS_events getOrDefault [["shot", _unit getVariable "MS_id"], []]), count (MS_events getOrDefault [["pass", _unit getVariable "MS_id"], []]),
		(_aim apply { _x toFixed 2 }) joinString "/", ((_eye select 2) - ((getPosASL _unit) select 2)) toFixed 2, _unit getVariable ["bcombat_peek_stance", ""]
	] + (_foes apply { [_unit, _x, _eye, _shoulder, _rifle, _mates, _feet vectorAdd [0, 0, 1.15], _feet vectorAdd [0, 0, 1.6]] call LS_foe })) joinString "|"));
};
LS_said = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_u", "_activity", "_phase"];
	private _args = _this;
	_args call LS_said;
	if (_activity == "cover" && { _phase == "holding" }) then {
		isNil {
			private _id = _u getVariable "MS_id";
			if (isNil "_id") exitWith {};
			if (isNil { MS_events get ["death", [_id select 0, 0]] }) exitWith {};
			LS_n = LS_n + 1;
			{ diag_log text format ["[LS] X %1|%2|another hold", _x select 0, (time - (_x select 2)) toFixed 2]; } forEach (LS_open select { (_x select 1) == _u });
			LS_open = LS_open select { (_x select 1) != _u };
			diag_log text ("[LS] H " + ([LS_n, _id select 0, _id select 1, ((_id select 0) + MS_mission) mod 2, parseNumber ([_u] call bcombat_fnc_is_leaderless), time toFixed 2, currentWeapon _u] joinString "|"));
			LS_open pushBack [LS_n, _u, time, getPosATL _u, time];
		};
	};
};
addMissionEventHandler ["EachFrame", {
	private _over = [];
	{
		_x params ["_n", "_unit", "_begun", "", "_next"];
		private _why = ["", "dead"] select (!alive _unit);
		if (_why == "" && { time - _begun > 10.05 }) then { _why = "10 s"; };
		if (_why != "") then {
			diag_log text format ["[LS] X %1|%2|%3", _n, (time - _begun) toFixed 2, _why];
			_over pushBack _n;
		} else {
			if (time >= _next) then {
				_x set [4, _next + 0.2];
				[_x] call LS_sample;
			};
		};
	} forEach LS_open;
	if (_over isNotEqualTo []) then { LS_open = LS_open select { !((_x select 0) in _over) }; };
}];
