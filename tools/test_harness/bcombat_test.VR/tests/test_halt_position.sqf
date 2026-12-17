// A real crouched rifleman at the right-hand opening of a concrete wall.
// Let Arma acquire a personal fix. Freeze only the instant of the decision.
private _savedDetail = bcombat_degradation_distance;
private _savedHalt = bcombat_allow_halt_cover;
private _savedInitiative = bcombat_allow_initiative;
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _base = [4200, 4200, 0];
private _start = _base vectorAdd [2.83, -6.35, 0];
private _actor = [west, _start] call BCT_spawnUnit;
private _opponent = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "AUTOCOMBAT";
	_x disableAI "PATH";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
} forEach [_actor, _opponent];
_actor setPosATL _start;
_actor setDir 0;
_actor setUnitPos "MIDDLE";
_opponent setPosATL (_base vectorAdd [0, 75, 0]);
_opponent setDir 180;
_opponent setUnitPos "UP";
{ [[_x, 8] call BCT_waitUnitInit, "opening fixture should initialise"] call BCT_assertTrue } forEach [_actor, _opponent];
(group _actor) setCombatMode "YELLOW";
_actor setUnitCombatMode "YELLOW";
private _aimed = [{
	([group _actor] call bcombat_fnc_group_halt_state) select 0
		&& { ([_actor, _actor targetKnowledge _opponent, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
}, 8, 0.05] call BCT_waitUntil;
[_aimed, "opening fixture should acquire personally"] call BCT_assertTrue;
private _wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_wall setPosATL _base;
private _ready = [{
	([group _actor] call bcombat_fnc_group_halt_state) select 0
		&& { stance _actor == "CROUCH" }
		&& { ([_actor, _actor targetKnowledge _opponent, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
		&& { ([_actor, "VIEW", _opponent] checkVisibility [eyePos _actor, (_actor targetKnowledge _opponent) select 6]) > 0.5 }
		&& { !([_actor] call bcombat_fnc_has_task) }
}, 15, 0.05] call BCT_waitUntil;
[_ready, format ["opening fixture needs a fresh personal view (%1, %2)", stance _actor, _actor targetKnowledge _opponent]] call BCT_assertTrue;

if (_ready) then { isNil {
	_actor enableAI "PATH";
	bcombat_allow_halt_cover = true;
	private _threat = [_actor, _opponent] call bcombat_fnc_get_threat_anchor;
	private _point = _threat select 1;
	private _near = [_actor, _point, _opponent] call bcombat_fnc_unit_in_cover;
	[!(_near select 0) && { (_near select 3) > 3 } && { (_near select 3) < 8 }, format ["wall should be local but beyond close cover (%1)", _near]] call BCT_assertTrue;
	private _view = [_actor, "VIEW", _opponent] checkVisibility [eyePos _actor, _point];
	[_view > 0.5, format ["personal view should reach the perceived point (%1)", _view]] call BCT_assertTrue;
	private _shelter = ["pelvis", "spine2", "spine3"] apply {
		private _body = _actor modelToWorldWorld (_actor selectionPosition [_x, "HitPoints"]);
		(lineIntersectsSurfaces [eyePos _opponent, _body, _actor, _opponent, true, 1, "FIRE", "GEOM"]) param [0, []]
	};
	[{ _wall in _x } count _shelter, 3, "the wall should screen the actual torso"] call BCT_assertEqual;

	private _area = [_actor, "hold"] call bcombat_fnc_leash_area;
	private _query = [_actor, _opponent, [11, 11], _area, [], "hold"];
	private _ordinary = _query call bcombat_fnc_find_cover_pos;
	[!isNil "_ordinary", "the ordinary search should offer a trip"] call BCT_assertTrue;
	if (!isNil "_ordinary") then {
		private _here = [];
		private _copy = (_query + [[getPosASL _actor, _threat, _here]]) call bcombat_fnc_find_cover_pos;
		[_here, _near, "a supplied anchor should preserve the whole proximity result"] call BCT_assertEqual;
		[_copy, _ordinary, "a shared anchor should preserve destination, terms, price and budget statuses"] call BCT_assertEqual;
		private _cost = (_ordinary select 3) get "score";
		[_cost, 42.82, 0.1, "unchanged ordinary score includes the sheltered approach"] call BCT_assertNear;
		[_actor distance2D (_ordinary select 0), 5.25, 0.1, "the trip should fit the leader leash"] call BCT_assertNear;
	};
	_actor setPosATL (_base vectorAdd [0, -2, 0]);
	private _close = [];
	private _refused = (_query + [[getPosASL _actor, _threat, _close]]) call bcombat_fnc_find_cover_pos;
	[isNil "_refused" && { _close param [0, false] }, "close protection should end the search with a supplied anchor"] call BCT_assertTrue;
	private _withoutOutput = (_query + [[getPosASL _actor, _threat]]) call bcombat_fnc_find_cover_pos;
	[isNil "_withoutOutput", "a destination query without an output buffer should still respect close cover"] call BCT_assertTrue;
	_actor setPosATL _start;

	private _admission = [_actor, _opponent] call bcombat_fnc_halt_try;
	[_admission, "move", "the original Halt path admits an ordinary move at the edge"] call BCT_assertEqual;
	[_actor getVariable ["bcombat_halt_next", -1], time + bcombat_halt_retry, "one search charges the retry delay"] call BCT_assertEqual;
	bcombat_allow_halt_cover = false;
}; };
[[_actor, _opponent, _wall]] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_initiative = _savedInitiative;
