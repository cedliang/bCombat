// Fire at a place: do suppressFor and doSuppressiveFire fire at a remembered position, and can the Suppress
// command be ended and handed back?
// Each lane: a west rifleman (subordinate of a west leader who holds fire, 6 m behind him) in the open, an east
// rifleman 120 m north in the open (passive, PATH locked). A wall of four Land_CncWall4_F stands 12 m east of the
// enemy, 3 m in front of the hiding place. 0 s reveal, he engages; 8 s the enemy is moved behind the wall (hidden);
// 13 s the arm's command; then (defaults) 28 s the end method; 40 s the hand-back order (doFollow leader); 55 s end.
// Rows: "pt" every 0.5 s per lane (command, rounds, VIEW, last-seen age, attack target, speed, slot distance),
// "pshot" per round (aim miss of the initial line from the remembered and the actual position), "plane" summary.
// Arms: none, dsfObj (doSuppressiveFire <enemy>), dsfPos (doSuppressiveFire <remembered position ASL>),
// dsfBare (doSuppressiveFire <a point 25 m west of it, where nobody was>), sfTarget (doTarget enemy + suppressFor 12),
// sfWatch (doWatch remembered position + suppressFor 12), dsfSeen (control: doSuppressiveFire <enemy>, never hidden),
// dsfGone and sfGone (as dsfPos and sfWatch, but at 8 s the enemy is hidden from view altogether with hideObjectGlobal and
// moved 40 m further away, so that the remembered position is a place where nobody is).
// End methods: keep (nothing), sf0 (suppressFor 0), watchNull (doWatch objNull), stop (doStop), follow (doFollow leader),
// targetNull (doTarget objNull), move (doMove 10 m east of him).
// FE_params: [[[arm, end method, leader may order attacks (default true)], ...], range, end at, hand back at, stop at]
FE_params params [["_lanesSpec", []], ["_range", 120], ["_endAt", 28], ["_backAt", 40], ["_stopAt", 55]];
private _pt = [];
private _lanes = [];
{
	_x params ["_arm", "_endBy", ["_attack", true]];
	private _i = _forEachIndex;
	private _o = [700 + 1300 * (_i mod 6), 700 + 1300 * floor (_i / 6), 0];
	private _g = createGroup [west, true];
	private _lead = _g createUnit ["B_Soldier_TL_F", _o vectorAdd [0, -6, 0], [], 0, "CAN_COLLIDE"];
	private _s = _g createUnit ["B_Soldier_F", _o, [], 0, "CAN_COLLIDE"];
	_s setPosATL _o;
	_g selectLeader _lead;
	_lead setUnitCombatMode "BLUE";
	_lead disableAI "PATH";
	{ _x allowDamage false; _x allowFleeing 0; _x setDir 0 } forEach [_lead, _s];
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	// Fixture control only: without it the leader may send the rifleman to attack the enemy he lost.
	if (!_attack) then { _g enableAttack false };
	private _eg = createGroup [east, true];
	private _e = _eg createUnit ["O_Soldier_F", _o vectorAdd [0, _range, 0], [], 0, "CAN_COLLIDE"];
	_e setPosATL (_o vectorAdd [0, _range, 0]);
	_e setDir 180;
	{ _e disableAI _x } forEach ["PATH", "SUPPRESSION"];
	_e setUnitPos "UP";
	_e allowDamage false;
	_eg setCombatMode "BLUE";
	_eg setBehaviour "COMBAT";
	private _walls = [];
	{
		private _w = createVehicle ["Land_CncWall4_F", _o vectorAdd [_x, _range - 3, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 0;
		_walls pushBack _w;
	} forEach [6, 10, 14, 18];
	private _lane = createHashMapFromArray [["id", format ["p%1", _i]], ["arm", _arm], ["end", [_endBy, _endBy + "/noattack"] select !_attack], ["s", _s], ["lead", _lead],
		["e", _e], ["walls", _walls], ["hide", _o vectorAdd [12, _range + 1.5, 0]], ["seen", _o vectorAdd [0, _range, 0]],
		["mem", []], ["shots", 0], ["origin", _o]];
	_s setVariable ["FE_lane", _lane];
	_s addEventHandler ["FiredMan", {
		params ["_u", "_weapon", "", "", "", "", "_b"];
		private _lane = _u getVariable "FE_lane";
		if (_weapon != primaryWeapon _u || { isNil "FE_t0" }) exitWith {};
		_lane set ["shots", (_lane get "shots") + 1];
		if (isNull _b) exitWith {};
		private _p = getPosASL _b;
		private _v = vectorNormalized (velocity _b);
		private _miss = {
			params ["_q"];
			if (_q isEqualTo []) exitWith { -1 };
			private _d = _q vectorDiff _p;
			vectorMagnitude (_d vectorDiff (_v vectorMultiply (_d vectorDotProduct _v)))
		};
		private _e = _lane get "e";
		["pshot", [["lane", _lane get "id"], ["arm", _lane get "arm"], ["t", (time - FE_t0) toFixed 2],
			["mMem", ([_lane get "mem"] call _miss) toFixed 2], ["mAct", ([aimPos _e] call _miss) toFixed 2],
			["mSeen", ([(AGLToASL (_lane get "seen")) vectorAdd [0, 0, 1.4]] call _miss) toFixed 2],
			["cmd", currentCommand _u]]] call FE_row;
	}];
	_lanes pushBack _lane;
} forEach _lanesSpec;

sleep 2;
FE_t0 = time;
{ (_x get "s") reveal [_x get "e", 4]; (_x get "lead") reveal [_x get "e", 4] } forEach _lanes;
private _phase = 0;
private _nextSample = 0;
private _view = {
	params ["_lane"];
	[objNull, "VIEW"] checkVisibility [eyePos (_lane get "s"), eyePos (_lane get "e")]
};
while { time - FE_t0 < _stopAt } do {
	private _now = time - FE_t0;
	if (_phase == 0 && { _now >= 8 }) then {
		_phase = 1;
		{
			private _arm = _x get "arm";
			switch (true) do {
				case (_arm == "dsfSeen"): {};
				case (_arm in ["dsfGone", "sfGone"]): {
					(_x get "e") hideObjectGlobal true;
					(_x get "e") setPosATL ((_x get "seen") vectorAdd [0, 40, 0]);
				};
				default { (_x get "e") setPosATL (_x get "hide") };
			};
		} forEach _lanes;
	};
	if (_phase == 1 && { _now >= 13 }) then {
		_phase = 2;
		{
			private _s = _x get "s";
			private _e = _x get "e";
			private _tk = _s targetKnowledge _e;
			private _mem = _tk select 6;
			_mem = [_mem select 0, _mem select 1, (getTerrainHeightASL _mem) + 1.4];
			_x set ["mem", _mem];
			_x set ["tk", [_tk select 2, _tk select 5, (_x get "seen") distance2D _mem]];
			switch (_x get "arm") do {
				case "dsfObj": { _s doSuppressiveFire _e };
				case "dsfSeen": { _s doSuppressiveFire _e };
				case "dsfPos": { _s doSuppressiveFire _mem };
				case "dsfGone": { _s doSuppressiveFire _mem };
				case "sfGone": { _s doWatch (ASLToAGL _mem); _s suppressFor 12 };
				case "dsfBare": { _s doSuppressiveFire (_mem vectorAdd [-25, 0, 0]) };
				case "sfTarget": { _s doTarget _e; _s suppressFor 12 };
				case "sfWatch": { _s doWatch (ASLToAGL _mem); _s suppressFor 12 };
			};
			["parm", [["lane", _x get "id"], ["arm", _x get "arm"], ["view", ([_x] call _view) toFixed 2],
				["lastSeen", (_tk select 2) toFixed 1], ["err", (_tk select 5) toFixed 1], ["memFromSeen", ((_x get "seen") distance2D _mem) toFixed 1],
				["memFromNow", (_e distance2D _mem) toFixed 1],
				["cmd", currentCommand _s]]] call FE_row;
		} forEach _lanes;
	};
	if (_phase == 2 && { _now >= _endAt }) then {
		_phase = 3;
		{
			private _s = _x get "s";
			switch ((_x get "end") splitString "/" select 0) do {
				case "sf0": { _s suppressFor 0 };
				case "watchNull": { _s doWatch objNull };
				case "stop": { doStop _s };
				case "follow": { _s doFollow (_x get "lead") };
				case "targetNull": { _s doTarget objNull };
				case "move": { _s doMove ((getPosATL _s) vectorAdd [10, 0, 0]) };
			};
		} forEach _lanes;
	};
	if (_phase == 3 && { _now >= _backAt }) then {
		_phase = 4;
		// Hand back: the leader moves 15 m east and the soldier is told to follow him.
		{
			private _lead = _x get "lead";
			_lead enableAI "PATH";
			_lead doMove ((getPosATL _lead) vectorAdd [15, 0, 0]);
			(_x get "s") doFollow _lead;
		} forEach _lanes;
	};
	if (_now >= _nextSample) then {
		_nextSample = _nextSample + 0.5;
		{
			private _s = _x get "s";
			private _e = _x get "e";
			private _tk = _s targetKnowledge _e;
			private _slot = formationPosition _s;
			["pt", [["lane", _x get "id"], ["arm", _x get "arm"], ["end", _x get "end"], ["t", _now toFixed 1], ["cmd", currentCommand _s],
				["shots", _x get "shots"], ["view", ([_x] call _view) toFixed 2], ["age", (time - (_tk select 2)) toFixed 1],
				["att", [0, 1] select (getAttackTarget _s == _e)], ["asg", [0, 1] select (assignedTarget _s == _e)],
				["speed", (vectorMagnitude velocity _s) toFixed 1],
				["slot", [-1, (_s distance2D _slot) toFixed 1] select (count _slot >= 2)],
				["lead", ((_x get "lead") distance2D (_x get "origin")) toFixed 1], ["unitPos", stance _s],
				["task", if (FE_isBCombat) then { ((_s getVariable ["bcombat_task", []]) param [1, ""]) select [12] } else { "" }]]] call FE_row;
		} forEach _lanes;
	};
	sleep 0.05;
};
{
	private _s = _x get "s";
	["plane", [["lane", _x get "id"], ["arm", _x get "arm"], ["end", _x get "end"], ["shots", _x get "shots"], ["cmd", currentCommand _s],
		["slot", (_s distance2D (formationPosition _s)) toFixed 1], ["moved", (_s distance2D (_x get "origin")) toFixed 1],
		["tk", _x getOrDefault ["tk", []]]]] call FE_row;
	{ deleteVehicle _x } forEach ([_s, _x get "lead", _x get "e"] + (_x get "walls"));
} forEach _lanes;
FE_t0 = nil;
true
