// What a soldier remembers of enemies he or his squad has seen (lib/memory.sqf, behind bcombat_dev_body).
//   S1: off, a confirmed sighting stores nothing and nobody remembers.
//   S2: on, the mod's own look at an assigned enemy writes it, with no call from the test. The soldier behind the barrier
//       remembers it as his squadmate's.
//   S3: the place stays where the enemy was seen when he goes on out of sight, with the date of the sighting.
//   S4: it is a place for bcombat_initiative_memory_seconds, then a direction only, then forgotten. An old one close by says nothing.
//       The latest comes first, and only the latest bcombat_memory_most are kept.
//   S5: who left the squad keeps his own, and the squad keeps it too. The squad keeps it when he falls.
//   S6: a captive, a changed alliance and forgetTarget end it.
//   S7: a death that nobody of the squad saw changes nothing, though Arma has told them. One that a squadmate saw ends it for the squad.
//   S8: a soldier of a player's squad remembers too, and gets no angle to reposition by.
//   S9: a change of machine leaves nothing of his own behind.
(call compile preprocessFileLineNumbers "tests\blind_hold_helpers.sqf") params ["_make"];
private _names = ["bcombat_dev_body", "bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_pursuit", "bcombat_allow_halt_cover", "bcombat_allow_contact_cover",
	"bcombat_fnc_is_player_led"];
private _saved = _names apply { missionNamespace getVariable _x };
bcombat_dev_body = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = true;
bcombat_allow_pursuit = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;

([[375, 3375, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
private _squad = group _u;
private _stored = { (_this getVariable ["bcombat_memory", []]) findIf { (_x select 0) == _e } >= 0 };
private _known = { ([_this] call bcombat_fnc_memory_known) select { (_x select 0) == _e } };
private _sees = { private _raw = _mate targetKnowledge _e; time - (_raw select 2) < 0.9 && { [_mate, _raw, time] call bcombat_fnc_sight_fix isNotEqualTo [] } };
private _observe = { [_mate, _e, _mate targetKnowledge _e] call bcombat_fnc_position_observe; };
// The one sighting, _this seconds old. The squad's entry and his own are the same array.
private _aged = { private _at = time - _this; { { if ((_x select 0) == _e) then { _x set [2, _at]; }; } forEach (_x getVariable ["bcombat_memory", []]); } forEach [_mate, _squad]; };
private _apart = { params ["_a", "_b"]; abs (((_a - _b + 540) mod 360) - 180) };
private _wall = createVehicle ["Land_CncWall4_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
_objects pushBack _wall;

[[_sees, 12] call BCT_waitUntil, "the squadmate sees the enemy"] call BCT_assertTrue;
isNil {
	call _observe;
	[!isNil { _mate getVariable "bcombat_position_sight" }, "S1 the sighting is confirmed"] call BCT_assertTrue;
	[[_mate call _stored, _squad call _stored, _u call _known], [false, false, []], "S1 off, nothing is stored or remembered"] call BCT_assertEqual;
};

bcombat_dev_body = true;
bcombat_allow_pursuit = true;
(group _mate) setCombatMode "YELLOW";
_mate disableAI "FIREWEAPON";
_mate doTarget _e;
[[{ _squad call _stored }, 10] call BCT_waitUntil, "S2 the mod's own look writes it"] call BCT_assertTrue;
bcombat_allow_pursuit = false;
isNil {
	private _his = _u call _known;
	[count _his, 1, "S2 the one behind the barrier remembers him"] call BCT_assertEqual;
	[_u call _stored, false, "S2 as nothing of his own"] call BCT_assertEqual;
	if (count _his == 1) then {
		(_his select 0) params ["", "_age", "_bearing", "_place", "_who"];
		[_age < 3 && { _place distance2D _e < 2 } && { [_bearing, _u getDir _e] call _apart < 3 }, format ["S2 date, place and bearing: %1", _his select 0]] call BCT_assertTrue;
		[_who == _mate, "S2 on his squadmate's word"] call BCT_assertTrue;
	};
};

// He goes on 40 m to the side, behind a wall there.
private _seenAt = getPosASL _e;
private _seen = -1;
isNil {
	call _observe;
	_wall setPosATL ((ASLToATL _seenAt) vectorAdd [40, -2, 0]);
	_e setPosASL (_seenAt vectorAdd [40, 0, 0]);
	_seen = time;
};
sleep 3;
isNil {
	call _observe;
	((_u call _known) param [0, [objNull, -1, -1, [0, 0, 0], objNull]]) params ["", "_age", "", "_place"];
	[_place distance2D _seenAt < 2, format ["S3 the place stays where he was seen, %1 m off", _place distance2D _seenAt]] call BCT_assertTrue;
	[_age > 2.5 && { _age < time - _seen + 1.5 }, format ["S3 and keeps its date: %1", _age]] call BCT_assertTrue;

	(bcombat_initiative_memory_seconds - 1) call _aged;
	[count (((_u call _known) param [0, []]) param [3, []]), 3, "S4 a place while it is fresh"] call BCT_assertEqual;
	(bcombat_initiative_memory_seconds + 1) call _aged;
	private _old = (_u call _known) param [0, [objNull, -1, -1, [0, 0, 0], objNull]];
	[_old select 3, [], "S4 then no place"] call BCT_assertEqual;
	[[_old select 2, _u getDir _seenAt] call _apart < 3, "S4 but a direction"] call BCT_assertTrue;
	[[_u, _seenAt vectorAdd [0, 10, 0]] call bcombat_fnc_memory_known, [], "S4 and none from close by"] call BCT_assertEqual;
	(bcombat_memory_seconds + 1) call _aged;
	[_u call _known, [], "S4 then nothing"] call BCT_assertEqual;

	// Things stand for the other enemies here: the store asks nothing of them.
	private _others = [];
	for "_i" from 1 to (bcombat_memory_most + 2) do {
		private _thing = createVehicle ["Land_HelipadEmpty_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
		_others pushBack _thing;
		[_mate, _thing, _seenAt, time - 60 + _i, east] call bcombat_fnc_memory_note;
	};
	private _list = (_squad getVariable ["bcombat_memory", []]) apply { _x select 0 };
	[[count _list, _others select 0 in _list, _others select 1 in _list, _others select 2 in _list], [bcombat_memory_most, false, false, true], "S4 the earliest go first"] call BCT_assertEqual;
	[_mate, _e, _seenAt, time - 70, east] call bcombat_fnc_memory_note;
	[_squad call _stored, false, "S4 an earlier one has no room"] call BCT_assertEqual;
	{ deleteVehicle _x; } forEach _others;
};
sleep 0.5;
isNil {
	[_mate, _e, _seenAt, time - 20, east] call bcombat_fnc_memory_note;
	[count (_squad getVariable ["bcombat_memory", []]), 1, "S4 what is gone is dropped"] call BCT_assertEqual;
	[_mate, _e, _seenAt vectorAdd [5, 0, 0], time - 25, east] call bcombat_fnc_memory_note;
	[(((_u call _known) param [0, []]) param [3, [0, 0, 0]]) distance2D _seenAt < 0.1, "S4 a later sighting is not overwritten by an earlier one"] call BCT_assertTrue;

	private _entry = (_squad getVariable "bcombat_memory") select 0;
	_entry set [4, west];
	[_u call _known, [], "S6 a side that is no enemy"] call BCT_assertEqual;
	_entry set [4, east];
	_e setCaptive true;
	[_u call _known, [], "S6 a captive"] call BCT_assertEqual;
	_e setCaptive false;
	[count (_u call _known), 1, "S6 and back"] call BCT_assertEqual;
};

private _alone = createGroup west;
[_mate] joinSilent _alone;
[[{ group _mate == _alone }, 5] call BCT_waitUntil, "S5 he has left the squad"] call BCT_assertTrue;
[[count (_u call _known), _mate call _stored, _alone call _stored], [1, true, false], "S5 both keep it"] call BCT_assertEqual;
[_mate] joinSilent _squad;
[[{ group _mate == _squad }, 5] call BCT_waitUntil, "S5 and is back"] call BCT_assertTrue;

// Nobody sees him behind his wall.
[([_mate, "VIEW", _e] checkVisibility [eyePos _mate, aimPos _e]) <= bcombat_visibility_threshold, "S7 fixture, he is out of view"] call BCT_assertTrue;
_e allowDamage true;
_e setDamage 1;
[[{ side group _e == sideUnknown || { ((_u targetKnowledge _e) select 4) == civilian } }, 8] call BCT_waitUntil, "S7 fixture, Arma has told the squad"] call BCT_assertTrue;
[count (_u call _known), 1, "S7 an unseen death is not known"] call BCT_assertEqual;
isNil {
	_mate setDamage 1;
	[count (_u call _known), 1, "S5 the squad keeps what he saw when he falls"] call BCT_assertEqual;
};
[[_u, _mate, _e] + _objects] call BCT_cleanup;

([[375, 3375, 0]] call _make) params ["_u", "_mate", "_e", "_objects"];
_squad = group _u;
[[_sees, 12] call BCT_waitUntil, "S8 the squadmate sees the enemy"] call BCT_assertTrue;
isNil {
	{ _x setVariable ["bcombat_position_sight", nil]; } forEach [_u, _mate];
	bcombat_fnc_is_player_led = { true };
	call _observe;
	bcombat_fnc_is_player_led = _saved select 6;
	[[_squad call _stored, isNil { _mate getVariable "bcombat_position_sight" }], [true, true], "S8 he remembers, and gets no angle"] call BCT_assertEqual;
};
_u forgetTarget _e;
[_u call _known, [], "S6 forgetTarget"] call BCT_assertEqual;
[[{ call _observe; count (_u call _known) == 1 }, 12] call BCT_waitUntil, "S7 and seen again"] call BCT_assertTrue;
_e allowDamage true;
_e setDamage 1;
[[{ !(_squad call _stored) }, 3] call BCT_waitUntil, "S7 a death a squadmate sees"] call BCT_assertTrue;
[[_u call _known, _mate call _stored], [[], false], "S7 ends it for the squad"] call BCT_assertEqual;
isNil {
	[_mate, _e, _seenAt, time, east] call bcombat_fnc_memory_note;
	[_mate call _stored, "S9 fixture"] call BCT_assertTrue;
	[_mate, false] call bcombat_fnc_on_unit_local;
	[_mate call _stored, false, "S9 nothing left on the machine he left"] call BCT_assertEqual;
};

[[_u, _mate, _e] + _objects] call BCT_cleanup;
deleteGroup _alone;
{ missionNamespace setVariable [_x, _saved select _forEachIndex]; } forEach _names;
