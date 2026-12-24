// What ends an order to fire. One lane is a west rifleman and a passive, invulnerable east rifleman in plain view.
// Every lane runs its own list of timed steps. Everything else only observes.
//
// FO_params: [waves, settings]. A wave is [end, lanes], and its lanes run together. A lane is
// [label, copies, steps, options]. A step is [seconds, action, action, ...]. Options is a list of [key, value]:
//   rng     metres to the enemy (120)       squad  true: he follows a leader who stands behind him and never fires
//   face    degrees he stands turned away from the enemy at the start (0)
//   known   false: nobody tells him of the enemy     low   true: the enemy crouches behind a low barrier
//   rival   true: a second enemy stands 25 m to the side at half the range, and he is told of him too
//   cls     shooter's class                 walk   true: his group has a waypoint 150 m to the east from the start
// Second 0 is when his group goes to YELLOW and the enemy is revealed to it. Before that it holds fire under BLUE.
//
// Actions, besides the cancel candidates listed in FO_cancel:
//   doFire commandFire      the engine's order at the enemy, as a mission gives it
//   task                    bCombat's fire task at the enemy (bcombat arm)          clear   end his task
//   mute                    keep ending his tasks from now on, so that nothing of bCombat's starts again
//   BLUE GREEN WHITE YELLOW RED (group)   uBLUE uGREEN uWHITE uYELLOW uRED (the soldier)
//   stop domove             doStop, and doMove 100 m to the east           bossgo   his leader walks 150 m to the east
//   lock unlock             a mission's FIREWEAPON lock      wp   a waypoint 150 m to the east
//   kill                    the enemy dies                   second  a second enemy stands up 25 m to the east of the first
//   away back               the enemy is 1500 m up, and back
//   doTarget                the engine's order to aim at the enemy          autoOff   AUTOTARGET off, as in bCombat's fire task
//   targetOff hold          TARGET off and forceSpeed 0, as in the fire task's overwatch pause
//   targetSecond            the mission's own doTarget at the second enemy
//   fireSecond              the mission's own doFire at the second enemy
//   friend friendGone       a soldier of his side stands in the lane 12 m in front of him, and leaves
//                           Options friendAt [12, 0]: metres in front of him and beside the line to the enemy
FO_params params [["_waves", []], ["_settings", []]];
private _isB = isClass (configFile >> "CfgPatches" >> "bcombat");
if (_isB) then { bcombat_allowed_sides = [west]; bcombat_suppressive_fire_duration = [1.5, 4]; };
{ missionNamespace setVariable _x; diag_log text format ["[FO] setting %1=%2", _x select 0, _x select 1] } forEach _settings;
{
	diag_log text format ["[FO] command %1", _x];
} forEach ((supportInfo "") select { (toLowerANSI _x) regexMatch ".*(fire|dotarget|commandtarget|dowatch|commandwatch|ignoretarget|forgettarget|assignedtarget|attacktarget|combatmode|canceltarget).*" });

FO_helper = objNull;
FO_make = {
	params ["_u", "_how", ["_where", [50, 180]]];
	private _p = _u getPos _where;
	switch (_how) do {
		case "global": { createVehicle ["Land_HelipadEmpty_F", _p, [], 0, "CAN_COLLIDE"] };
		case "local": { createVehicleLocal ["Land_HelipadEmpty_F", _p, [], 0, "CAN_COLLIDE"] };
		case "simple": { createSimpleObject ["Land_HelipadEmpty_F", AGLToASL _p, true] };
	}
};
FO_cancel = createHashMapFromArray [
	["keep", {}],
	["both", { _u doTarget objNull; _u doWatch objNull; }],
	["dfNull", { _u doFire objNull; }],
	["cfNull", { _u commandFire objNull; }],
	["ctNull", { _u commandTarget objNull; }],
	["cwNull", { _u commandWatch objNull; }],
	["dsfZero", { _u doSuppressiveFire [0, 0, 0]; }],
	["dsfUnder", { _u doSuppressiveFire ((getPosASL _u) vectorAdd [0, 0, -50]); }],
	["dsfUnderBoth", { _u doSuppressiveFire ((getPosASL _u) vectorAdd [0, 0, -50]); _u doTarget objNull; _u doWatch objNull; }],
	["uniform", { _u doFire (uniformContainer _u); _u doTarget objNull; _u doWatch objNull; }],
	["vest", { _u doFire (vestContainer _u); _u doTarget objNull; _u doWatch objNull; }],
	// What bCombat's fire task would use at its end: the order goes, the target he already had stays.
	["release", { [_u, "Land_HelipadEmpty_F"] call FO_disarm; if (alive _e) then { _u doTarget _e; }; }],
	["light", { private _h = createVehicleLocal ["#lightpoint", _u getPos [50, 180], [], 0, "CAN_COLLIDE"]; _u doFire _h; _u doTarget objNull; _u doWatch objNull; deleteVehicle _h; }],
	["dsfNull", { _u doSuppressiveFire objNull; }],
	["fatNull", { _u fireAtTarget [objNull]; }],
	["dfSelf", { _u doFire _u; }],
	["dfSelfBoth", { _u doFire _u; _u doTarget objNull; _u doWatch objNull; }],
	["dtSelf", { _u doTarget _u; }],
	["ignore", { (group _u) ignoreTarget [_e, true]; [_u, _e] spawn { params ["_u", "_e"]; sleep 0.5; (group _u) ignoreTarget [_e, false]; }; }],
	["forget", { (group _u) forgetTarget _e; }],
	["careless", { _u setCombatBehaviour "CARELESS"; _u spawn { sleep 0.5; _this setCombatBehaviour "AWARE"; }; }],
	["pulseFrame", { private _m = unitCombatMode _u; _u setUnitCombatMode "BLUE"; _u setUnitCombatMode _m; }],
	["pulseLong", { _u spawn { private _m = unitCombatMode _this; _this setUnitCombatMode "BLUE"; sleep 2; _this setUnitCombatMode _m; }; }],
	["regroup", { [_u] joinSilent createGroup [west, true]; (group _u) setCombatMode "BLUE"; }],
	["helper", { private _h = [_u, "global"] call FO_make; _u doFire _h; deleteVehicle _h; }],
	["helperLocal", { private _h = [_u, "local"] call FO_make; _u doFire _h; deleteVehicle _h; }],
	["helperLocalBoth", { private _h = [_u, "local"] call FO_make; _u doFire _h; _u doTarget objNull; _u doWatch objNull; deleteVehicle _h; }],
	["helperTarget", { private _h = [_u, "local"] call FO_make; _u doTarget _h; deleteVehicle _h; }],
	["helperSimple", { private _h = [_u, "simple"] call FO_make; _u doFire _h; deleteVehicle _h; }],
	["helperKept", { if (isNull FO_helper) then { FO_helper = [_u, "local"] call FO_make; FO_helper enableSimulation false; FO_helper setPosASL [0, 0, -50]; }; _u doFire FO_helper; }],
	["helperKeptBoth", { if (isNull FO_helper) then { FO_helper = [_u, "local"] call FO_make; FO_helper enableSimulation false; FO_helper setPosASL [0, 0, -50]; }; _u doFire FO_helper; _u doTarget objNull; _u doWatch objNull; }]
];
FO_kept = createHashMap;
FO_disarm = {
	params ["_u", "_class"];
	private _h = FO_kept getOrDefault [_class, objNull];
	if (isNull _h) then {
		_h = createVehicleLocal [_class, [0, 0, 0], [], 0, "CAN_COLLIDE"];
		_h enableSimulation false; _h hideObject true; _h setPosASL [-5000, -5000, 0];
		FO_kept set [_class, _h];
	};
	_u doFire _h;
};
FO_step = {
	params ["_lane", "_act"];
	private _u = _lane get "u";
	private _e = _lane get "e";
	private _g = group _u;
	switch (true) do {
		case (_act in FO_cancel): { call (FO_cancel get _act) };
		case (_act in ["BLUE", "GREEN", "WHITE", "YELLOW", "RED"]): { _g setCombatMode _act };
		case ((_act select [0, 1]) == "u" && { (_act select [1]) in ["BLUE", "GREEN", "WHITE", "YELLOW", "RED"] }): { _u setUnitCombatMode (_act select [1]) };
		// Any class as the kept helper: "kept CLASS".
		case ((_act select [0, 5]) == "kept "): { [_u, _act select [5]] call FO_disarm; _u doTarget objNull; _u doWatch objNull; };
		case (_act == "doTarget"): { _u doTarget _e };
		case (_act == "targetSecond"): { _u doTarget (_lane get "e2") };
		case (_act == "autoOff"): { _u disableAI "AUTOTARGET" };
		case (_act == "targetOff"): { _u disableAI "TARGET" };
		case (_act == "hold"): { _u forceSpeed 0 };
		case (_act == "doFire"): { _u doFire _e };
		case (_act == "commandFire"): { _u commandFire _e };
		case (_act == "fireSecond"): { _u doFire (_lane get "e2") };
		case (_act == "task"): { [_u, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_e, 2]] call bcombat_fnc_task_set };
		case (_act == "clear"): { [_u] call bcombat_fnc_task_clear };
		case (_act == "mute"): { _u spawn { while { alive _this } do { if ([_this] call bcombat_fnc_has_task) then { [_this] call bcombat_fnc_task_clear; }; sleep 0.05; }; } };
		case (_act == "lock"): { _u disableAI "FIREWEAPON" };
		case (_act == "unlock"): { _u enableAI "FIREWEAPON" };
		case (_act == "stop"): { doStop _u };
		case (_act == "domove"): { _u doMove (_u getPos [100, 90]) };
		case (_act == "bossgo"): { leader _u enableAI "PATH"; _g addWaypoint [_u getPos [150, 90], 0]; };
		case (_act == "wp"): { _g addWaypoint [_u getPos [150, 90], 0] };
		case (_act == "kill"): { _e allowDamage true; _e setDamage 1 };
		case (_act == "second"): { private _e2 = [_lane get "at", 25, _lane get "rng"] call FO_enemy; _lane set ["e2", _e2]; _g reveal [_e2, 4]; };
		case (_act == "away"): { _e setPosATL ((_lane get "epos") vectorAdd [0, 0, 1500]); _e enableSimulation false; };
		case (_act == "back"): { _e enableSimulation true; _e setPosATL (_lane get "epos"); };
		case (_act == "friend"): {
			private _f = (createGroup [west, true]) createUnit ["B_Soldier_F", ((_u getPos [(_lane get "friendAt") select 0, _u getDir _e]) getPos [(_lane get "friendAt") select 1, (_u getDir _e) + 90]), [], 0, "CAN_COLLIDE"];
			_f setDir (_u getDir _e);
			_f disableAI "ALL"; _f setUnitPos "UP"; _f setVariable ["FO_hits", 0];
			_f addEventHandler ["HandleDamage", { params ["_f", "", "", "", "_ammo"]; if (_ammo != "") then { _f setVariable ["FO_hits", (_f getVariable "FO_hits") + 1]; }; 0 }];
			_lane set ["f", _f];
		};
		case (_act == "friendGone"): { (_lane get "f") setPosATL [10, 10, 0] };
		default { diag_log text format ["[FO] UNKNOWN action %1", _act]; };
	};
};
FO_enemy = {
	params ["_at", "_dx", "_rng"];
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _at vectorAdd [_dx, _rng, 0], [], 0, "CAN_COLLIDE"];
	_e allowDamage false;
	{ _e disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON", "FSM", "ANIM"];
	_e setUnitPos "UP"; _e setDir 180;
	_e
};
FO_off = {
	params ["_u", "_v", "_t"];
	if (isNull _t) exitWith { -1 };
	acos ((((aimPos _t) vectorDiff (eyePos _u)) vectorCos _v) min 1 max -1)
};
FO_state = {
	params ["_lane"];
	private _u = _lane get "u";
	private _e = _lane get "e";
	[assignedTarget _u == _e, isNull assignedTarget _u, getAttackTarget _u == _e, currentCommand _u, (expectedDestination _u) select 1, combatMode group _u, unitCombatMode _u,
		round ([_u, _u weaponDirection currentWeapon _u, _e] call FO_off), if (isClass (configFile >> "CfgPatches" >> "bcombat")) then { [_u] call bcombat_fnc_task_get_name } else { "" },
		round (_u distance2D (_lane get "at")), stopped _u]
};
{
	_x params ["_end", "_table"];
	private _wave = _forEachIndex;
	private _lanes = [];
	private _all = [];
	{
		_x params ["_label", "_copies", "_steps", ["_options", []]];
		private _opt = createHashMapFromArray _options;
		for "_i" from 1 to _copies do {
			private _k = count _lanes;
			private _at = [600 + 330 * (_k % 21), 600 + 700 * floor (_k / 21), 0];
			private _g = createGroup [west, true];
			private _boss = objNull;
			if (_opt getOrDefault ["squad", false]) then {
				_boss = _g createUnit ["B_Soldier_F", _at vectorAdd [4, -6, 0], [], 0, "CAN_COLLIDE"];
				{ _boss disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "PATH", "FSM"];
				_boss setDir 0;
			};
			private _u = _g createUnit [_opt getOrDefault ["cls", "B_Soldier_F"], _at, [], 0, "CAN_COLLIDE"];
			if (!isNull _boss) then { _g selectLeader _boss; };
			_u setDir (_opt getOrDefault ["face", 0]); _u allowDamage false; _u setSkill 0.7;
			_g setBehaviour "AWARE"; _g setCombatMode "BLUE";
			private _rng = _opt getOrDefault ["rng", 120];
			private _e = [_at, 0, _rng] call FO_enemy;
			private _more = [];
			if (_opt getOrDefault ["low", false]) then {
				_e setUnitPos "MIDDLE";
				private _w = createVehicle ["Land_CncBarrier_F", _at vectorAdd [0, _rng - 1.5, 0], [], 0, "CAN_COLLIDE"];
				_w setDir 0; _more pushBack _w;
			};
			private _e2 = if (_opt getOrDefault ["rival", false]) then { [_at, 25, _rng / 2] call FO_enemy } else { objNull };
			if (_opt getOrDefault ["walk", false]) then { _g addWaypoint [_at vectorAdd [150, 0, 0], 0]; };
			private _lane = createHashMapFromArray [["label", _label], ["i", _i], ["u", _u], ["e", _e], ["e2", _e2], ["f", objNull], ["more", _more], ["known", _opt getOrDefault ["known", true]], ["at", _at], ["rng", _rng], ["epos", getPosATL _e],
				["todo", +_steps], ["shots", []], ["states", []], ["look", []],
				["friendAt", _opt getOrDefault ["friendAt", [12, 0]]], ["commands", []], ["next", 0]];
			_u setVariable ["FO_lane", _lane];
			_u addEventHandler ["Fired", {
				params ["_u", "", "", "", "", "", "_b"];
				private _lane = _u getVariable "FO_lane";
				private _v = velocity _b;
				private _f = _lane get "f";
				private _miss = if (isNull _f) then { -1 } else {
					private _d = (aimPos _f) vectorDiff (getPosASL _b);
					private _n = vectorNormalized _v;
					vectorMagnitude (_d vectorDiff (_n vectorMultiply (_d vectorDotProduct _n)))
				};
				(_lane get "shots") pushBack [(time - FO_t0) toFixed 2, round ([_u, _v, _lane get "e"] call FO_off), round ([_u, _v, _lane get "e2"] call FO_off), _miss toFixed 1];
			}];
			_lanes pushBack _lane;
		};
	} forEach _table;
	sleep 5;
	FO_t0 = time;
	{
		private _u = _x get "u";
		(group _u) setCombatMode "YELLOW";
		if (_x get "known") then { (group _u) reveal [_x get "e", 4]; };
		if (!isNull (_x get "e2")) then { (group _u) reveal [_x get "e2", 4]; };
	} forEach _lanes;
	while { time - FO_t0 < _end } do {
		private _t = time - FO_t0;
		{
			private _lane = _x;
			// Every change of command, with where it leads: to the enemy, or somewhere else.
			private _u = _lane get "u";
			private _now = [currentCommand _u, getAttackTarget _u == (_lane get "e"), assignedTarget _u == (_lane get "e")];
			private _log = _lane get "commands";
			if (_log isEqualTo [] || { (_log select -1) select [1, 3] isNotEqualTo _now }) then {
				_log pushBack [_t toFixed 1, _now select 0, _now select 1, _now select 2, round (((expectedDestination _u) select 0) distance2D (_lane get "e")), str assignedTarget _u];
			};
			private _todo = _lane get "todo";
			while { _todo isNotEqualTo [] && { _t >= (_todo select 0) select 0 } } do {
				private _s = _todo deleteAt 0;
				(_lane get "states") pushBack [_t toFixed 2, "before " + str (_s select [1, 99]), [_lane] call FO_state];
				isNil { { [_lane, _x] call FO_step; } forEach (_s select [1, 99]); };
				(_lane get "look") pushBack [_t + 0.7, _s select [1, 99]];
			};
			private _look = _lane get "look";
			while { _look isNotEqualTo [] && { _t >= (_look select 0) select 0 } } do {
				private _s = _look deleteAt 0;
				(_lane get "states") pushBack [_t toFixed 2, "after " + str (_s select 1), [_lane] call FO_state];
			};
		} forEach _lanes;
		sleep 0.05;
	};
	{
		private _lane = _x;
		private _f = _lane get "f";
		private _name = format ["wave=%1 lane=%2#%3", _wave, _lane get "label", _lane get "i"];
		diag_log text format ["[FO] LANE %1 end=%2 moved=%3 friendhits=%4 alive=%5", _name, _end, round ((_lane get "u") distance2D (_lane get "at")), if (isNull _f) then { -1 } else { _f getVariable "FO_hits" }, alive (_lane get "u")];
		{ diag_log text format ["[FO] STATE %1 %2", _name, _x]; } forEach (_lane get "states");
		diag_log text format ["[FO] COMMANDS %1 %2", _name, (_lane get "commands") select [0, 14]];
		private _shots = _lane get "shots";
		for "_i" from 0 to (count _shots - 1) step 20 do { diag_log text format ["[FO] SHOTS %1 %2", _name, _shots select [_i, 20]]; };
	} forEach _lanes;
	{ private _lane = _x; { deleteVehicle (_lane get _x) } forEach ["u", "e", "e2", "f"]; { deleteVehicle _x } forEach (_lane get "more"); } forEach _lanes;
	{ deleteVehicle _x } forEach (allUnits select { !isPlayer _x });
	{ if (units _x isEqualTo []) then { deleteGroup _x } } forEach allGroups;
	diag_log text format ["[FO] WAVE %1 done fps=%2", _wave, diag_fps toFixed 1];
	sleep 2;
} forEach _waves;
true
