// Two arms in every mission, for the last metre of a walk to cover. Goes in front of fight.sqf together with landing.sqf
// (run.py --extra landing.sqf walk_arms.sqf), or behind it at the end of XEH_postInit.sqf in a scratch build.
// The dev feature is on everywhere. In both arms bCombat asks, as it gives the doMove, whether its goal shall lie past the
// spot. In every second field it does, in the others the answer is written down and he is sent to the spot itself. So the
// same walks are known in both arms, and up to that moment nothing sets them apart. In a fight without fields each squad
// draws its arm when one of its men asks for the first time. WA_all = true gives every squad the part.
//
//   [WA] T  the answer was yes: number, soldier, field or squad, man, arm (1 is sent past), time, metres left, speed, stance,
//           seconds since the request
//   [WA] S  he came within a metre, still open, and walks on: soldier, time, metres left, speed, stance
//   [WA] E  ten and twenty seconds later: number, seconds, alive, hits since, rounds since
bcombat_dev_body = true;
if (!isNil "_this" && { _this isEqualType [] } && { (_this param [0, ""]) isEqualType 0 }) then { MS_mission = _this select 0; };
WA_n = 0;
WA_ask = bcombat_fnc_cover_walk_goal;
WA_arm = {
	params ["_unit"];
	private _id = _unit getVariable "MS_id";
	if (!isNil "_id") exitWith { [_id select 0, _id select 1, ((_id select 0) + MS_mission) mod 2] };
	private _group = group _unit;
	if (isNil { _group getVariable "WA_arm" }) then { _group setVariable ["WA_arm", floor random 2]; };
	[parseNumber ((netId _group splitString ":") select 1), 0, _group getVariable "WA_arm"]
};
if (isNil "WA_all") then { WA_all = false; };
WA_log = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_unit", "", "", "", ["_why", ""]];
	if ("last metre" in _why) then {
		private _to = [_unit] call bcombat_fnc_cover_target;
		diag_log text format ["[WA] S %1", [netId _unit, time toFixed 2, (if (_to isEqualTo []) then { -1 } else { _unit distance2D _to }) toFixed 2, (vectorMagnitude velocity _unit) toFixed 2, stance _unit] joinString "|"];
	};
	_this call WA_log
};
bcombat_fnc_cover_walk_goal = {
	params ["_unit", "_pos"];
	private _goal = _this call WA_ask;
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
	{
		[{ time >= (_this select 0) }, {
			params ["", "_n", "_after", "_unit", "_hits", "_shots"];
			if (isNull _unit) exitWith {};
			diag_log text format ["[WA] E %1", [_n, _after, parseNumber alive _unit, (_unit getVariable "WA_hits") - _hits, (_unit getVariable "WA_shots") - _shots] joinString "|"];
		}, [time + _x, WA_n, _x, _unit, _unit getVariable "WA_hits", _unit getVariable "WA_shots"]] call CBA_fnc_waitUntilAndExecute;
	} forEach [10, 20];
	[[], _goal] select (WA_all || { _arm == 1 })
};
