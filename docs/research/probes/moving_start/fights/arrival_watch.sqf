// Watches both arms of upright_arms.sqf from the request until 20 s after it and at least 12 s into the hold. Goes in
// front of upright_arms.sqf (run.py --extra upright_arms.sqf arrival_watch.sqf reads them in that order). It changes nothing.
//
//   [AW] S  four samples a second. Fields: field, man, number of the request, arm, seconds from the request, seconds from
//           the hold (-1 before), stance, unitPos, bCombat's stance and peek, animation, eye height above his feet,
//           offset from the spot along the line to the nearest enemy (+ towards him) and across it (+ right), body
//           heading off that line, speed, suppression level, ammo in the magazine, seconds left to reload, his own last sight
//           of an enemy in seconds, then for each living enemy
//           "number:head,chest,0.6 m,0.9 m screened (1) or open (0):seconds since he saw him:error of the place he holds:targets him"
//   [AW] H  one hit: field, man, request, seconds from the request, from the hold, stance, eye height, part, height of the hit, peek
//   [AW] L  what bCombat's owner log says about him from the request on
AW_on = [];
AW_open = { params ["_foe", "_u", "_point"]; ([_foe, "FIRE", _u] checkVisibility [eyePos _foe, _point]) > 0.5 };
AW_hold = { params ["_r", "_t"]; if ((_r getOrDefault ["end", ""]) == "holding") then { _t - (_r get "endT") } else { -1 } };
AW_begin = {
	params ["_r"];
	private _u = _r get "u";
	private _i = AW_on findIf { ((_x select 0) get "u") == _u };
	if (_i >= 0) exitWith {};
	AW_on pushBack [_r, 0, count AW_on];
	_u setVariable ["AW", _r];
	_u addEventHandler ["HitPart", {
		{
			_x params ["_u", "_shooter", "", "_at", "", "_part"];
			private _r = _u getVariable "AW";
			if (alive _u && { !isNil "_r" }) then {
				private _t = time - (_r get "t");
				diag_log text format ["[AW] H %1", ([(_u getVariable "MS_id") joinString "|", _t toFixed 2, ([_r, _t] call AW_hold) toFixed 2, stance _u,
					((eyePos _u select 2) - (getPosASL _u select 2)) toFixed 2, _part param [0, ""], ((_at select 2) - (getPosASL _u select 2)) toFixed 2,
					_u getVariable ["bcombat_peek_stance", ""], (_shooter getVariable ["MS_id", [0, -1]]) select 1] joinString "|")];
			};
		} forEach [_this select 0];
	}];
};
AW_sample = {
	params ["_r"];
	private _u = _r get "u";
	private _t = time - (_r get "t");
	private _pos = getPosASL _u;
	private _group = (_u getVariable "MS_id") select 0;
	private _foes = allUnits select { side group _x == east && { alive _x } && { ((_x getVariable ["MS_id", [-1, 0]]) select 0) == _group } };
	private _near = _foes param [0, objNull];
	private _line = if (isNull _near) then { 0 } else { (_r get "cover") getDir _near };
	private _off = _pos vectorDiff (_r get "cover");
	private _east = _off select 0; private _north = _off select 1;
	private _seen = -1;
	private _them = _foes apply {
		private _k = _x targetKnowledge _u;
		private _mine = _u targetKnowledge _x;
		if ((_mine select 2) > 0) then { private _age = time - (_mine select 2); if (_seen < 0 || { _age < _seen }) then { _seen = _age; }; };
		private _open = [eyePos _u, aimPos _u, _pos vectorAdd [0, 0, 0.6], _pos vectorAdd [0, 0, 0.9]];
		private _foe = _x;
		format ["%1:%2:%3:%4:%5", (_x getVariable "MS_id") select 1, (_open apply { [1, 0] select ([_foe, _u, _x] call AW_open) }) joinString "",
			([-1, time - (_k select 2)] select ((_k select 2) > 0)) toFixed 1, ((AGLToASL (_k select 6)) distance2D _pos) toFixed 1, [0, 1] select (assignedTarget _x == _u)]
	};
	private _reload = (weaponState _u) param [6, 0];
	diag_log text format ["[AW] S %1", ([(_u getVariable "MS_id") joinString "|", parseNumber ([_u] call MS_arm), _t toFixed 2, ([_r, _t] call AW_hold) toFixed 2, stance _u, unitPos _u,
		_u getVariable ["bcombat_stance", ""], _u getVariable ["bcombat_peek_stance", ""], animationState _u, ((eyePos _u select 2) - (_pos select 2)) toFixed 2,
		(_east * sin _line + _north * cos _line) toFixed 2, (_east * cos _line - _north * sin _line) toFixed 2, round (((getDir _u) - _line + 540) mod 360 - 180),
		(vectorMagnitude velocity _u) toFixed 1, round (_u getVariable ["bcombat_suppression_level", 0]), _u ammo currentWeapon _u, _reload toFixed 1, _seen toFixed 1, _r getOrDefault ["end", ""],
		_them joinString ";"] joinString "|")];
};
addMissionEventHandler ["EachFrame", {
	{ if ((_x getOrDefault ["dryWhy", "-"]) == "" && { !(_x get "behind") }) then { [_x] call AW_begin; }; } forEach MS_open;
	{
		_x params ["_r", "_next"];
		private _u = _r get "u";
		private _t = time - (_r get "t");
		if (alive _u && { time >= _next } && { _t < 20 || { ([_r, _t] call AW_hold) < 12 && { "end" in _r } && { (_r get "end") == "holding" } } }) then { _x set [1, time + 0.2499]; [_r] call AW_sample; };
	} forEach AW_on;
}];
AW_said = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_u", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];
	private _args = _this;
	isNil {
		private _r = _u getVariable "AW";
		if (!isNil "_r") then { diag_log text format ["[AW] L %1", ([(_u getVariable "MS_id") joinString "|", (time - (_r get "t")) toFixed 2, _activity, _phase, _outcome, _reason] joinString "|")]; };
	};
	_args call AW_said
};
