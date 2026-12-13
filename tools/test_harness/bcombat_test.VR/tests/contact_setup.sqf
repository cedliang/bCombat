#include "halt_setup.sqf"
private _savedContact = bcombat_allow_contact_cover;
bcombat_allow_contact_cover = false;
bcombat_cover_mode = 1;
// Establish the formation before opening fire. Otherwise vanilla can split the pair
// into separate LEADER PLANNED steps and the fixture never exercises formation admission.
// Keep the leader from choosing its own shooting stop on seeing the target.
// The member under test retains all of its AI features.
_ldr disableAI "TARGET";
_ldr disableAI "AUTOTARGET";
_ldr disableAI "AUTOCOMBAT";
_ldr forceSpeed 1.1;
_ldr doMove (_base vectorAdd [0, 70, 0]);
private _nextFollow = -1;
private _ready = [{
	// COMBAT may split the pair during setup. Request formation after the leader starts
	// and wait for the real formation command before testing any bCombat admission.
	if (vectorMagnitude velocity _ldr >= 0.5 && { time >= _nextFollow } && { !([_sub] call bcombat_fnc_in_formation) }) then {
		_sub doFollow _ldr;
		_nextFollow = time + 3;
	};
	vectorMagnitude velocity _ldr >= 0.5 && { [_sub] call bcombat_fnc_in_formation }
		&& { [_sub, _enemy] call bcombat_fnc_fresh_contact }
}, 20, 0.1] call BCT_waitUntil;
[_ready, format ["Moving formation needed cmd=%1 plan=%2 leader=%3 fresh=%4", currentCommand _sub, expectedDestination _sub,
	velocity _ldr, [_sub, _enemy] call bcombat_fnc_fresh_contact]] call BCT_assertTrue;
_grp setCombatMode "YELLOW";
_ldr setUnitCombatMode "YELLOW";
_sub setUnitCombatMode "YELLOW";
private _slot = formationPosition _sub;
private _wall = createVehicle ["Land_BagFence_Long_F", _slot vectorAdd [5,3,0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
// Raise the fence enough to shield a crouching body while allowing a standing peek.
_wall setPosATL (_slot vectorAdd [5,3,0.23]);
_cleanup pushBack _wall;
{
	private _side = createVehicle ["Land_BagFence_Long_F", _slot vectorAdd [_x,3,0], [], 0, "CAN_COLLIDE"];
	_side setDir 0;
	_side setPosATL (_slot vectorAdd [_x,3,0.23]);
	_cleanup pushBack _side;
} forEach [2.3,7.7];
