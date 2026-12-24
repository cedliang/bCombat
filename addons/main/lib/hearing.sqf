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

	if (isNull _enemy || { _unit distance _enemy < bcombat_danger_distance }) then {
		if (!(behaviour _leader in ["COMBAT", "STEALTH"]) && { [_grp] call bcombat_fnc_group_can_escalate }) then {
			if (bcombat_debug_enable && { 50 in bcombat_debug_levels }) then {
				private _dist = if (isNull _enemy) then { -1 } else { _unit distance _enemy };
				private _msg = format ["bcombat_fnc_danger() - unit=%1, enemy=%2, distance=%3", _unit, _enemy, _dist];
				[_msg, 50] call bcombat_fnc_debug;
			};

			[_grp, "COMBAT"] call bcombat_fnc_combat_order_note;
			_grp setBehaviour "COMBAT";
		} else {
			// Close danger keeps a squad bCombat put in COMBAT from getting its behaviour back (lib/combat_order.sqf).
			// The note above says so itself, after it has read how long the squad had been quiet.
			[_grp] call bcombat_fnc_combat_order_stir;
		};
	};
};

// How loud a round's report is, relative to an ordinary rifle round: the ammo's audibleFire over BulletBase's 40
// (5.56 mm is 35, 7.62 mm 45, .50 cal 120). Cached per ammo class.
bcombat_ammo_loudness = createHashMap;

bcombat_fnc_ammo_loudness = {
	params [["_ammo", "", [""]]];

	private _loudness = bcombat_ammo_loudness get _ammo;
	if (isNil "_loudness") then {
		private _cfg = configFile >> "CfgAmmo" >> _ammo;
		_loudness = if (isClass _cfg) then { ((getNumber (_cfg >> "audibleFire")) / 40) max 0 } else { 1 };
		bcombat_ammo_loudness set [_ammo, _loudness];
	};
	_loudness
};

// Background gunfire: every soldier who hears a shot, aimed at him or not, grows more alert, so a sustained fight keeps
// a whole squad switched on and its alertness drains once the shooting stops. Enemy fire counts in full. His own side's
// fire, his own shots included, counts at bcombat_alert_gunfire_friendly: it says a fight is on, not where the danger
// is. Near misses stay suppression (the Suppressed handler). Nearer and louder shots count for more: the gain falls
// with the square of the distance over the shot's hearing range. Shots heard within one window coalesce, so a soldier
// in a firefight pays for about one raise a second: only a gain larger than the window's largest so far applies, and
// only its excess.
bcombat_alert_gunfire_window = 1;
bcombat_alert_gunfire_friendly = 0.5;
// The loudness factor's ceiling, so a heavy machine gun does not swamp everything else heard.
bcombat_alert_gunfire_loudness_max = 3;

// Apply the side factor before the loudness cap, and the noise floor last.
bcombat_fnc_gunfire_gain = {
	params ["_dist", "_maxdist", "_loudness", "_hostile"];
	if (bcombat_alert_gunfire <= 0 || { _maxdist <= 0 } || { _loudness <= 0 }) exitWith { 0 };
	if (!_hostile) then { _loudness = _loudness * bcombat_alert_gunfire_friendly; };
	private _gain = bcombat_alert_gunfire * (_loudness min bcombat_alert_gunfire_loudness_max) * ((1 - _dist / _maxdist) max 0) ^ 2;
	[0, _gain] select (_gain >= 0.1)
};

bcombat_fnc_gunfire_excess = {
	params ["_unit", "_gain"];
	(_unit getVariable ["bcombat_alert_gunfire_window", [-1e6, 0]]) params ["_windowStart", "_applied"];
	private _raise = _gain;
	if (time - _windowStart < bcombat_alert_gunfire_window) then {
		_raise = _gain - _applied;
	} else {
		_windowStart = time;
	};
	if (_raise <= 0) exitWith { 0 };
	_unit setVariable ["bcombat_alert_gunfire_window", [_windowStart, _gain]];
	_raise
};

bcombat_fnc_gunfire_raise = {
	params ["_unit", "_shooter", "_raise"];
	if (_raise <= 0) exitWith { false };
	// A friendly report gives no new directional information, even if another enemy is known.
	if (isNull _shooter) exitWith { [_unit, _raise, "gunfire", [], -1] call bcombat_fnc_alert_raise };
	([_unit, _shooter] call bcombat_fnc_get_threat_anchor) params ["_ok", "_anchorASL", "_error"];
	[_unit, _raise, "gunfire", [[], _anchorASL] select _ok, [-1, _error] select _ok] call bcombat_fnc_alert_raise
};

bcombat_fnc_hearing_leader = {
	params ["_listener", "_unit", "_bullet", "_pos", "_posDist"];
	private _notice = 0;
	private _prec = [_listener, _unit] call bcombat_fnc_knprec;

	if (bcombat_debug_enable && { 60 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_soundalert() - unit = %1, bullet = %2, distance = %3, prec = %4", _unit, _bullet, _posDist, _prec];
		[_msg, 60] call bcombat_fnc_debug;
	};

	if (!(isPlayer (leader _listener)) && { _prec >= 2 }) then {
		private _grp = group _listener;

		// Switch to aware if needed
		if (behaviour _listener == "SAFE" && { [_grp] call bcombat_fnc_group_can_escalate }) then {
			[_grp, "AWARE"] call bcombat_fnc_combat_order_note;
			_grp setBehaviour "AWARE";
		};

		if (_posDist < bcombat_danger_distance) then {
			[_listener, objNull] call bcombat_fnc_danger;
		};

		// Heard gunfire alerts the leader: a crouch window and alertness, no suppression.
		if (_listener getVariable ["bcombat_suppression_level", 0] < 5 && { bcombat_alert_noise > 0 }) then {
			// The posture window is independent of the strongest report in this second.
			_notice = bcombat_alert_noise;
			[_listener, 10, 0, 0, time + 5 + random 10, time + 30 + random 30, objNull] call bcombat_fnc_fsm_trigger;
		};

		if (
			bcombat_allow_investigate
			&& { [_listener, _unit] call bcombat_fnc_search_source_allowed }
			&& { _posDist < bcombat_investigate_max_distance }
			&& { _posDist > 25 }
			&& { !([_listener, _unit] call bcombat_fnc_is_visible) }
			&& { time - (_listener getVariable ["bcombat_investigate_time", -15]) > 15 }
		) then {
			private _nenemy = _listener findNearestEnemy _listener;

			if (isNull _nenemy || { _nenemy == _unit } || { assignedTarget _listener == _unit }) then {
				[_listener, _pos, _prec, _unit] call bcombat_fnc_investigate;
			};
		};
	};
	_notice
};

// A shot or a grenade heard: raises the alertness of every local AI soldier within earshot (the shooter's enemies in
// full, his own side and the shooter himself at the friendly weight), then alerts opposing group leaders
// (AWARE, danger escalation, investigation). _loudness 0 means no background-gunfire alertness (grenade blasts reach
// alertness through the danger queue's explosion cause).
bcombat_fnc_soundalert = {
	params [
		["_unit", objNull, [objNull]],
		["_bullet", objNull, [objNull]],
		["_pos", [], [[]]],
		["_maxdist", 0, [0]],
		["_loudness", 0, [0]],
		["_kind", "", [""]]
	];

	if (isNull _unit || { count _pos < 2 } || { _maxdist <= 0 }) exitWith {};

	if (_kind == "") then { _kind = ["grenade", "gunshot"] select (count _this >= 5); };
	private _units = _pos nearEntities ["CAManBase", _maxdist];

	{
		if ([_x] call bcombat_fnc_is_ai_unit && { _x checkAIFeature "HEARING" }) then {
			private _posDist = _pos distance _x;
			private _hostile = [_x, _unit] call bcombat_fnc_is_enemy;
			private _notice = if (_hostile && { _x == leader _x }) then {
				[_x, _unit, _bullet, _pos, _posDist] call bcombat_fnc_hearing_leader
			} else { 0 };
			if (_kind == "gunshot") then {
				private _background = [_posDist, _maxdist, _loudness, _hostile] call bcombat_fnc_gunfire_gain;
				private _gain = _background max _notice;
				if (_gain > 0) then {
					[_x, [objNull, _unit] select _hostile, [_x, _gain] call bcombat_fnc_gunfire_excess] call bcombat_fnc_gunfire_raise;
				};
			} else {
				// The grenade relay's leader notice is separate from the gunshot window.
				if (_notice > 0) then { [_x, _unit, _notice] call bcombat_fnc_gunfire_raise; };
			};
		};
	} forEach _units;
};

bcombat_fnc_investigate = {
	if (canSuspend) exitWith { [bcombat_fnc_investigate, _this] call CBA_fnc_directCall };
	params [["_leader", objNull, [objNull]], ["_pos", [], [[]]], ["_prec", 0, [0]], ["_source", objNull, [objNull]]];

	if (!bcombat_allow_investigate || { isNull _leader } || { count _pos < 2 }) exitWith {};
	if !([_leader, _source] call bcombat_fnc_search_source_allowed) exitWith {};
	if !([_leader, _pos] call bcombat_fnc_unit_can_inspect_pos) exitWith {};

	private _group = group _leader;
	if (leader _group != _leader || { !([_leader] call bcombat_fnc_is_ai_unit) }
		|| { !(_leader checkAIFeature "HEARING") }) exitWith {};

	private _groupUnits = units _group;
	private _scoutsSent = 0;

	private _sortable = _groupUnits apply { [_pos distanceSqr _x, _x] };
	_sortable sort true;

	{
		if (_scoutsSent >= 2) exitWith {};
		private _unit = _x select 1;

		if (
			[_unit] call bcombat_fnc_can_search
			&& { canFire _unit }
			&& { [_unit, _pos] call bcombat_fnc_unit_can_inspect_pos }
		) then {
			private _order = [_unit] call bcombat_fnc_order_snapshot;
			private _destination = _pos;
			if (_prec > 5) then {
				private _nearpos = [_pos, (_prec min ((_leader distance _pos) / 2)) max 5] call bcombat_fnc_random_pos;
				if ([_unit, _nearpos] call bcombat_fnc_unit_can_inspect_pos) then {
					_destination = _nearpos;
				};
			};

			if (!bcombat_allow_investigate || { group _unit != _group } || { leader _group != _leader }
				|| { !([_leader] call bcombat_fnc_is_ai_unit) } || { !(_leader checkAIFeature "HEARING") }
				|| { !([_unit, _order, true] call bcombat_fnc_order_intact) }
				|| { !([_unit] call bcombat_fnc_can_search) } || { !canFire _unit }
				|| { !([_unit, _source] call bcombat_fnc_search_source_allowed) }
				|| { !([_unit, _destination] call bcombat_fnc_unit_can_inspect_pos) }) then { continue };
			[_unit, _destination, "investigate", _source, time] call bcombat_fnc_search_move;
			_unit setVariable ["bcombat_debug_last_move", ["investigate", time]];
			[_unit, _destination, time + 20] call bcombat_fnc_scout_begin;
			_leader setVariable ["bcombat_investigate_time", time];
			_scoutsSent = _scoutsSent + 1;
		};
	} forEach _sortable;
};
