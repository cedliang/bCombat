// The leader stays put from here on, so only the member can take a halt move. It faces the enemy, and so does the
// formation: a leader that turned round later would swing the member's slot to the other side of it.
_ldr disableAI "PATH";
_ldr setDir 0;
_grp setFormDir 0;
_settled = [{
	vectorMagnitude (velocity _sub) < 0.2 && { currentCommand _sub == "" }
}, 20, 0.2] call BCT_waitUntil;
[_settled, "fixture: the member should settle near its slot again"] call BCT_assertTrue;
// Members in COMBAT stand a few metres off their slots (the engine's formation spreads them); put this one on its slot,
// so the walls below stand where the case expects relative to it.
// It can stand well off its slot (15 to 20 m in this fixture), and one setPos does not always take on a soldier the
// engine is about to walk, so place it until it stays.
private _slot = formationPosition _sub;
private _placed = [{
	_sub setPosATL _slot;
	sleep 0.5;
	_sub distance2D _slot < 1
}, 10, 0] call BCT_waitUntil;
[_placed, format ["fixture: the member should stay on its slot (%1 m off)", _sub distance2D _slot]] call BCT_assertTrue;
private _subHome = getPosATL _sub;

// A tall wall square to the enemy, its middle 7 m east and 3 m north of the slot: the member stands in the open 3 m
// beyond its end, and its lee is inside the 8 m leash and at least the 3 m shortest halt move away.
private _wall = createVehicle ["Land_Stone_8m_F", _slot vectorAdd [7, 3, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_walls pushBack _wall;
_cleanup pushBack _wall;
// The cases judge cover against where the member places the enemy. Refresh that from the setup's reveal, which can
// be 40 s old by now (test_halt_cover_guards runs its halt detection cases first).
_sub reveal [_enemy, 4];
[{ ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }, 5, 0.1] call BCT_waitUntil;
sleep 0.5;
private _threatASL = ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 1;
[([_sub, _threatASL, _enemy] call bcombat_fnc_unit_in_cover) select 0, format [
	"fixture: the member should stand in the open (placed enemy %1 m from the enemy, member %2 m east of it, %3 m off its slot)",
	if (_threatASL isEqualTo []) then { -1 } else { round (_threatASL distance2D _enemy) },
	round (((getPosATL _sub) select 0) - ((getPosATL _enemy) select 0)), (_sub distance2D _slot) toFixed 1
]] call BCT_assertFalse;

#include "halt_try.sqf"
