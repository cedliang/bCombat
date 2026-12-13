// This layout runs only on the settled owner. Keep both surviving members
// facing the subject. A physical screen blocks the second view until opened.
params ["_base", "_reverse", "_hidden"];
private _targets = [[-9, 0, 0], [9, 0, 0]];
if (_reverse) then { reverse _targets };
BCR_standing = BCR_units - [BCR_subject];
private _point = _base vectorAdd [0, 24, 0];
BCR_reference = AGLToASL (_point vectorAdd [0, 0, 1.55]);
private _aim = _point vectorAdd [0, 0, 1];
BCR_wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [[8.25, -8.25] select _reverse, 2, 0], [], 0, "CAN_COLLIDE"];
BCR_wall setDir 0;
// With both screened, keep the first screen even after opening the second.
BCR_fixedWall = objNull;
if (_hidden) then {
	BCR_fixedWall = createVehicle ["Land_CncWall4_F", _base vectorAdd [[-8.25, 8.25] select _reverse, 2, 0], [], 0, "CAN_COLLIDE"];
	BCR_fixedWall setDir 0;
};
BCR_sites = _targets apply { _base vectorAdd _x };
for "_step" from 1 to 2 do {
	if (BCR_units findIf { !local _x || { !alive _x } } >= 0) exitWith {};
	BCR_subject setPosATL _point;
	BCR_subject setUnitPos "UP";
	{
		_x setUnitPos "UP";
		_x setPosATL (BCR_sites select _forEachIndex);
		_x setDir (_x getDir _aim);
		_x doWatch _aim;
	} forEach BCR_standing;
	sleep 0.8;
};
BCR_bodyRead = {
	params ["_kind"];
	private _data = [];
	{
		private _v = [_x, "VIEW", BCR_subject];
		private _centre = (getPosASL BCR_subject) vectorAdd [0, 0, 0.8];
		_data pushBack [BCR_units find _x, local _x, alive _x,
			BCR_loaded && { [_x] call bcombat_fnc_is_in_detail_range },
			BCR_loaded && { [_x] call bcombat_fnc_is_ai_unit }, _x distance2D (BCR_sites select _forEachIndex),
			_v checkVisibility [eyePos _x, BCR_reference], _v checkVisibility [eyePos _x, eyePos BCR_subject],
			(_x getVariable ["bcombat_alert", []]) param [2, ""], _v checkVisibility [eyePos _x, _centre]];
	} forEach BCR_standing;
	[_kind, _data] call BCR_emit;
};
BCR_units findIf { !local _x || { !alive _x } || { BCR_loaded && { !(_x getVariable ["bcombat_init_done", false]) } } } < 0
	&& { BCR_subject distance2D _point < 0.5 }
