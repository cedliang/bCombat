// Buried order probe: what shows that a mission's order lies under the engine's ATTACK, without interrupting it?
//
// bCombat is off for the squads. Nine squads as in test_attack_cover. In each round one soldier under an ATTACK gets a
// doStop, as at the end of a cover move, and 1.5 s later one order of a list. Logged for two seconds: every CommandChanged
// of his group with the commands of its members, and his readable state before and after. Then a doFollow to his leader in
// half of the lanes, and an interruption of the ATTACK (combat mode BLUE and back) that shows which command is underneath.
// After it: the time until the ATTACK is back.
private _savedSides = +bcombat_allowed_sides;
bcombat_allowed_sides = [resistance];
private _cleanup = [];
private _logHas = {
	params ["_u", "_phase", ["_outcome", ""], ["_reasonPart", ""]];
	(([_u] call BCT_ownerEntries) findIf {
		(_x select 2) == _phase && { _outcome == "" || { (_x select 4) == _outcome } } && { _reasonPart == "" || { _reasonPart in (_x select 5) } }
	}) >= 0
};
// A RED squad of four (leader pinned, so the squad stands, in its own engine ATTACK) and a harmless, invulnerable enemy 90 m north.
private _mkFight = {
	params ["_base", ["_enemyDist", 90]];
	private _grp = createGroup [west, true];
	for "_i" from 0 to 3 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_i * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_cleanup pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	private _e = [east, _base vectorAdd [4, _enemyDist, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_cleanup append [_e, group _e];
	_cleanup pushBack _grp;
	[_grp, _e]
};
private _waitAttackers = {
	params ["_grp", "_n", "_secs"];
	private _found = [];
	[{
		_found = (units _grp) select { _x != leader _grp && { [_x] call bcombat_fnc_in_engine_attack } };
		count _found >= _n
	}, _secs, 0.1] call BCT_waitUntil;
	_found
};
private _restored = {
	params ["_u"];
	_u checkAIFeature "TARGET" && { _u checkAIFeature "AUTOTARGET" } && { _u checkAIFeature "MOVE" } && { _u checkAIFeature "PATH" }
		&& { isNil { _u getVariable "bcombat_task_ai_state" } }
};


BCT_b_wait = _waitAttackers;
BCT_b_state = {
	params ["_u"];
	[currentCommand _u, (expectedDestination _u) apply { if (_x isEqualType []) then { round (_x distance2D _u) } else { _x } }, unitReady _u, stopped _u,
		formLeader _u == _u, formationLeader _u == _u, moveToCompleted _u, moveToFailed _u, round (_u distance2D (formationPosition _u))]
};
private _lanes = [];
for "_i" from 0 to 8 do {
	([[1500 + 800 * _i, 60, 0]] call _mkFight) params ["_grp", "_enemy"];
	_lanes pushBack [_grp, _enemy, _i];
};
{ _x params ["_grp", "_enemy"]; { [_x, 8] call BCT_waitUnitInit; _x reveal [_enemy, 4]; } forEach units _grp; } forEach _lanes;
private _scripts = _lanes apply { _x spawn {
	params ["_grp", "_enemy", "_i"];
	_grp setVariable ["BCT_b_events", []];
	_grp addEventHandler ["CommandChanged", {
		params ["_g", "_label"];
		private _t0 = _g getVariable ["BCT_b_frame", 1e9];
		if (diag_frameNo < _t0) exitWith {};
		(_g getVariable "BCT_b_events") pushBack [diag_frameNo - _t0, _label, (units _g - [leader _g]) apply { currentCommand _x }];
	}];
	private _orders = ["none", "doMove", "commandMove", "doStop", "commandStop", "doFollow", "doWatch", "siblingMove", "doFire"];
	for "_n" from 0 to (missionNamespace getVariable ["BCT_buriedRounds", 8]) do {
		private _order = _orders select ((_n + _i) mod count _orders);
		private _follow = ((_n + floor (_i / 2)) mod 2) == 0;
		private _found = [_grp, 1, 12] call BCT_b_wait;
		if (_found isEqualTo []) then { diag_log format ["[buried] squad %1 round %2: nobody under an ATTACK", _i, _n]; continue; };
		private _u = selectRandom _found;
		private _index = (units _grp - [leader _grp]) find _u;
		private _sib = (units _grp - [leader _grp, _u]) select 0;
		doStop _u;
		sleep 1.5;
		private _held = [currentCommand _u, currentCommand _sib];
		private _before = [_u] call BCT_b_state;
		_grp setVariable ["BCT_b_events", []];
		private _goal = (getPosATL _u) vectorAdd [([-40, 40] select (_n mod 2)), -30, 0];
		isNil {
			_grp setVariable ["BCT_b_frame", diag_frameNo];
			switch (_order) do {
				case "doMove": { _u doMove _goal; };
				case "commandMove": { _u commandMove _goal; };
				case "doStop": { doStop _u; };
				case "commandStop": { commandStop _u; };
				case "doFollow": { _u doFollow leader _grp; };
				case "doWatch": { _u doWatch _goal; };
				case "siblingMove": { _sib doMove _goal; };
				case "doFire": { _u doFire _enemy; };
			};
		};
		private _same = [_u] call BCT_b_state;
		sleep 2;
		private _after = [_u] call BCT_b_state;
		private _events = +(_grp getVariable "BCT_b_events");
		_grp setVariable ["BCT_b_frame", 1e9];
		if (_follow) then { _u doFollow leader _grp; sleep 0.5; };
		private _under = ["", "", ""];
		isNil {
			_under = [currentCommand _u];
			private _mode = unitCombatMode _u;
			_u setUnitCombatMode "BLUE";
			_under pushBack currentCommand _u;
			_u setUnitCombatMode _mode;
			_under pushBack currentCommand _u;
		};
		private _t = time;
		private _seq = [];
		private _back = [{
			private _c = currentCommand _u;
			if (_seq isEqualTo [] || { (_seq select -1) select 1 != _c }) then { _seq pushBack [(time - _t) toFixed 2, _c]; };
			_c in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]
		}, 6, 0.03] call BCT_waitUntil;
		diag_log text format ["[buried] %1", str [_i, _n, _order, _follow, _held, _index, _before, _same, _after, _events, _under, _back, _seq]];
		_u doFollow leader _grp;
		_sib doFollow leader _grp;
		sleep 0.5;
	};
} };
waitUntil { sleep 0.5; _scripts findIf { !scriptDone _x } < 0 };
[_cleanup] call BCT_cleanup;
bcombat_allowed_sides = _savedSides;
[true, "buried order probe ran"] call BCT_assertTrue;
