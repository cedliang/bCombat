// Which rule lays a man of a hold down. Goes behind leaderless_sight.sqf, changes nothing.
//   [LD] D  one posture bCombat worked out for him: hold, seconds from it, wanted posture ("" is no change), stance, command, what he
//           decided under the last fire and its posture, whether that still counts and he is at its place, whether he is
//           within the seconds of lying down under fire, suppression level, peek posture, whether a fire task has him, nobody leads
LD_said = bcombat_fnc_stance_set;
bcombat_fnc_stance_set = {
	params ["_unit", "_min"];
	private _args = _this;
	private _st = _args call LD_said;
	isNil {
		private _open = LS_open select { (_x select 1) == _unit };
		if (_open isEqualTo []) exitWith {};
		(_unit getVariable ["bcombat_evasive_cover", []]) params [["_choice", ""], "", ["_at", [0, 0, 0]], "", ["_duck", ""], "", ["_until", 0]];
		diag_log text ("[LD] D " + ([
			(_open select 0) select 0, (time - ((_open select 0) select 2)) toFixed 2, _st, stance _unit, currentCommand _unit, _choice, _duck,
			parseNumber (time < _until && { (getPosASL _unit) distance _at <= 1.25 }), parseNumber (time < _min), round (_unit getVariable ["bcombat_suppression_level", 0]),
			_unit getVariable ["bcombat_peek_stance", ""], parseNumber (([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire"), parseNumber ([_unit] call bcombat_fnc_is_leaderless)
		] joinString "|"));
	};
	_st
};
