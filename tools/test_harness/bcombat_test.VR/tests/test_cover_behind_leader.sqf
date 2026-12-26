// A follower runs to cover at once although his leader goes too (bcombat_cover_behind_leader).
// Pairs on a MOVE waypoint. The leader walks to his cover, which is what changes the plan of a man in his formation. The
// follower's way is clear for a direct run.
//   off      the switch is off: he walks first
//   none     no order: he runs, arrives and holds, and is back in his formation once let go
//   leader dead, attack, re-planned: no order either, but something changes between the choice of the run and its first frame
//            His leader falls: he runs without the doMove, which Arma would lose, and stays at his cover.
//            An ATTACK stands over him: no doMove goes on top of it.
//            His plan is made anew and he runs crouched, not upright: the cover's record says so too.
//   plan away: his plan cannot be read as one to the cover for a tenth of a second, and no order came. He goes on to his cover.
//   plan away, task gone: the same, and his task is taken away in the moment the plan is back. He is stopped before he has his
//            MOVE again, as after any other run, and is not set back along the old way.
//   the rest a mission's order 0.6 s after his start: the run ends at once, bCombat lets go and the order stands
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_halt_cover, bcombat_cover_behind_leader, bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _late = ["leader dead", "attack", "re-planned"];
// The ATTACK is over in the next frame, so what becomes of that run is not judged.
private _quiet = ["none", "plan away"] + (_late - ["attack"]);
// Runs the change in the frame of the start, after the task has chosen the run.
BCT_blStart = bcombat_fnc_hop_start;
bcombat_fnc_hop_start = {
	private _u = _this select 0;
	private _change = _u getVariable "BCT_blChange";
	if (isNil "_change" || { !canSuspend }) exitWith { _this call BCT_blStart };
	_u setVariable ["BCT_blChange", nil];
	private _args = _this;
	private _hop = createHashMap;
	if (_change == "re-planned") exitWith {
		// He gets down meanwhile, so that the plan has to be another one.
		_u switchMove "AmovPknlMstpSrasWrflDnon";
		private _until = time + 1.5;
		waitUntil { stance _u == "CROUCH" || { time > _until } };
		(_args select 1) set ["screen", [eyePos _u, objNull]];
		_hop = _args call BCT_blStart;
		diag_log text format ["[BCOMBAT_TEST] INFO test_cover_behind_leader: re-planned run %1 (%2, %3)", _hop get "result", stance _u, animationState _u];
		_hop
	};
	isNil {
		if (_change == "leader dead") then { (leader _u) setDamage 1; } else { BCT_blAttack = _u; };
		_hop = _args call BCT_blStart;
		BCT_blAttack = nil;
		// Noted in this frame: without a move of his own the leader's leaving can end the run in the next.
		_u setVariable ["BCT_blSeen", [_hop, [_u, "hopStance", ""] call bcombat_fnc_cover_field]];
	};
	_hop
};
// An ATTACK cannot be had for a chosen frame, so the question for it is answered for him in that frame.
BCT_blAsk = bcombat_fnc_in_engine_attack;
bcombat_fnc_in_engine_attack = { (!isNil "BCT_blAttack" && { BCT_blAttack isEqualTo (_this select 0) }) || { _this call BCT_blAsk } };
BCT_blOrder = bcombat_fnc_owner_move_order;
bcombat_fnc_owner_move_order = {
	private _u = _this select 0;
	_u setVariable ["BCT_blOrders", (_u getVariable ["BCT_blOrders", []]) + [[time, _this select 1, _this param [2, ""], _u checkAIFeature "MOVE"]]];
	_this call BCT_blOrder
};
private _pairs = [];
{
	private _base = [900 + 300 * _forEachIndex, 6400, 0];
	private _u = [west, _base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [5, -5, 0], [], 0, "NONE"];
	(group _u) setBehaviour "AWARE";
	{ _x setDir 0; _x setUnitPos "UP"; _x allowFleeing 0; } forEach [_u, _p];
	_pairs pushBack createHashMapFromArray [["case", _x], ["u", _u], ["p", _p], ["base", _base]];
} forEach (["off", "attack", "move", "move to leader's spot", "move to waypoint", "stop", "follow", "squad move", "speed 0"] + _quiet + ["plan away, task gone"]);
{ { [[_x] call BCT_waitUnitInit, "unit ready"] call BCT_assertTrue; } forEach [_x get "u", _x get "p"]; } forEach _pairs;
{ (group (_x get "u")) addWaypoint [(_x get "base") vectorAdd [0, 300, 0], 0]; } forEach _pairs;
[[{ _pairs findIf { !([_x get "p"] call bcombat_fnc_in_formation) || { !([_x get "u", waypointPosition [group (_x get "u"), 1]] call BCT_routePlan) } } < 0 }, 8] call BCT_waitUntil, "pairs on their way"] call BCT_assertTrue;
sleep 2;
// They stop where they are, so that every follower starts from rest.
{ (_x get "u") forceSpeed 0; } forEach _pairs;
[[{ _pairs findIf { vectorMagnitude velocity (_x get "p") > 0.2 || { !([_x get "p"] call bcombat_fnc_in_formation) } } < 0 }, 15] call BCT_waitUntil, "all stand"] call BCT_assertTrue;

private _began = {
	params ["_p", "_t0"];
	(_p getVariable ["bcombat_owner_log", []]) select { (_x select 0) >= _t0 && { (_x select 1) == "cover" } }
};
{
	private _case = _x get "case";
	private _u = _x get "u";
	private _p = _x get "p";
	private _from = getPosATL _p;
	private _leaderSpot = _u getPos [12, (_p getDir _u) + 40];
	// Away from his leader, so that nobody stands in the way.
	private _spot = _p getPos [11, _u getDir _p];
	_x set ["spot", _spot];
	_x set ["leaderSpot", _leaderSpot];
	_x set ["t0", time];
	bcombat_cover_behind_leader = _case != "off";
	// He may choose his own stance where the plan is to change.
	if (_case == "re-planned") then { _p setUnitPos "AUTO"; };
	if (_case in _late) then { _p setVariable ["BCT_blChange", _case]; };
	isNil {
		// Two metres a second rules out the run and leaves the walk.
		_u forceSpeed 2;
		{
			_x params ["_man", "_spot"];
			private _s = [_man, objNull, false, "request", -1, bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
			[[_s, [_spot, objNull, 0, createHashMap]] call bcombat_fnc_cover_dispatch, "move", _case + " accepted"] call BCT_assertEqual;
		} forEach [[_u, _leaderSpot], [_p, _spot]];
	};
	private _t0 = _x get "t0";
	[[{ (([_p, _t0] call _began) findIf { (_x select 2) == "moving" }) >= 0 }, 2, 0.02] call BCT_waitUntil, _case + " follower started"] call BCT_assertTrue;
	private _first = (([_p, _t0] call _began) select { (_x select 2) == "moving" }) param [0, [0, "", "", "", "", ""]];
	[_first select 4, ["direct hop", "doMove"] select (_case == "off"), format ["%1 first leg (%2)", _case, _first select 5]] call BCT_assertEqual;
	(_p getVariable ["BCT_blSeen", [_p getVariable ["bcombat_hop", createHashMap], [_p, "hopStance", ""] call bcombat_fnc_cover_field]]) params ["_hop", "_hopStance"];
	private _orders = (_p getVariable ["BCT_blOrders", []]) select { (_x select 0) >= _t0 };
	private _own = !(_case in ["off", "leader dead", "attack"]);
	if (_case != "off") then {
		[("ordered" in _hop) isEqualTo _own, format ["%1 the run has a move of its own: %2", _case, _own]] call BCT_assertTrue;
		[count _orders, parseNumber _own, format ["%1 orders at the start (%2)", _case, _orders]] call BCT_assertEqual;
		[_hop getOrDefault ["stance", "?"], _hopStance, _case + " the cover's record has the stance he runs in"] call BCT_assertEqual;
	};
	if (_own && { _orders isNotEqualTo [] }) then {
		[(_orders select 0 select 1) distance2D _spot < 0.1 && { (_orders select 0 select 2) == "MOVE" }, _case + " the move is to his cover"] call BCT_assertTrue;
		[((_hop get "ordered") select 0) distance2D _spot < 0.1, _case + " and the run knows it"] call BCT_assertTrue;
	};
	if (_case == "re-planned") then {
		[_hop get "stance", "Middle", "re-planned to a crouched run"] call BCT_assertEqual;
		["screen" in _hop, "re-planned and still looks for the cover's shelter at the end"] call BCT_assertTrue;
	};
	if (_case != "leader dead") then {
		[[{ ([_u, _t0] call _began) findIf { (_x select 2) == "moving" && { (_x select 4) == "doMove" } } >= 0 }, 2, 0.02] call BCT_waitUntil, _case + " leader walks"] call BCT_assertTrue;
	};
	if (_case in ["plan away", "plan away, task gone"]) then {
		private _ordered = _hop get "ordered";
		[[{ _ordered select 1 && { (_hop get "runAt") >= 0 } }, 3, 0.01] call BCT_waitUntil, _case + ": he runs and his plan shows the cover"] call BCT_assertTrue;
		// No command makes a plan unreadable for a moment, so the run is told of another spot instead.
		private _real = _ordered select 0;
		_ordered set [0, _real vectorAdd [0, 40, 0]];
		sleep 0.1;
		_ordered set [0, _real];
		[(_hop get "braking") == "order", _case + ": he brakes for it"] call BCT_assertTrue;
	};
	if (_case == "plan away, task gone") then {
		private _state = [];
		isNil {
			BCT_blPrev = getPosASL _p;
			BCT_blStep = 0;
			_state = [vectorMagnitude velocity _p, _p checkAIFeature "MOVE"];
			[_p] call bcombat_fnc_task_clear;
		};
		private _pfh = [{
			params ["_p"];
			private _now = getPosASL _p;
			BCT_blStep = BCT_blStep max (_now distance2D BCT_blPrev);
			BCT_blPrev = _now;
		}, 0, _p] call CBA_fnc_addPerFrameHandler;
		sleep 1.5;
		[_pfh] call CBA_fnc_removePerFrameHandler;
		private _stops = (_p getVariable ["BCT_blOrders", []]) select { (_x select 0) >= _t0 && { (_x select 2) == "STOP" } };
		diag_log text format ["[BCOMBAT_TEST] INFO test_cover_behind_leader: plan away, task gone at %1 m/s (MOVE %2): result %3, stops %4, longest step %5 m",
			(_state select 0) toFixed 1, _state select 1, _hop get "result", _stops apply { _x select 3 }, BCT_blStep toFixed 2];
		[_hop get "result", "cover ended", _case + ": no order"] call BCT_assertEqual;
		[_stops apply { _x select 3 }, [false], _case + ": stopped once, before he has his MOVE again"] call BCT_assertEqual;
		[BCT_blStep <= 1.15, format ["%1: not set back (%2 m in a frame)", _case, BCT_blStep]] call BCT_assertTrue;
		BCT_blPrev = nil;
		BCT_blStep = nil;
		continue
	};
	if (_case in (["off", "attack"] + _quiet)) then { continue };
	[[{ time >= (_hop getOrDefault ["start", time]) + 0.6 }, 1, 0.01] call BCT_waitUntil, _case + " 0.6 s into the run"] call BCT_assertTrue;
	[[_p] call bcombat_fnc_hop_active && { (_hop get "braking") == "" }, _case + " still running when the order comes"] call BCT_assertTrue;
	private _at = getPosATL _p;
	private _away = _from vectorAdd [-80, 20, 0];
	isNil {
		switch (_case) do {
			case "move": { _p doMove _away; };
			case "move to leader's spot": { _p doMove _leaderSpot; };
			case "move to waypoint": { _p doMove (waypointPosition [group _u, 1]); };
			case "stop": { doStop _p; };
			case "follow": { _p doFollow _u; };
			case "squad move": { [_u, _p] doMove _away; };
			case "speed 0": { _p forceSpeed 0; };
		};
	};
	// The brake holds him for a moment more.
	[[{ !([_p] call bcombat_fnc_hop_active) && { !([_p, "move"] call bcombat_fnc_owner_holds) } }, 1.5, 0.02] call BCT_waitUntil, _case + " ends the run"] call BCT_assertTrue;
	if (_case != "speed 0") then {
		// bCombat lets go as the run ends, and the task says so when it wakes.
		[[{ (([_p, _t0] call _began) findIf { (_x select 2) == "abandoned" && { (_x select 5) == "order replaced" } }) >= 0 }, 0.5, 0.01] call BCT_waitUntil, _case + " taken for an order"] call BCT_assertTrue;
	};
	switch (_case) do {
		case "move"; case "move to leader's spot"; case "move to waypoint": {
			private _goal = switch (_case) do { case "move": { _away }; case "move to waypoint": { waypointPosition [group _u, 1] }; default { _leaderSpot }; };
			[[{ currentCommand _p == "MOVE" && { ((expectedDestination _p) select 0) distance2D _goal < 1 } }, 1] call BCT_waitUntil, _case + " stands"] call BCT_assertTrue;
		};
		case "stop": { [currentCommand _p, "STOP", "stop stands"] call BCT_assertEqual; };
		case "speed 0": { [getForcedSpeed _p, 0, "the mission's speed stands"] call BCT_assertEqual; };
		case "squad move": {
			// Arma sends him there in formation with his leader. So it is his way that shows it, and that no plan leads to the cover.
			[[_p, _spot] call BCT_routePlan, format ["squad move instead of the cover (%1)", expectedDestination _p]] call BCT_assertFalse;
			[[{ _p distance2D _away < (_at distance2D _away) - 3 }, 8] call BCT_waitUntil, "squad move is carried out"] call BCT_assertTrue;
		};
		// He may be sent to the squad's waypoint while his leader is away. In no case is he on his way to the cover.
		default {
			[[{ formationLeader _p == _u && { [_p] call bcombat_fnc_in_formation
				|| { ((expectedDestination _p) param [1, ""]) == "LEADER PLANNED" && { ((expectedDestination _p) select 0) distance2D (waypointPosition [group _u, 1]) < 1 } } } }, 3] call BCT_waitUntil,
				format ["follow back with the squad (%1)", expectedDestination _p]] call BCT_assertTrue;
		};
	};
} forEach _pairs;

{
	private _case = _x get "case";
	private _p = _x get "p";
	private _t0 = _x get "t0";
	private _spot = _x get "spot";
	private _dead = _case == "leader dead";
	[[{ [_p, _t0] call _began findIf { (_x select 2) == "holding" } >= 0 }, 9] call BCT_waitUntil, _case + " the run arrives and he holds"] call BCT_assertTrue;
	[_p distance2D _spot <= 2.5, _case + " he holds at his spot"] call BCT_assertTrue;
	[([_p, _t0] call _began) findIf { (_x select 2) == "abandoned" }, -1, format ["%1 nothing is taken for an order (%2)", _case, [_p, _t0] call _began]] call BCT_assertEqual;
	[count ([_p] call bcombat_fnc_cover_hold) >= 5 && { [_p, "move"] call bcombat_fnc_owner_holds }, _case + " the hold is bCombat's"] call BCT_assertTrue;
	if (!_dead) then { [currentCommand _p, "STOP", _case + " he stands under its STOP"] call BCT_assertEqual; };
} forEach (_pairs select { (_x get "case") in _quiet });
private _back = _pairs select { (_x get "case") in (_quiet - ["leader dead"]) };
{ { [_x] call bcombat_fnc_task_rejoin; } forEach [_x get "u", _x get "p"]; } forEach _back;
{
	private _case = _x get "case";
	private _p = _x get "p";
	[[{ [_p] call bcombat_fnc_in_formation }, 15] call BCT_waitUntil, format ["%1 back in his formation (%2, %3)", _case, currentCommand _p, expectedDestination _p]] call BCT_assertTrue;
	[[_p, "move"] call bcombat_fnc_owner_holds, _case + " and let go"] call BCT_assertFalse;
} forEach _back;

{ [_x get "u"] call bcombat_fnc_task_clear; [_x get "p"] call bcombat_fnc_task_clear; } forEach _pairs;
{ [[_x get "u", _x get "p"]] call BCT_cleanup; } forEach _pairs;
bcombat_fnc_hop_start = BCT_blStart;
bcombat_fnc_in_engine_attack = BCT_blAsk;
bcombat_fnc_owner_move_order = BCT_blOrder;
BCT_blStart = nil;
BCT_blAsk = nil;
BCT_blOrder = nil;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_cover_behind_leader = _saved select 2;
bcombat_allow_initiative = _saved select 3;
