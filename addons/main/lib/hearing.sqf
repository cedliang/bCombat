// ----------------------------------------
// bCombat Library: hearing.sqf
// ----------------------------------------

bcombat_fnc_grenade_shooter = {
	(getShotParents _this) params [["_parent", objNull], ["_instigator", objNull]];
	[_parent, _instigator] select (!isNull _instigator)
};

bcombat_fnc_relay_grenade_explosion = {
	params ["_shooter", "_posASL"];

	if (!bcombat_enable || { !bcombat_allow_hearing } || { isNull _shooter } || { bcombat_hearing_grenade_distance <= 0 }) exitWith {};
	"bcombat_stats_hear_grenade" call bcombat_fnc_increment_player_stat;
	["bcombat_grenadeExploded", [_shooter, _posASL, bcombat_hearing_grenade_distance]] call CBA_fnc_globalEvent;
};

bcombat_fnc_danger = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];

	if (isNull _unit || { !alive _unit }) exitWith {};

	private _grp = group _unit;
	private _leader = leader _grp;

	if (isNull _grp || { !local _grp } || { isPlayer _leader }) exitWith {};

	if (
		!(behaviour _leader in ["COMBAT", "STEALTH"])
		&& { [_grp] call bcombat_fnc_group_can_escalate }
		&& { isNull _enemy || { _unit distance _enemy < bcombat_danger_distance } }
	) then {
		if (bcombat_debug_enable && { 50 in bcombat_debug_levels }) then {
			private _dist = if (isNull _enemy) then { -1 } else { _unit distance _enemy };
			private _msg = format ["bcombat_fnc_danger() - unit=%1, enemy=%2, distance=%3", _unit, _enemy, _dist];
			[_msg, 50] call bcombat_fnc_debug;
		};

		_grp setBehaviour "COMBAT";
	};
};

bcombat_fnc_soundalert = {
	params [
		["_unit", objNull, [objNull]],
		["_bullet", objNull, [objNull]],
		["_pos", [], [[]]],
		["_maxdist", 0, [0]]
	];

	if (isNull _unit || { count _pos < 2 } || { _maxdist <= 0 }) exitWith {};

	private _units = (_pos nearEntities ["CAManBase", _maxdist]) - [_unit];

	{
		if (
			[_x] call bcombat_fnc_is_ai_unit
			&& { _x == leader _x }
			&& { _x checkAIFeature "HEARING" }
			&& { [_x, _unit] call bcombat_fnc_is_enemy }
		) then {
			private _posDist = _pos distance _x;
			private _prec = [_x, _unit] call bcombat_fnc_knprec;

			if (bcombat_debug_enable && { 60 in bcombat_debug_levels }) then {
				private _msg = format ["bcombat_fnc_soundalert() - unit = %1, bullet = %2, distance = %3, prec = %4", _unit, _bullet, _posDist, _prec];
				[_msg, 60] call bcombat_fnc_debug;
			};

			[_x, _unit] call bcombat_fnc_reveal;

			if (!(isPlayer (leader _x)) && { _prec >= 2 }) then {
				private _grp = group _x;

				// Switch to aware if needed
				if (behaviour _x == "SAFE" && { [_grp] call bcombat_fnc_group_can_escalate }) then {
					_grp setBehaviour "AWARE";
				};

				if (_posDist < bcombat_danger_distance) then {
					[_x, objNull] call bcombat_fnc_danger;
				};

				// Heard gunfire alerts the leader (roadmap D1): a crouch window and alertness, no suppression.
				if (_x getVariable ["bcombat_suppression_level", 0] < 5 && { bcombat_alert_noise > 0 }) then {
					// The anchor is what the reveal above left the leader knowing, never the shooter's true position.
					([_x, _unit] call bcombat_fnc_get_threat_anchor) params ["_ok", "_anchorASL", "_error"];
					[_x, bcombat_alert_noise, "gunfire", [[], _anchorASL] select _ok, [-1, _error] select _ok] call bcombat_fnc_alert_raise;
					[_x, 10, 0, 0, time + 5 + random 10, time + 30 + random 30, objNull] call bcombat_fnc_fsm_trigger;
				};

				if (
					_posDist < bcombat_investigate_max_distance
					&& { _posDist > 25 }
					&& { !([_x, _unit] call bcombat_fnc_is_visible) }
					&& { time - (_x getVariable ["bcombat_investigate_time", -15]) > 15 }
				) then {
					private _nenemy = _x findNearestEnemy _x;

					if (isNull _nenemy || { _nenemy == _unit } || { assignedTarget _x == _unit }) then {
						[_x, _pos, _prec] call bcombat_fnc_investigate;
					};
				};
			};
		};
	} forEach _units;
}; 

bcombat_fnc_investigate = {
	params [["_leader", objNull, [objNull]], ["_pos", [], [[]]], ["_prec", 0, [0]]];

	if (!bcombat_allow_investigate || { isNull _leader } || { count _pos < 2 }) exitWith {};
	if !([_leader, _pos] call bcombat_fnc_unit_can_inspect_pos) exitWith {};

	private _group = group _leader;
	if (isNull _group) exitWith {};

	private _groupUnits = units _group;
	private _scoutsSent = 0;

	private _sortable = _groupUnits apply { [_pos distanceSqr _x, _x] };
	_sortable sort true;

	{
		if (_scoutsSent >= 2) exitWith {};
		private _unit = _x select 1;

		if (
			[_unit] call bcombat_fnc_is_ai_unit
			&& { canFire _unit }
			&& { [_unit] call bcombat_fnc_can_reposition }
			&& { !([_unit] call bcombat_fnc_is_command_busy) }
			&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
			&& { [_unit, _pos] call bcombat_fnc_unit_can_inspect_pos }
		) then {
			private _destination = _pos;
			if (_prec > 5) then {
				private _nearpos = [_pos, (_prec min ((_leader distance _pos) / 2)) max 5] call bcombat_fnc_random_pos;
				if ([_unit, _nearpos] call bcombat_fnc_unit_can_inspect_pos) then {
					_destination = _nearpos;
				};
			};

			_unit doMove _destination;
			_unit setVariable ["bcombat_debug_last_move", ["investigate", time]];
			[_unit, _destination, time + 20] call bcombat_fnc_scout_begin;
			_leader setVariable ["bcombat_investigate_time", time];
			_scoutsSent = _scoutsSent + 1;
		};
	} forEach _sortable;
};
