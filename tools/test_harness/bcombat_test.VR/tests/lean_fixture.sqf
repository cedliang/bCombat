// Settled holds beside the end of a concrete wall, reached synthetically after a personal sighting, for
// the native lean. Cases (lane labels):
//   right, left       just inside each end: the lean is chosen, entered by its fast transition and fires
//   view              in the neutral eye line: no lean
//   deep              well inside: no lean entry at all
//   exposed           blind and screened, but the lean or the kneel after it would bare most of the torso: no lean
//   order             right lean, then a personal Move: the fire pause ends at once, restored and moving
//   orderFire         the same from a lean the soldier's own return fire chose
//   early             a personal Move while the entry transition still plays: restored and moving
//   pressure          right lean, then heavy suppression: restored
//   grenade           right lean, then grenade evasion hands him to the engine: restored
//   stance            right lean, then a mission stance order: restored, so the order can apply
//   takeover          right lean, then reactive return fire on the same contact: kept while it sees; switching the
//                     lean off at the end restores it
//   preempt           right lean, then a cover move takes over: restored and moving
//   orphan            right lean, then the peek record is lost: the maintenance guard restores
//   reactive          right hold, no voluntary look: the soldier's own return fire chooses the lean and fires
//   animLock          a mission animation lock before the decision: no lean, the other choices are compared
//   animLate          the lock between the decision and its first command: no lean command
//   animReactive      the lock before return fire: no lean
//   animMid           the lock while leaned, and captivity in its place: no command while either lasts, the guard
//                     restores once he is free
//   death, down       killed or incapacitated while leaned: the record is released with no command
//   mission           a mission animation replaces the lean: released, never restored over
//   attack            an engine ATTACK in place of the STOP: no lean may be held, one entered under the STOP ends
//   struck            right hold in the lull after a shot of his own: that round stops in the wall in front of him,
//                     so the look comes at once, leans and fires
//   through           the same round behind a penetrable tin wall passes through it: no look is considered
//   transfer (HC run) right lean, then the group moves to the HC: its guard restores
// Throughout, no lean record clears while its soldier is still in an adjusted pose, and no lane that must not
// lean ever shows one.
params ["_hc", ["_hcLean", false]];
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_lean, bcombat_corner_routine, bcombat_blind_compare];
// The ordinary openings by themselves: a holder who fights from the corner, or weighs waiting, would do that instead.
bcombat_corner_routine = false;
bcombat_blind_compare = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_lean = true;
private _held = [2.35, -1.9];
// "view" stands 0.3 m past the place his eye needs. The wall hides the enemy from an eye up to 2.72 m along it, and a
// kneeling soldier's eye settles 0.01 m short of to 0.12 m past the spot he was put on. At 2.72 it missed 9 times in 78.
private _cases = [["right", _held], ["left", [-2.40, -1.9]], ["view", [3.02, -1.9]], ["deep", [1.39, -2.45]], ["exposed", [2.55, -1.9]]];
{ _cases pushBack [_x, _held]; } forEach ["order", "orderFire", "early", "pressure", "grenade", "stance", "takeover", "preempt", "orphan", "reactive",
	"animLock", "animLate", "animReactive", "animMid", "death", "down", "mission", "attack", "struck"];
_cases pushBack ["through", [0, -1.9]];
if (_hc > 0) then { _cases = [["transfer", _held]]; };
private _reactive = ["reactive", "orderFire", "animReactive"];
private _never = ["view", "deep", "exposed", "animLock", "animLate", "animReactive", "through"];
private _lanes = [];
private _all = [];
private _goal = { _this vectorAdd [0, -20, 0] };
{
	_x params ["_case", "_rel"];
	// Five by five sites, 1725 m apart: inside the VR map and far beyond gunshot hearing.
	private _base = [1060 + 1725 * (_forEachIndex mod 5), 1050 + 1725 * floor (_forEachIndex / 5), 0];
	// Never reuse the preceding edge walk or the other transfer's firing lane.
	if (_hc > 0) then { _base = [[1460, 1860] select _hcLean, 1050, 0]; };
	private _pos = _base vectorAdd [_rel select 0, _rel select 1, 0];
	private _u = [west, _pos] call BCT_spawnUnit;
	private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	// Under fire the enemy throws smoke, by bCombat's decision or, with its setting off, now and then by the engine's.
	// It would hide the one from the other.
	{
		private _man = _x;
		{ _man removeMagazines _x; } forEach (magazines _man select { _x isKindOf ["SmokeShell", configFile >> "CfgMagazines"] });
	} forEach [_u, _e];
	private _team = [_u, _e];
	if (_case == "attack") then {
		// A leader well behind the wall, so the engine can give the soldier an ATTACK over his STOP.
		private _lead = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [0, -14, 0], [], 0, "NONE"];
		(group _u) selectLeader _lead;
		_lead disableAI "PATH";
		_team pushBack _lead;
	};
	{
		_x allowDamage false;
		_x allowFleeing 0;
		if (_x != _u) then { _x disableAI "PATH"; };
		_x disableAI "AUTOCOMBAT";
		(group _x) setBehaviour "COMBAT";
		(group _x) setCombatMode "BLUE";
	} forEach _team;
	_u setPosATL _pos;
	_u setDir 0;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	_e setUnitPos "UP";
	_e setDir 180;
	doStop _u;
	[group _u] call bcombat_fnc_group_halt_state;
	_lanes pushBack [_u, _e, _base, _case];
	_all append _team;
} forEach _cases;
{ [[_x, 8] call BCT_waitUnitInit, "lean participant initialised"] call BCT_assertTrue; } forEach _all;
private _ready = [{
	_lanes findIf {
		_x params ["_u", "_e"];
		currentCommand _u != "STOP" || { animationState _u != "amovpknlmstpsraswrfldnon" }
			|| { ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) < 0 }
	} < 0
}, 14] call BCT_waitUntil;
// Name the lanes and what they missed: the order, the pose or the sighting.
private _missing = if (_ready) then { [] } else {
	_lanes apply {
		_x params ["_u", "_e", "", "_case"];
		[_case, currentCommand _u, animationState _u, ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) toFixed 1]
	}
};
[_ready, format ["kneeling actors personally acquired their contacts (lane/command/pose/sighting age: %1)", _missing]] call BCT_assertTrue;
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["", "_quiet"];
isNil {
	{
		_x params ["_u", "_e", "_base", "_case"];
		private _wall = createVehicle [["Land_CncWall4_F", "Land_Wall_Tin_4"] select (_case == "through"), _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_all pushBack _wall;
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		private _at = getPosATL _u;
		[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
		[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
		[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
		[_u] call bcombat_fnc_cover_end_move;
		[_u, time + 4, time + 60, 4, _e] call bcombat_fnc_cover_hold_begin;
		[_u, _at, 30] call bcombat_fnc_cover_blacklist_add;
		_x append [_wall, _at];
	} forEach _lanes;
};
// Observe on HC from unit locality. The guard can finish before group locality.
if (_hc > 0) then {
	[[(_lanes select 0) select 0, _hcLean], {
		params ["_u", "_enabled"];
		if (isNull _u || { _u getVariable ["BCT_leanDone", false] }) exitWith {};
		private _previous = bcombat_allow_lean;
		bcombat_allow_lean = _enabled;
		private _first = [];
		private _unrecorded = false;
		private _consistent = true;
		// Object-scoped replies cannot satisfy the next transfer. Even a lost
		// finish message or a deleted actor must give the HC its setting back.
		private _until = diag_tickTime + 50;
		_u setVariable ["BCT_leanArmed", true, 2];
		waitUntil {
			_consistent = _consistent && { bcombat_allow_lean isEqualTo _enabled };
			if (!isNull _u && { local _u } && { [animationState _u] call bcombat_fnc_lean_adjusted }) then {
				private _record = _u getVariable ["bcombat_lean", []];
				if (_first isEqualTo []) then { _first = [time, local group _u, animationState _u, _record]; };
				if (_record isEqualTo []) then { _unrecorded = true; };
			};
			isNull _u || { _u getVariable ["BCT_leanDone", false] } || { diag_tickTime >= _until }
		};
		private _active = bcombat_allow_lean;
		bcombat_allow_lean = _previous;
		if (isNull _u) exitWith {};
		private _guard = (_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "lean" };
		_u setVariable ["BCT_leanReceipt", [
			[clientOwner, local _u, local group _u], _first, _unrecorded, _guard,
			[animationState _u, _u getVariable ["bcombat_lean", []], _u getVariable ["bcombat_lean_restore", []]],
			[_previous, _active, _consistent, bcombat_allow_lean]
		], 2];
	}] remoteExec ["spawn", _hc];
};
sleep 3;
if (_hc > 0) then {
	private _u = (_lanes select 0) select 0;
	[[{ _u getVariable ["BCT_leanArmed", false] }, 3] call BCT_waitUntil, "HC lean observer armed before entry"] call BCT_assertTrue;
};
private _leanOf = { (bcombat_lean_poses get _this) select 4 };
private _leanLog = {
	params ["_u", ["_after", -1e6]];
	(_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "lean" && { (_x select 0) >= _after } }
};
private _phases = { _this apply { _x select 2 } };
// Sampled where the soldier is local: no adjusted pose without its record, and which lanes ever showed one.
BCT_leanViolations = [];
BCT_leanSampling = true;
[_lanes] spawn {
	params ["_lanes"];
	while { BCT_leanSampling } do {
		isNil {
			{
				_x params ["_u", "", "", "_case"];
				if (local _u && { alive _u } && { lifeState _u != "INCAPACITATED" } && { [animationState _u] call bcombat_fnc_lean_adjusted }) then {
					_u setVariable ["BCT_adjusted", true];
					if ((_u getVariable ["bcombat_lean", []]) isEqualTo []) then {
						BCT_leanViolations pushBackUnique [_case, animationState _u];
					};
				};
			} forEach _lanes;
		};
		sleep 0.02;
	};
};
isNil {
	bcombat_allow_initiative = true;
	{
		_x params ["_u", "_e", "_base", "_case"];
		private _point = ([_u, _e] call bcombat_fnc_get_threat_anchor) select 1;
		private _age = [_u, _u targetKnowledge _e] call bcombat_fnc_opening_age;
		if (_case == "attack") then {
			// The permission gate alone, at a fresh sighting: offered under the STOP.
			private _offered = ([_u, _e, _point, "Middle", 3, 0.5] call bcombat_fnc_cover_leans) select 0;
			[(_offered findIf { _x select 0 == "LeanR" }) >= 0, format ["the attack lane offers a lean under its STOP %1", _offered]] call BCT_assertTrue;
			(group _u) setCombatMode "RED";
			(group _u) reveal [_e, 4];
			continue;
		};
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		[_u] call _quiet;
		if (_case in ["animLock", "animReactive"]) then { _u disableAI "ANIM"; };
		private _leans = ([_u, _e, _point, "Middle", 3, _age] call bcombat_fnc_cover_leans) select 0;
		if (_hc > 0 && { _point isNotEqualTo [] } && { _leans findIf { _x select 0 == "LeanR" } < 0 }) then {
			// Report each gate independently even when the offer short-circuited.
			([_u, "LeanR"] call bcombat_fnc_lean_projection) params ["_eye", "_muzzle", "_body", "_after"];
			private _end = _muzzle vectorAdd ((vectorNormalized (_point vectorDiff _muzzle)) vectorMultiply bcombat_cover_opening_range);
			diag_log format ["[lean setup] HC enabled=%1 VIEW=%2 muzzle clear=%3 screened=%4 after=%5",
				_hcLean, [_u, "VIEW", _e] checkVisibility [_eye, _point], !([_end, _muzzle, _u, _e] call bcombat_fnc_is_hard_occluded),
				[_u, _e, _point, _body] call bcombat_fnc_lean_screen, [_u, _e, _point, _after] call bcombat_fnc_lean_screen];
		};
		diag_log format ["[lean test] %1", [_case, getPosATL _u vectorDiff _base, _leans, animationState _u, _age, (_u findNearestEnemy _u) == _e,
			currentCommand _u, _u checkAIFeature "ANIM", ([_u, _e, _u targetKnowledge _e, _point, "Middle"] call bcombat_fnc_cover_rises) select [0, 3], _point]];
		switch (true) do {
			case (_case == "deep"): {
				[_leans, [], "no lean reaches round the end from deep inside"] call BCT_assertEqual;
			};
			case (_case == "exposed"): {
				[_leans, [], "no lean that bares most of the torso, then or after the restore"] call BCT_assertEqual;
			};
			case (_case == "view"): {
				private _rises = ([_u, _e, _u targetKnowledge _e, _point, "Middle"] call bcombat_fnc_cover_rises) select [0, 3];
				[_rises select 0, true, format ["the neutral eye already sees %1", _rises]] call BCT_assertEqual;
			};
			case (_case in _reactive): {
				if (_case == "animReactive") then {
					[_leans, [], "a mission animation lock withholds the lean from return fire"] call BCT_assertEqual;
				};
				// Atomic with the other decisions, so no voluntary look can come first.
				[[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 1]] call bcombat_fnc_task_set, "return fire starts"] call BCT_assertTrue;
			};
			case (_case in ["struck", "through"]): {
				// In his lull, as after a shot of his own, so no voluntary look can come first. Then one round.
				_u setVariable ["bcombat_fire_time", time];
				_u forceWeaponFire [currentMuzzle _u, currentWeaponMode _u];
			};
			case (_case == "animLock"): {
				[_leans, [], "a mission animation lock withholds leans"] call BCT_assertEqual;
				private _result = [_u, _e, true] call bcombat_fnc_initiative_try;
				private _plan = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []];
				[!([_plan param [0, ""]] call bcombat_fnc_lean_is_pose), format ["the locked soldier compares only the other looks %1", [_result, _plan]]] call BCT_assertTrue;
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
					_u setVariable ["bcombat_lean", ["LeanR", time, clientOwner]];
					[([_u, _e, _point, "Middle", 3, _age] call bcombat_fnc_cover_leans) select 0, [], "no lean while an earlier one is restored"] call BCT_assertEqual;
					[[_u, "LeanR"] call bcombat_fnc_lean_enter, false, "no entry while an earlier lean is restored"] call BCT_assertEqual;
					_u setVariable ["bcombat_lean", nil];
				};
				private _result = [_u, _e, true] call bcombat_fnc_initiative_try;
				private _plan = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []];
				[[_result, _plan param [0, ""]], ["fire", _want], format ["%1 chooses the lean %2", _case, [_u targetKnowledge _e, _leans]]] call BCT_assertEqual;
				// Admitted, then locked before the task's first command.
				if (_case == "animLate") then { _u disableAI "ANIM"; };
			};
		};
	} forEach _lanes;
};
(_lanes select { (_x select 3) == "early" }) params [["_early", []]];
if (_early isNotEqualTo []) then {
	_early spawn {
		params ["_u", "", "_base"];
		private _until = time + 6;
		waitUntil { sleep 0.01; (_u getVariable ["bcombat_lean", []]) isNotEqualTo [] || { time > _until } };
		sleep 0.15;
		diag_log format ["[lean test] early order %1", [animationState _u]];
		_u doMove (_base vectorAdd [0, -20, 0]);
	};
};
private _leaners = _lanes select { !((_x select 3) in _never) && { !((_x select 3) in ["early", "attack"]) } };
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
	private _trigger = switch (true) do { case (_case in _reactive): { "fire" }; case (_case == "struck"): { "struck" }; default { "initiative" }; };
	[_entry param [3, ""], _trigger, format ["%1 lean comes from its own decision %2", _case, _entry]] call BCT_assertEqual;
} forEach _leaners;
if (_hc == 0) then {
	private _struck = ((_lanes select { (_x select 3) == "struck" }) select 0) select 0;
	private _look = ((_struck getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "look" }) param [0, []];
	[[_look param [2, ""], _look param [3, ""], _look param [4, ""]], ["considered", "struck", "LeanR"],
		format ["his round stopped by his cover brings the look at once %1", _look]] call BCT_assertEqual;
	private _through = ((_lanes select { (_x select 3) == "through" }) select 0) select 0;
	[[{ (_through getVariable ["bcombat_lean_through", -1]) >= 0 }, 3, 0.1] call BCT_waitUntil, "his watched round passes through the tin wall"] call BCT_assertTrue;
};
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
[_fired, format ["every lane fires from the lean %1", _leaners apply { [_x select 3, (_x select 0) getVariable ["BCT_leanShots", 0]] }]] call BCT_assertTrue;
{ [[_x select 0, "leans", 0] call bcombat_fnc_cover_field, 1, format ["%1 hold counts its lean", _x select 3]] call BCT_assertEqual; } forEach _leaners;

private _neutral = { (animationState _this) find "aadj" < 0 };
private _lane = { (_lanes select { (_x select 3) == _this }) select 0 };
if (_hc > 0) then {
	(_lanes select 0) params ["_u", "_e", "_base"];
	private _grp = group _u;
	private _sent = _u getVariable ["bcombat_lean", []];
	private _present = animationState _u == ("LeanR" call _leanOf) && { (_sent param [0, ""]) == "LeanR" };
	[_present, format ["lean setup needs a settled right lean and record at handoff %1", [_hcLean, animationState _u, _sent]]] call BCT_assertTrue;
	[_grp setGroupOwner _hc, "transfer the leaning soldier"] call BCT_assertTrue;
	[[{ !local _u && { owner _u == _hc } && { !local _grp } }, 18] call BCT_waitUntil, "HC receives unit and group"] call BCT_assertTrue;
	[[{ _u call _neutral && { (_u getVariable ["bcombat_lean", []]) isEqualTo [] } }, 12, 0.1] call BCT_waitUntil,
		format ["the new owner restores the lean %1", [animationState _u, _u getVariable ["bcombat_lean", []]]]] call BCT_assertTrue;
	_u setVariable ["BCT_leanDone", true, _hc];
	private _received = [{ !isNil { _u getVariable "BCT_leanReceipt" } }, 5] call BCT_waitUntil;
	[_received, "HC reports lean history and restores its setting"] call BCT_assertTrue;
	if (_received) then {
		private _receipt = _u getVariable "BCT_leanReceipt";
		_receipt params ["_locality", "_first", "_unrecorded", "_guard", "_final", "_switch"];
		diag_log format ["[lean transfer] enabled=%1 sent=%2 receipt=%3", _hcLean, _present, _receipt];
		[_locality, [_hc, true, true], "HC owns both soldier and group at receipt"] call BCT_assertEqual;
		[_switch, [_switch select 0, _hcLean, true, _switch select 0], "HC holds the requested lean setting then restores it"] call BCT_assertEqual;
		if (_present) then {
			[_first param [3, []], _sent, "HC sees an adjusted soldier with the transferred record"] call BCT_assertEqual;
			[_unrecorded, "HC never sees an adjusted soldier without the lean record"] call BCT_assertFalse;
			[_guard call _phases, ["restoring", "restored"], "HC guard issues and confirms the restore"] call BCT_assertEqual;
			[(_guard param [0, []]) param [5, ""], ["disabled", "orphan"] select _hcLean, "HC uses the expected lean guard"] call BCT_assertEqual;
			[[_final select 0] call bcombat_fnc_lean_adjusted, "HC finishes outside adjusted poses"] call BCT_assertFalse;
			[_final select [1, 2], [[], []], "HC clears the public record and local restore"] call BCT_assertEqual;
		};
	};
	deleteVehicle _e;
	[_grp setGroupOwner 2, "transfer back"] call BCT_assertTrue;
	[[{ local _u && { local _grp } && { _u getVariable ["bcombat_init_done", false] } }, 12] call BCT_waitUntil, "unit local again"] call BCT_assertTrue;
} else {
	private _actedAt = time;
	{
		_x params ["_u", "_e", "_base", "_case"];
		if (_case in ["order", "orderFire"]) then { _u doMove (_base call _goal); };
		switch (_case) do {
			case "pressure": { _u setVariable ["bcombat_suppression_level", 70]; };
			case "grenade": {
				// Any object stands in for the grenade: only the evasion's hand-over is under test.
				private _stand = createVehicle ["Land_Can_V3_F", (getPosATL _u) vectorAdd [3, 3, 0], [], 0, "CAN_COLLIDE"];
				_all pushBack _stand;
				[_u, _stand, _e, 4] call bcombat_fnc_grenade_evade;
			};
			case "stance": { _u setUnitPos "DOWN"; };
			case "takeover": {
				[[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 1]] call bcombat_fnc_task_set, "return fire takes the task"] call BCT_assertTrue;
			};
			case "preempt": {
				[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_base vectorAdd [2.35, -9, 0], objNull, 2, createHashMap], _e, "incoming fire"]] call bcombat_fnc_task_set,
					"a cover move takes over"] call BCT_assertTrue;
			};
			case "orphan": { _u setVariable ["bcombat_peek_stance", nil]; };
			case "animMid": { _u disableAI "ANIM"; };
			case "death": { _u allowDamage true; _u setDamage 1; };
			case "down": { _u setUnconscious true; };
			case "mission": { _u playMoveNow "AmovPknlMstpSrasWrflDnon_AmovPpneMstpSrasWrflDnon"; };
		};
	} forEach _lanes;
	private _movers = _lanes select { (_x select 3) in ["order", "orderFire"] };
	private _free = [{
		_movers findIf { getForcedSpeed (_x select 0) == bcombat_fire_pause_speed && { ([_x select 0] call bcombat_fnc_task_get_name) != "" } } < 0
	}, 1, 0.05] call BCT_waitUntil;
	[_free, format ["an order ends the fire pause at once %1", _movers apply { [_x select 3, getForcedSpeed (_x select 0), [_x select 0] call bcombat_fnc_task_get_name] }]] call BCT_assertTrue;
	private _restored = [{
		_lanes findIf { (_x select 3) in ["order", "orderFire", "pressure", "grenade", "stance", "preempt"] && { !((_x select 0) call _neutral) } } < 0
	}, 2.5, 0.05] call BCT_waitUntil;
	[_restored, format ["prompt restore %1", _lanes apply { [_x select 3, animationState (_x select 0)] }]] call BCT_assertTrue;
	("takeover" call _lane) params ["_keeper"];
	[!(_keeper call _neutral) && { (_keeper getVariable ["bcombat_lean", []]) isNotEqualTo [] },
		format ["a same-contact takeover keeps the seeing lean %1", [animationState _keeper, [_keeper] call bcombat_fnc_task_get_name]]] call BCT_assertTrue;
	{
		private _u = (_x call _lane) select 0;
		[[{ (_u getVariable ["bcombat_lean", []]) isEqualTo [] }, 3, 0.1] call BCT_waitUntil, format ["%1 releases the lean record", _x]] call BCT_assertTrue;
		private _issued = ([_u, _actedAt] call _leanLog) select { (_x select 2) == "restoring" };
		[_issued, [], format ["%1: no restore over a body bCombat no longer owns %2", _x, [_u, _actedAt] call _leanLog]] call BCT_assertEqual;
	} forEach ["death", "down", "mission"];
	("preempt" call _lane) params ["_runner", "", "", "", "", "_runnerAt"];
	[[{ _runner distance2D _runnerAt > 3 }, 12] call BCT_waitUntil, "the cover move still moves the soldier after the restore"] call BCT_assertTrue;
	private _orphan = ("orphan" call _lane) select 0;
	[[{ _orphan call _neutral }, bcombat_features_clock + 3, 0.1] call BCT_waitUntil,
		format ["the guard restores a lost lean %1", animationState _orphan]] call BCT_assertTrue;
	("early" call _lane) params ["_hurried", "", "", "", "", "_hurriedAt"];
	[[{ _hurried call _neutral && { (_hurried getVariable ["bcombat_lean", []]) isEqualTo [] } && { _hurried distance2D _hurriedAt > 3 } }, 12, 0.1] call BCT_waitUntil,
		format ["an order during the entry is obeyed and the lean restored %1", [animationState _hurried, [_hurried] call _leanLog]]] call BCT_assertTrue;
	{
		(_x call _lane) params ["_mover", "", "_moverBase"];
		[[{ _mover distance2D (_moverBase call _goal) < 14 }, 16] call BCT_waitUntil, format ["%1: the order still moves the soldier after the restore", _x]] call BCT_assertTrue;
	} forEach ["order", "orderFire"];
	("animMid" call _lane) params ["_locked"];
	waitUntil { sleep 0.1; time > _actedAt + bcombat_features_clock + 1.5 };
	private _waited = [_locked, _actedAt] call _leanLog;
	[!(_locked call _neutral) && { (_locked getVariable ["bcombat_lean", []]) isNotEqualTo [] }
		&& { !("restoring" in (_waited call _phases)) } && { "deferred" in (_waited call _phases) },
		format ["no lean command under a mission animation lock %1", [animationState _locked, _waited]]] call BCT_assertTrue;
	private _captiveAt = time;
	isNil { _locked setCaptive true; _locked enableAI "ANIM"; };
	waitUntil { sleep 0.1; time > _captiveAt + bcombat_features_clock + 1.5 };
	_waited = [_locked, _actedAt] call _leanLog;
	[(_locked getVariable ["bcombat_lean", []]) isNotEqualTo [] && { !("restoring" in (_waited call _phases)) },
		format ["no lean command on a captive %1", [animationState _locked, _waited]]] call BCT_assertTrue;
	// The same where the first command has shown nothing and the second is running when he is taken.
	isNil {
		private _second = [time - bcombat_lean_restore_wait, "retry", "PlayerCrouch", 1];
		_locked setVariable ["bcombat_lean_restore", _second];
		[_locked, _second] call bcombat_fnc_lean_unconfirmed;
	};
	[(_locked getVariable ["bcombat_lean", []]) isNotEqualTo [], "the lean of a captive waits after a second command too"] call BCT_assertTrue;
	_locked setCaptive false;
	[[{ _locked call _neutral && { (_locked getVariable ["bcombat_lean", []]) isEqualTo [] } }, bcombat_features_clock + 3, 0.1] call BCT_waitUntil,
		format ["the guard restores once he is free %1", [animationState _locked, [_locked, _actedAt] call _leanLog]]] call BCT_assertTrue;
	["restored" in (([_locked, _actedAt] call _leanLog) call _phases), format ["the restore was seen %1", [_locked, _actedAt] call _leanLog]] call BCT_assertTrue;
	("right" call _lane) params ["_u", "_e", "", "", "", "_at"];
	// Ending the look restores and leaves only the native residual (about 0.17 m right).
	deleteVehicle _e;
	[[{ _u call _neutral && { (_u getVariable ["bcombat_lean", []]) isEqualTo [] } }, 4, 0.1] call BCT_waitUntil,
		format ["the end of the look restores %1", animationState _u]] call BCT_assertTrue;
	sleep 0.6;
	private _shift = (getPosATL _u) vectorDiff _at;
	[(_shift select 0) > 0.05 && { (_shift select 0) < 0.3 } && { abs (_shift select 1) < 0.2 },
		format ["one bounded native residual %1", _shift]] call BCT_assertTrue;
	// The switch ends a lean that is still held.
	bcombat_allow_lean = false;
	[[{ _keeper call _neutral && { (_keeper getVariable ["bcombat_lean", []]) isEqualTo [] } }, 3, 0.1] call BCT_waitUntil,
		format ["switching the lean off restores it %1", [animationState _keeper, [_keeper] call _leanLog]]] call BCT_assertTrue;
	bcombat_allow_lean = true;
	("attack" call _lane) params ["_attacker", "_target"];
	private _attacking = [{ currentCommand _attacker in bcombat_engine_attack_commands }, 8, 0.1] call BCT_waitUntil;
	if (_attacking) then {
		private _point = ([_attacker, _target] call bcombat_fnc_get_threat_anchor) select 1;
		[([_attacker, _target, _point, "Middle", 3, 0.5] call bcombat_fnc_cover_leans) select 0, [],
			format ["no lean offered under an engine ATTACK %1", currentCommand _attacker]] call BCT_assertEqual;
		[[_attacker] call bcombat_fnc_lean_permitted, false, "no lean held under an engine ATTACK"] call BCT_assertEqual;
		[[{ (_attacker call _neutral && { (_attacker getVariable ["bcombat_lean", []]) isEqualTo [] }) || { currentCommand _attacker == "STOP" } }, 3, 0.1] call BCT_waitUntil,
			format ["an engine ATTACK ends a lean %1", [animationState _attacker, currentCommand _attacker]]] call BCT_assertTrue;
		diag_log format ["[lean attack] %1", [currentCommand _attacker, [_attacker] call _leanLog]];
	} else {
		diag_log format ["[BCOMBAT_TEST] INFO lean attack lane never reached ATTACK (cmd=%1), case not exercised", currentCommand _attacker];
	};
	(("down" call _lane) select 0) setUnconscious false;
};
BCT_leanSampling = false;
sleep 0.1;
{ diag_log format ["[lean final] %1", [_x select 3, [_x select 0] call _leanLog]]; } forEach _lanes;
[BCT_leanViolations, [], "a lean record clears only once the soldier is out of the lean"] call BCT_assertEqual;
{
	_x params ["_u", "", "", "_case"];
	[_u getVariable ["BCT_adjusted", false], false, format ["%1 never leans", _case]] call BCT_assertEqual;
} forEach (_lanes select { (_x select 3) in _never });
{
	_x params ["_u", "", "", "_case"];
	[(_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "look" }, [], format ["%1 considers no look of a round he fired through", _case]] call BCT_assertEqual;
} forEach (_lanes select { (_x select 3) == "through" });
[_all] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_lean = _saved select 3;
bcombat_corner_routine = _saved select 4;
bcombat_blind_compare = _saved select 5;
