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
// The lane is as narrow as the case it tries: his eye passes the wall's end by a few millimetres while his torso is behind it, and a
// man who aims at what he sees holds his eye 8 mm further out than one who does not. So a man who happens to lose sight as the wall
// appears never finds it again (1 fixture in 80). Then the wall is taken away, he sees the enemy and it is set up again.
private _seen = { ([_actor, _actor targetKnowledge _opponent, time] call bcombat_fnc_sight_fix) isNotEqualTo [] };
private _wall = objNull;
private _screened = {
	{
		private _body = _actor modelToWorldWorld (_actor selectionPosition [_x, "HitPoints"]);
		_wall in ((lineIntersectsSurfaces [eyePos _opponent, _body, _actor, _opponent, true, 1, "FIRE", "GEOM"]) param [0, []])
	} count ["pelvis", "spine2", "spine3"]
};
private _ready = false;
for "_try" from 1 to 4 do {
	if (_ready) exitWith {};
	if (!isNull _wall) then { deleteVehicle _wall; [{ isNull _wall }, 2, 0.05] call BCT_waitUntil };
	private _aimed = [{ ([group _actor] call bcombat_fnc_group_halt_state) select 0 && _seen }, 8, 0.05] call BCT_waitUntil;
	[_aimed, "opening fixture should acquire personally"] call BCT_assertTrue;
	_wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL _base;
	_ready = [{
		([group _actor] call bcombat_fnc_group_halt_state) select 0
			&& { stance _actor == "CROUCH" }
			&& _seen
			&& { ([_actor, "VIEW", _opponent] checkVisibility [eyePos _actor, (_actor targetKnowledge _opponent) select 6]) > 0.5 }
			&& { call _screened == 3 }
			&& { !([_actor] call bcombat_fnc_has_task) }
	}, 5, 0.05] call BCT_waitUntil;
};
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
	[call _screened, 3, "the wall should screen the actual torso"] call BCT_assertEqual;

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
	// Fixed inputs vary only the evidence or price. Do not spend an engagement
	// slot on the actor's own view. A skipped view is distinct from a blocked one.
	private _sample = _actor targetKnowledge _opponent;
	private _assess = {
		params ["_knowledge", "_at", "_low", "_price"];
		[_actor, _opponent, _knowledge, _at, _low, _price] call bcombat_fnc_halt_choice
	};
	private _tie = [_sample, _point, 8, 45] call _assess;
	[_tie select [0, 2], ["continue", 45], "continuing should win an exact tie at the local limit"] call BCT_assertEqual;
	[(_tie select 2) select 0, "working", "a real edge should pass the full assessment"] call BCT_assertEqual;
	[[_sample, _point, 8, 45.001] call _assess, ["move", 0, ["higher destination", -1, []]], "do not round away a better ordinary destination"] call BCT_assertEqual;
	{
		[[_sample, _point, _x, 42] call _assess, ["move", 0, ["no local low screen", -1, []]], "missing or remote obstruction should skip the eye and torso"] call BCT_assertEqual;
	} forEach [-1, 8.01, 25];
	{
		private _changed = +_sample;
		_changed set [3, time];
		_changed set _x;
		[[_changed, _point, 6, 42] call _assess, ["move", 0, ["no fresh personal fix", -1, []]], format ["fresh danger should never repair %1", _x]] call BCT_assertEqual;
	} forEach [[1, false], [2, 0], [2, time - 1.01], [4, sideUnknown], [4, west], [5, 1000], [7, true]];
	private _turned = +_sample;
	private _behind = _point vectorAdd [-18, 0, 0];
	_turned set [6, _behind];
	private _shut = [_turned, _behind, 6, 42] call _assess;
	[_shut select [0, 2], ["move", 0], "the same recent fix with a changed bearing should lose credit"] call BCT_assertEqual;
	[(_shut select 2) select 0, "blocked view", "the shifted estimate should be behind the wall"] call BCT_assertEqual;
	[(_shut select 2) select 2, [], "a blocked eye should skip the three torso probes"] call BCT_assertEqual;
	private _ray = bcombat_fnc_hard_occlusion_hit;
	private _rays = 0;
	bcombat_fnc_hard_occlusion_hit = {
		_rays = _rays + 1;
		if (_rays == 3) exitWith { [false, [], objNull] };
		_this call _ray
	};
	private _partial = [_sample, _point, 6, 42] call _assess;
	bcombat_fnc_hard_occlusion_hit = _ray;
	[_rays, 3, "one hard ray per animated torso point"] call BCT_assertEqual;
	[_partial select [0, 2], ["move", 0], "an exposed third torso point must defeat the cheap low screen"] call BCT_assertEqual;

	// Observe the actual request, without substituting a destination or a score.
	private _before = [currentCommand _actor, unitPos _actor, +([_actor] call BCT_ownerEntries)];
	private _savedCollect = bcombat_fnc_cover_collect;
	private _savedNear = bcombat_fnc_unit_in_cover;
	private _savedEvaluate = bcombat_fnc_cover_evaluate;
	private _savedChoice = bcombat_fnc_halt_choice;
	private _counts = [0, 0, 0, 0];
	bcombat_fnc_cover_collect = { _counts set [0, (_counts select 0) + 1]; _this call _savedCollect };
	bcombat_fnc_unit_in_cover = { _counts set [1, (_counts select 1) + 1]; _this call _savedNear };
	bcombat_fnc_cover_evaluate = { _counts set [2, (_counts select 2) + 1]; _this call _savedEvaluate };
	bcombat_fnc_halt_choice = { _counts set [3, (_counts select 3) + 1]; _this call _savedChoice };
	_actor setVariable ["bcombat_move_to_cover_checktime", 1234];
	_actor setVariable ["bcombat_cover_decision", ["prior"]];
	private _try = { [_actor, _opponent] call bcombat_fnc_halt_try };
	[call _try, "", "a working opening should continue without a task"] call BCT_assertEqual;
	[_actor getVariable ["bcombat_halt_next", -1], time + bcombat_halt_retry, "one search charges the retry delay"] call BCT_assertEqual;
	[call _try, "", "a second call should respect the same delay"] call BCT_assertEqual;
	[_counts, [1, 1, 1, 1], "one collection, close veto, evaluation and comparison"] call BCT_assertEqual;
	bcombat_fnc_cover_collect = _savedCollect;
	bcombat_fnc_unit_in_cover = _savedNear;
	bcombat_fnc_cover_evaluate = _savedEvaluate;
	bcombat_fnc_halt_choice = _savedChoice;
	[[currentCommand _actor, unitPos _actor, [_actor] call BCT_ownerEntries], _before, "continuing should leave orders, pose and owner journal intact"] call BCT_assertEqual;
	[_actor getVariable "bcombat_move_to_cover_checktime", 1234, "leave the reactive deadline alone"] call BCT_assertEqual;
	[_actor getVariable "bcombat_cover_decision", ["prior"], "leave the reactive decision alone"] call BCT_assertEqual;
	_actor setVariable ["bcombat_cover_decision", nil];
	[[_actor] call bcombat_fnc_has_task || { [_actor, "move"] call bcombat_fnc_owner_holds }, "continuing should own nothing"] call BCT_assertFalse;
	[(group _actor) getVariable ["bcombat_cover_blacklist", []], [], "continuing must not reserve the ordinary winner"] call BCT_assertEqual;

	// Force the ATTACK classification on the identical edge. test_attack_cover
	// exercises a real engine command. Decline admission here to reuse the actor.
	private _savedAttack = bcombat_fnc_in_engine_attack;
	private _savedTask = bcombat_fnc_task_set;
	private _asked = [];
	bcombat_fnc_in_engine_attack = { true };
	bcombat_fnc_task_set = { _asked = _this; false };
	_actor setVariable ["bcombat_halt_next", nil];
	call _try;
	bcombat_fnc_in_engine_attack = _savedAttack;
	bcombat_fnc_task_set = _savedTask;
	[_asked param [1, ""], "bcombat_fnc_task_move_to_cover", "a working opening should not overrule ATTACK"] call BCT_assertEqual;
	[(group _actor) getVariable ["bcombat_cover_blacklist", []], [], "a refusal should leave no reservation"] call BCT_assertEqual;

	_actor setPosATL (_base vectorAdd [0, -2, 0]);
	private _close = [];
	private _refused = (_query + [[getPosASL _actor, _threat, _close]]) call bcombat_fnc_find_cover_pos;
	[isNil "_refused" && { _close param [0, false] }, "close protection should end the search with a supplied anchor"] call BCT_assertTrue;
	private _withoutOutput = (_query + [[getPosASL _actor, _threat]]) call bcombat_fnc_find_cover_pos;
	[isNil "_withoutOutput", "a destination query without an output buffer should still respect close cover"] call BCT_assertTrue;
	// A real blind mark. The same winner should now be admitted unless a
	// replacement arrives after the scheduled search and before the request.
	_actor setPosATL (_base vectorAdd [1.8, -6.35, 0]);
	private _savedFind = bcombat_fnc_find_cover_pos;
	private _replacement = _base vectorAdd [0, -30, 0];
	private _intervened = false;
	private _lateOrder = false;
	bcombat_fnc_find_cover_pos = {
		private _found = _this call _savedFind;
		if (isNil "_found") exitWith { nil };
		if (_lateOrder) then {
			_actor doMove _replacement;
			_intervened = true;
		};
		_found
	};
	bcombat_fnc_task_set = { _asked = _this; false };
	_asked = [];
	_actor setVariable ["bcombat_halt_next", nil];
	call _try;
	[_asked param [1, ""], "bcombat_fnc_task_move_to_cover", "the real blind mark should still request movement"] call BCT_assertEqual;
	_asked = [];
	_lateOrder = true;
	_actor setVariable ["bcombat_halt_next", nil];
	call _try;
	bcombat_fnc_task_set = _savedTask;
	bcombat_fnc_find_cover_pos = _savedFind;
	[_intervened, "the replacement must follow an actual offer"] call BCT_assertTrue;
	[_asked, [], "a new Move should prevent even an admission attempt"] call BCT_assertEqual;
	[(group _actor) getVariable ["bcombat_cover_blacklist", []], [], "a new order should leave no reservation"] call BCT_assertEqual;
	bcombat_allow_halt_cover = false;
}; };
[[_actor, _opponent, _wall]] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_initiative = _savedInitiative;
