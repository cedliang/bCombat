// Settled holds beside the end of a concrete wall, reached synthetically after a personal sighting, for
// the native lean. Cases (lane labels):
//   right, left       just inside each end: the lean is chosen, entered by its fast transition and fires
//   view              in the neutral eye line: no lean
//   deep              well inside: no lean entry at all
//   exposed           blind and screened, but the lean or the kneel after it would bare most of the torso: no lean
//   order             right lean, then a personal Move: restored and moving
//   pressure          right lean, then heavy suppression: restored
//   takeover          right lean, then reactive return fire on the same contact: kept while it sees
//   preempt           right lean, then a cover move takes over: restored and moving
//   orphan            right lean, then the peek record is lost: the maintenance guard restores
//   reactive          right hold, no voluntary look: the soldier's own return fire chooses the lean and fires
//   transfer (HC run) right lean, then the group moves to the HC: its guard restores
params ["_hc"];
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_lean];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_lean = true;
private _cases = [["right", [2.35, -1.9]], ["left", [-2.40, -1.9]], ["view", [2.72, -1.9]], ["deep", [1.39, -2.45]], ["exposed", [2.55, -1.9]],
	["order", [2.35, -1.9]], ["pressure", [2.35, -1.9]], ["takeover", [2.35, -1.9]], ["preempt", [2.35, -1.9]],
	["orphan", [2.35, -1.9]], ["reactive", [2.35, -1.9]]];
if (_hc > 0) then { _cases = [["transfer", [2.35, -1.9]]]; };
private _lanes = [];
private _all = [];
private _goal = { _this vectorAdd [0, -20, 0] };
{
	_x params ["_case", "_rel"];
	private _base = [1060 + 2300 * (_forEachIndex mod 4), 1050 + 2300 * floor (_forEachIndex / 4), 0];
	private _pos = _base vectorAdd [_rel select 0, _rel select 1, 0];
	private _u = [west, _pos] call BCT_spawnUnit;
	private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	{
		_x allowDamage false;
		_x allowFleeing 0;
		if (_x == _e) then { _x disableAI "PATH"; };
		_x disableAI "AUTOCOMBAT";
		(group _x) setBehaviour "COMBAT";
		(group _x) setCombatMode "BLUE";
	} forEach [_u, _e];
	_u setPosATL _pos;
	_u setDir 0;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	_e setUnitPos "UP";
	_e setDir 180;
	doStop _u;
	[group _u] call bcombat_fnc_group_halt_state;
	_lanes pushBack [_u, _e, _base, _case];
	_all append [_u, _e];
} forEach _cases;
{ [[_x, 8] call BCT_waitUnitInit, "lean participant initialised"] call BCT_assertTrue; } forEach _all;
private _ready = [{
	_lanes findIf {
		_x params ["_u", "_e"];
		currentCommand _u != "STOP" || { animationState _u != "amovpknlmstpsraswrfldnon" }
			|| { ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) < 0 }
	} < 0
}, 14] call BCT_waitUntil;
[_ready, "kneeling actors personally acquired their contacts"] call BCT_assertTrue;
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["", "_quiet"];
isNil {
	{
		_x params ["_u", "_e", "_base"];
		private _wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_all pushBack _wall;
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		private _at = getPosATL _u;
		[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
		[_u, _u, _at, []] call bcombat_fnc_cover_claim_move;
		[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
		[_u] call bcombat_fnc_cover_end_move;
		[_u, time + 4, time + 60, 4, _e] call bcombat_fnc_cover_hold_begin;
		[_u, _at, 30] call bcombat_fnc_cover_blacklist_add;
		_x append [_wall, _at];
	} forEach _lanes;
};
sleep 3;
private _leanOf = { (bcombat_lean_poses get _this) select 4 };
isNil {
	bcombat_allow_initiative = true;
	{
		_x params ["_u", "_e", "_base", "_case"];
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		[_u] call _quiet;
		private _point = ([_u, _e] call bcombat_fnc_get_threat_anchor) select 1;
		private _age = [_u, _u targetKnowledge _e] call bcombat_fnc_opening_age;
		private _leans = ([_u, _e, _point, "Middle", 3, _age] call bcombat_fnc_cover_leans) select 0;
		diag_log format ["[lean test] %1", [_case, getPosATL _u vectorDiff _base, _leans, animationState _u, _age]];
		switch (_case) do {
			case "deep": {
				[_leans, [], "no lean reaches round the end from deep inside"] call BCT_assertEqual;
			};
			case "exposed": {
				[_leans, [], "no lean that bares most of the torso, then or after the restore"] call BCT_assertEqual;
			};
			case "reactive": {
				// Atomic with the other decisions, so no voluntary look can come first.
				[[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 1]] call bcombat_fnc_task_set, "return fire starts"] call BCT_assertTrue;
			};
			case "view": {
				private _rises = ([_u, _e, _u targetKnowledge _e, _point, "Middle"] call bcombat_fnc_cover_rises) select [0, 3];
				[_rises select 0, true, format ["the neutral eye already sees %1", _rises]] call BCT_assertEqual;
			};
			default {
				private _want = ["LeanR", "LeanL"] select (_case == "left");
				[(_leans findIf { _x select 0 == _want }) >= 0, format ["%1 offers %2: %3", _case, _want, _leans]] call BCT_assertTrue;
				if (_case == "right") then {
					// Permissions and caps gate the candidates, not the score.
					bcombat_allow_lean = false;
					[([_u, _e, _point, "Middle", 3, _age] call bcombat_fnc_cover_leans) select 0, [], "the switch withholds leans"] call BCT_assertEqual;
					bcombat_allow_lean = true;
					[([_u, _e, _point, "Up", 3, _age] call bcombat_fnc_cover_leans) select 0, [], "only a kneel leans"] call BCT_assertEqual;
					[([_u, _e, _point, "Middle", 3, bcombat_lean_sight_age + 1] call bcombat_fnc_cover_leans) select 0, [], "no lean at a contact no longer tracked"] call BCT_assertEqual;
					((_u getVariable "bcombat_owner") get "cover") set ["leans", bcombat_lean_per_hold];
					[([_u, _e, _point, "Middle", 3, _age] call bcombat_fnc_cover_leans) select 0, [], "no lean past the per-hold cap"] call BCT_assertEqual;
					((_u getVariable "bcombat_owner") get "cover") deleteAt "leans";
				};
				private _result = [_u, _e, true] call bcombat_fnc_initiative_try;
				private _plan = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []];
				[[_result, _plan param [0, ""]], ["fire", _want], format ["%1 chooses the lean %2", _case, [_u targetKnowledge _e, _leans]]] call BCT_assertEqual;
			};
		};
	} forEach _lanes;
};
private _leaners = _lanes select { !((_x select 3) in ["view", "deep", "exposed"]) };
private _leaned = [{
	_leaners findIf {
		_x params ["_u", "", "", "_case"];
		animationState _u != ((["LeanR", "LeanL"] select (_case == "left")) call _leanOf)
	} < 0
}, 3, 0.05] call BCT_waitUntil;
{ diag_log format ["[lean log] %1", [_x select 3, ((_x select 0) getVariable ["bcombat_owner_log", []]) select { (_x select 1) in ["lean", "edge"] }]]; } forEach _leaners;
{
	_x params ["_u", "", "", "_case"];
	private _entry = ((_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "lean" && { (_x select 2) == "entered" } }) param [0, []];
	[_entry param [3, ""], ["initiative", "fire"] select (_case == "reactive"), format ["%1 lean comes from its own decision %2", _case, _entry]] call BCT_assertEqual;
} forEach _leaners;
[_leaned, format ["fast lean reached %1", _leaners apply { [_x select 3, animationState (_x select 0)] }]] call BCT_assertTrue;
{
	_x params ["_u", "", "", "_case"];
	_u setVariable ["BCT_leanShots", 0];
	_u addEventHandler ["FiredMan", {
		params ["_u", "_weapon"];
		if (_weapon == primaryWeapon _u && { (animationState _u) find "aadjpknl" == 0 }) then {
			_u setVariable ["BCT_leanShots", (_u getVariable ["BCT_leanShots", 0]) + 1];
		};
	}];
} forEach _leaners;
private _fired = [{ _leaners findIf { (_x select 0) getVariable ["BCT_leanShots", 0] < 1 } < 0 }, 6, 0.1] call BCT_waitUntil;
[_fired, format ["both sides fire from the lean %1", _leaners apply { [_x select 3, (_x select 0) getVariable ["BCT_leanShots", 0]] }]] call BCT_assertTrue;
{
	_x params ["_u", "_e"];
	[animationState _u find "aadj" < 0, format ["%1 never leans", _x select 3]] call BCT_assertTrue;
} forEach (_lanes select { (_x select 3) in ["view", "deep", "exposed"] });
{ [[_x select 0, "leans", 0] call bcombat_fnc_cover_field, 1, format ["%1 hold counts its lean", _x select 3]] call BCT_assertEqual; } forEach _leaners;

private _neutral = { (animationState _this) find "aadj" < 0 };
if (_hc > 0) then {
	(_lanes select 0) params ["_u", "_e", "_base"];
	private _grp = group _u;
	[_grp setGroupOwner _hc, "transfer the leaning soldier"] call BCT_assertTrue;
	[[{ !local _u && { owner _u == _hc } && { !local _grp } }, 18] call BCT_waitUntil, "HC receives unit and group"] call BCT_assertTrue;
	[[{ _u call _neutral && { (_u getVariable ["bcombat_lean", []]) isEqualTo [] } }, 12, 0.1] call BCT_waitUntil,
		format ["the new owner restores the lean %1", [animationState _u, _u getVariable ["bcombat_lean", []]]]] call BCT_assertTrue;
	deleteVehicle _e;
	[_grp setGroupOwner 2, "transfer back"] call BCT_assertTrue;
	[[{ local _u && { local _grp } && { _u getVariable ["bcombat_init_done", false] } }, 12] call BCT_waitUntil, "unit local again"] call BCT_assertTrue;
} else {
	{
		_x params ["_u", "_e", "_base", "_case"];
		switch (_case) do {
			case "order": { _u doMove (_base call _goal); };
			case "pressure": { _u setVariable ["bcombat_suppression_level", 70]; };
			case "takeover": {
				[[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 1]] call bcombat_fnc_task_set, "return fire takes the task"] call BCT_assertTrue;
			};
			case "preempt": {
				[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_base vectorAdd [2.35, -9, 0], objNull, 2, createHashMap], _e, "incoming fire"]] call bcombat_fnc_task_set,
					"a cover move takes over"] call BCT_assertTrue;
			};
			case "orphan": { _u setVariable ["bcombat_peek_stance", nil]; };
		};
	} forEach _lanes;
	private _restored = [{
		_lanes findIf { (_x select 3) in ["order", "pressure", "preempt"] && { !((_x select 0) call _neutral) } } < 0
	}, 2.5, 0.05] call BCT_waitUntil;
	[_restored, format ["prompt restore %1", _lanes apply { [_x select 3, animationState (_x select 0)] }]] call BCT_assertTrue;
	(_lanes select { (_x select 3) == "takeover" }) select 0 params ["_keeper"];
	[!(_keeper call _neutral) && { (_keeper getVariable ["bcombat_lean", []]) isNotEqualTo [] },
		format ["a same-contact takeover keeps the seeing lean %1", [animationState _keeper, [_keeper] call bcombat_fnc_task_get_name]]] call BCT_assertTrue;
	(_lanes select { (_x select 3) == "preempt" }) select 0 params ["_runner", "", "", "", "", "_runnerAt"];
	[[{ _runner distance2D _runnerAt > 3 }, 12] call BCT_waitUntil, "the cover move still moves the soldier after the restore"] call BCT_assertTrue;
	private _orphan = (_lanes select { (_x select 3) == "orphan" }) select 0 select 0;
	[[{ _orphan call _neutral }, bcombat_features_clock + 3, 0.1] call BCT_waitUntil,
		format ["the guard restores a lost lean %1", animationState _orphan]] call BCT_assertTrue;
	(_lanes select { (_x select 3) == "order" }) select 0 params ["_mover", "", "_moverBase"];
	[[{ _mover distance2D (_moverBase call _goal) < 14 }, 16] call BCT_waitUntil, "an order still moves the soldier after the restore"] call BCT_assertTrue;
	(_lanes select { (_x select 3) == "right" }) select 0 params ["_u", "_e", "", "", "", "_at"];
	// Ending the look restores and leaves only the native residual (about 0.17 m right).
	deleteVehicle _e;
	[[{ _u call _neutral && { (_u getVariable ["bcombat_lean", []]) isEqualTo [] } }, 4, 0.1] call BCT_waitUntil,
		format ["the end of the look restores %1", animationState _u]] call BCT_assertTrue;
	sleep 0.6;
	private _shift = (getPosATL _u) vectorDiff _at;
	[(_shift select 0) > 0.05 && { (_shift select 0) < 0.3 } && { abs (_shift select 1) < 0.2 },
		format ["one bounded native residual %1", _shift]] call BCT_assertTrue;
};
[_all] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_lean = _saved select 3;
