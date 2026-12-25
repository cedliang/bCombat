// An order that is not bCombat's own ends the fire pause at once, whoever gives it and however, and no pause is taken while it
// stands. Without an order the pause holds, and a mission's speed limit is never bCombat's to lift. The cases are in the fixture.
private _run = compile preprocessFileLineNumbers "tests\order_pause_fixture.sqf";
{ _x call BCT_assertTrue; } forEach ([["doMove", "commandMove", "player", "overwatch", "added", "edited", "squad", "capped", "stop",
	"none", "own", "route", "standing", "speed2", "speed0", "off"]] call _run);

// A look from cover, and an order during it.
// reaction   a reaction takes the look over in the frame a doMove comes. It drops the look's own memory of his orders, and a pause that
//            began then had nothing to compare with.
// moveTo     which Arma lets stand only under a STOP, here bCombat's own
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
{
	private _case = _x;
	private _at = [5200 + 200 * _forEachIndex, 9400, 0];
	private _u = [west, _at] call BCT_spawnUnit;
	private _e = [east, _at vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	_u setPosATL _at; _u setDir 0; _u allowDamage false; _u allowFleeing 0;
	_u disableAI "FSM"; // no reaction of his own before the one below
	_e allowDamage false; _e disableAI "ALL"; removeAllWeapons _e;
	private _g = group _u;
	_g setCombatMode "YELLOW"; _g setBehaviour "COMBAT"; _g setSpeedMode "LIMITED"; _g enableAttack false;
	[[_u] call BCT_waitUnitInit, _case + ": init"] call BCT_assertTrue;
	sleep 1;
	doStop _u;
	[_u, _u, _at, [], time + 30, time + 60] call BCT_fakeCoverHold;
	[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
	_u reveal [_e, 4];
	[[{ currentCommand _u == "STOP" && { !([_u] call bcombat_fnc_cover_stop_pending) } && { [_u, _e] call bcombat_fnc_is_visible } }, 5, 0.02] call BCT_waitUntil,
		_case + ": standing in cover with the enemy in view"] call BCT_assertTrue;
	[[_u, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_e, 2]] call bcombat_fnc_task_set, _case + ": begun"] call BCT_assertTrue;
	private _state = _u getVariable ["bcombat_fire_state", createHashMap];
	[[{ _state getOrDefault ["engaged", false] }, 2, 0.02] call BCT_waitUntil && { "holdOrder" in _state }, _case + ": under way, with the orders it began under"] call BCT_assertTrue;
	private _goal = _at vectorAdd [30, -10, 0];
	if (_case == "moveTo") then {
		[[{ _u getVariable ["bcombat_fire_stopped", false] }, 2, 0.02] call BCT_waitUntil, "moveTo: a voluntary look holds his speed"] call BCT_assertTrue;
		_u moveTo _goal;
	} else { isNil {
		_u doMove _goal;
		[_u, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_e, 2]] call bcombat_fnc_task_set;
	}; };
	if (_case == "reaction") then { [!("holdOrder" in _state), _case + ": the reaction has taken it over"] call BCT_assertTrue; };
	sleep 0.5;
	private _held = [{ _u getVariable ["bcombat_fire_stopped", false] }, 2, 0.02] call BCT_waitUntil;
	[_held, format ["%3: the order is not held up (speed %1, command %2, plan %4)", getForcedSpeed _u, currentCommand _u, _case, expectedDestination _u]] call BCT_assertFalse;
	[((expectedDestination _u) select 0) distance2D _goal < 1, _case + ": and stands"] call BCT_assertTrue;
	[_u] call bcombat_fnc_task_clear;
	[[_u, _e]] call BCT_cleanup;
} forEach ["reaction", "moveTo"];
_saved params ["_detail", "_initiative", "_halt"];
bcombat_degradation_distance = _detail;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _halt;
