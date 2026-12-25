// Two arms in every mission, for the last stride of an ordinary hop: neither an upright start nor a takeover. Goes in
// front of fight.sqf together with landing.sqf (run.py --extra landing.sqf stop_arms.sqf).
// The dev feature is on in every field. In both arms bCombat asks whether one more stride would bring him behind his cover.
// In every second field he takes it, in the others the answer is written down and he stops as he would without the part.
// So the same runs are known in both arms, and up to that moment nothing sets them apart.
//
//   [ST] T  the answer was yes: number, soldier, field, man, arm (1 takes the stride), time, metres left, stride, stance,
//           how many metres his run had
//   [ST] E  ten and twenty seconds later: number, seconds, alive, hits since, rounds since
bcombat_dev_body = true;
MS_mission = _this select 0;
MS_arm = { params ["_u"]; private _id = _u getVariable "MS_id"; !isNil "_id" && { ((_id select 0) + MS_mission) mod 2 == 1 } };
ST_n = 0;
ST_ask = bcombat_fnc_hop_run_on;
ST_note = {
	params ["_unit", "_hop", "_dist", "_stride"];
	ST_n = ST_n + 1;
	_hop set ["ST", ST_n];
	if (isNil { _unit getVariable "ST_hits" }) then {
		_unit setVariable ["ST_hits", 0];
		_unit setVariable ["ST_shots", 0];
		_unit addEventHandler ["Hit", { params ["_unit"]; _unit setVariable ["ST_hits", (_unit getVariable "ST_hits") + 1]; }];
		_unit addEventHandler ["Fired", { params ["_unit"]; _unit setVariable ["ST_shots", (_unit getVariable "ST_shots") + 1]; }];
	};
	diag_log text format ["[ST] T %1", ([ST_n, netId _unit] + (_unit getVariable "MS_id") + [parseNumber ([_unit] call MS_arm), time toFixed 2, _dist toFixed 2, _stride toFixed 2, stance _unit, (_hop get "dist") toFixed 1]) joinString "|"];
	{
		[{ time >= (_this select 0) }, {
			params ["", "_n", "_after", "_unit", "_hits", "_shots"];
			if (isNull _unit) exitWith {};
			diag_log text format ["[ST] E %1", [_n, _after, parseNumber alive _unit, (_unit getVariable "ST_hits") - _hits, (_unit getVariable "ST_shots") - _shots] joinString "|"];
		}, [time + _x, ST_n, _x, _unit, _unit getVariable "ST_hits", _unit getVariable "ST_shots"]] call CBA_fnc_waitUntilAndExecute;
	} forEach [10, 20];
};
bcombat_fnc_hop_run_on = {
	params ["_unit", "_hop"];
	private _yes = _this call ST_ask;
	if (_yes && { !("kneel" in _hop) } && { !("takeover" in _hop) } && { !isNil { _unit getVariable "MS_id" } }) then {
		if !("ST" in _hop) then { _this call ST_note; };
		_yes = [_unit] call MS_arm;
	};
	_yes
};
