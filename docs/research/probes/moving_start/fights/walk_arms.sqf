// Two arms in every mission, for the end of a walk to cover. Goes in front of fight.sqf together with landing.sqf
// (run.py --extra landing.sqf walk_arms.sqf), or behind it at the end of XEH_postInit.sqf in a scratch build.
// The dev feature is on everywhere. In both arms bCombat asks, as it gives the doMove, whether its goal shall lie past the
// spot. In every second field it does, in the others the answer is written down and he is sent to the spot itself. So the
// same walks are known in both arms, and up to that moment nothing sets them apart. In a fight without fields each squad
// draws its arm when one of its men asks for the first time.
//
//   [WA] T  the answer was yes: number, soldier, field or squad, man, arm (1 is sent past), time, metres left, speed, stance,
//           seconds since the request
//   [WA] S  of these, the first frame within a metre of the spot in which he still walks by Arma's MOVE and is open to the
//           threat: number, time, metres left, speed, stance. Seen from outside, the same way in both arms.
//   [WA] E  2, 10 and 20 seconds after either: number, T or S, seconds, alive, hits since, rounds since
bcombat_dev_body = true;
bcombat_cover_walk_past = true;
if (!isNil "_this" && { _this isEqualType [] } && { (_this param [0, ""]) isEqualType 0 }) then { MS_mission = _this select 0; };
WA_n = 0;
WA_walks = [];
WA_ask = bcombat_fnc_cover_walk_goal;
WA_arm = {
	params ["_unit"];
	private _id = _unit getVariable "MS_id";
	if (!isNil "_id") exitWith { [_id select 0, _id select 1, ((_id select 0) + MS_mission) mod 2] };
	private _group = group _unit;
	if (isNil { _group getVariable "WA_arm" }) then { _group setVariable ["WA_arm", floor random 2]; };
	[parseNumber ((netId _group splitString ":") select 1), 0, _group getVariable "WA_arm"]
};
WA_later = {
	params ["_unit", "_n", "_kind"];
	{
		[{ time >= (_this select 0) }, {
			params ["", "_n", "_kind", "_after", "_unit", "_hits", "_shots"];
			if (isNull _unit) exitWith {};
			diag_log text format ["[WA] E %1", [_n, _kind, _after, parseNumber alive _unit, (_unit getVariable "WA_hits") - _hits, (_unit getVariable "WA_shots") - _shots] joinString "|"];
		}, [time + _x, _n, _kind, _x, _unit, _unit getVariable "WA_hits", _unit getVariable "WA_shots"]] call CBA_fnc_waitUntilAndExecute;
	} forEach [2, 10, 20];
};
bcombat_fnc_cover_walk_goal = {
	params ["_unit", "_pos", "_threatASL", "_threat"];
	private _goal = _this call WA_ask;
	WA_walks = WA_walks select { (_x select 1) != _unit };
	if (_goal isEqualTo []) exitWith { [] };
	WA_n = WA_n + 1;
	if (isNil { _unit getVariable "WA_hits" }) then {
		_unit setVariable ["WA_hits", 0];
		_unit setVariable ["WA_shots", 0];
		_unit addEventHandler ["Hit", { params ["_unit"]; _unit setVariable ["WA_hits", (_unit getVariable "WA_hits") + 1]; }];
		_unit addEventHandler ["Fired", { params ["_unit"]; _unit setVariable ["WA_shots", (_unit getVariable "WA_shots") + 1]; }];
	};
	([_unit] call WA_arm) params ["_squad", "_man", "_arm"];
	private _asked = (_unit getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" && { (_x select 2) == "requested" } };
	private _since = if (_asked isEqualTo []) then { -1 } else { time - ((_asked select -1) select 0) };
	diag_log text format ["[WA] T %1", [WA_n, netId _unit, _squad, _man, _arm, time toFixed 2, (_unit distance2D _pos) toFixed 2, (vectorMagnitude velocity _unit) toFixed 2, stance _unit, _since toFixed 2] joinString "|"];
	[_unit, WA_n, "T"] call WA_later;
	WA_walks pushBack [WA_n, _unit, _pos, _threatASL, _threat];
	[[], _goal] select _arm
};
addMissionEventHandler ["EachFrame", {
	private _over = [];
	{
		_x params ["_n", "_unit", "_pos", "_threatASL", "_threat"];
		if (!alive _unit || { ([_unit] call bcombat_fnc_cover_target) isEqualTo [] }) then { _over pushBack _n; continue };
		if (_unit distance2D _pos > 1 || { currentCommand _unit != "MOVE" } || { [_unit] call bcombat_fnc_hop_active }) then { continue };
		if ([_unit, getPosASL _unit, _threatASL, _threat] call bcombat_fnc_cover_shoulders_hidden) then { continue };
		_over pushBack _n;
		diag_log text format ["[WA] S %1", [_n, time toFixed 2, (_unit distance2D _pos) toFixed 2, (vectorMagnitude velocity _unit) toFixed 2, stance _unit] joinString "|"];
		[_unit, _n, "S"] call WA_later;
	} forEach WA_walks;
	if (_over isNotEqualTo []) then { WA_walks = WA_walks select { !((_x select 0) in _over) }; };
}];
