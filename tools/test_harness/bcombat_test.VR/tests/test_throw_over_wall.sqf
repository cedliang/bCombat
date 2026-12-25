// The check before a hand grenade (bcombat_fnc_throw_envelope) against walls in front of the thrower: it refuses the wall whose top
// lies between the line of the eye and the arc of the grenade, and what it allows gets over.
// Cases: thing, metres from its face, stance, the answer expected. The enemy is 30 m away.
private _saved = [bcombat_degradation_distance, +bcombat_grenades_timeout];
bcombat_degradation_distance = -1;
bcombat_grenades_timeout = [0, 0];
private _lanes = [];
{
	_x params ["_class", "_away", "_stance", "_expected"];
	private _at = [2600 + 80 * _forEachIndex, 3000, 0];
	private _wall = objNull;
	if (_class != "") then {
		_wall = createVehicle [_class, _at vectorAdd [0, 15, 0], [], 0, "CAN_COLLIDE"];
		_wall allowDamage false;
		(boundingBoxReal [_wall, "Geometry"]) params ["_mn", "_mx"];
		_wall setPosATL (_at vectorAdd [0, _away + ((_mx select 1) - (_mn select 1)) / 2, 0]);
	};
	private _unit = [west, _at] call BCT_spawnUnit;
	private _enemy = [east, _at vectorAdd [0, 30, 0]] call BCT_spawnUnit;
	{ _x allowDamage false; } forEach [_unit, _enemy];
	_enemy disableAI "ALL";
	{ _unit disableAI _x; } forEach ["TARGET", "AUTOTARGET", "PATH", "FSM"];
	(group _unit) setBehaviourStrong "COMBAT";
	(group _unit) setCombatMode "YELLOW";
	_unit setUnitPos _stance;
	_unit setPosATL _at;
	_unit setDir 0;
	{ _unit removeMagazines _x; } forEach (magazines _unit select { isThrowable _x });
	_unit addMagazine "HandGrenade";
	_unit setVariable ["BCT_burst", -1];
	_unit addEventHandler ["FiredMan", {
		params ["_unit", "_weapon", "", "", "", "", "_shot"];
		if (_weapon != "Throw") exitWith {};
		_shot setVariable ["BCT_by", _unit];
		_shot addEventHandler ["Explode", {
			params ["_shot", "_pos"];
			private _unit = _shot getVariable "BCT_by";
			_unit setVariable ["BCT_burst", (_pos select 1) - ((getPosASL _unit) select 1)];
		}];
	}];
	_lanes pushBack [format ["%1 %2 m %3", _class, _away, _stance], _unit, _enemy, _wall, _expected];
} forEach [
	["", 0, "MIDDLE", true],
	["Land_HBarrier_5_F", 0.8, "MIDDLE", true],
	["Land_Wall_IndCnc_4_F", 0.8, "MIDDLE", false],
	["Land_Wall_IndCnc_4_F", 1.4, "MIDDLE", false],
	["Land_Wall_IndCnc_4_F", 3, "MIDDLE", true],
	["Land_Wall_IndCnc_4_F", 1.1, "UP", false],
	["Land_Wall_IndCnc_4_F", 2.3, "UP", true],
	["Land_Mil_WallBig_4m_F", 3, "MIDDLE", false]
];
[{ (_lanes findIf { stance (_x select 1) != (["CROUCH", "STAND"] select (unitPos (_x select 1) == "Up")) }) < 0 }, 6] call BCT_waitUntil;
sleep 1;
{
	_x params ["_name", "_unit", "_enemy", "", "_expected"];
	private _answer = [_unit, _enemy, bcombat_grenades_distance, 5] call bcombat_fnc_grenade_throwable;
	[_answer, _expected, _name + ": the answer of the check"] call BCT_assertEqual;
	if (_answer) then {
		// He may have thrown by himself already, at the last maintenance pass: the same throw at the same enemy.
		private _own = ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw" || { (_unit getVariable "BCT_burst") != -1 };
		[_own || { [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_enemy, "frag"]] call bcombat_fnc_task_set },
			format ["%1: the throw should be accepted (running: %2)", _name, [_unit] call bcombat_fnc_task_get_name]] call BCT_assertTrue;
	};
} forEach _lanes;
[{ (_lanes findIf { (_x select 4) && { ((_x select 1) getVariable "BCT_burst") == -1 } }) < 0 }, 20] call BCT_waitUntil;
{
	_x params ["_name", "_unit", "", "", "_expected"];
	if (_expected) then { [(_unit getVariable "BCT_burst") > 15, format ["%1: an allowed grenade should get over (burst %2 m ahead)", _name, _unit getVariable "BCT_burst"]] call BCT_assertTrue; };
} forEach _lanes;

{ _x params ["", "_unit", "_enemy", "_wall"]; if (!isNull _wall) then { deleteVehicle _wall; }; [[_unit, _enemy]] call BCT_cleanup; } forEach _lanes;
bcombat_degradation_distance = _saved select 0;
bcombat_grenades_timeout = _saved select 1;
