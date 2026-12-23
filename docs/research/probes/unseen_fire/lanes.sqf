// Fire at an enemy who has gone out of sight. One lane is one scene: a west soldier, his leader, one passive east
// rifleman who is seen, goes out of sight and is then fired at by the lane's command. Everything but the fixture, the
// command and the named intervention only observes.
//
// UF_params: [waves, defaults, settings]. settings: [[global, value], ...] set before the first wave. waves: a list of lists of lanes; the lanes of a wave run together. A lane is a list of
// [key, value] pairs over the defaults below.
//   cmd     none | dsfPos | dsfObj | csfPos | csfObj | sfWatch | sfTarget | doFire | fireAt | force
//           (doSuppressiveFire at the perceived point / at the enemy object, commandSuppressiveFire at the same two,
//           doWatch + suppressFor, doTarget + suppressFor, doFire, fireAtTarget, doWatch + forceWeaponFire when aimed)
//           bCombat's own: burst (bcombat_fnc_suppress for the shipped length, as its callers do) | task (the fire task the
//           danger FSM gives, mode 1) | pass (three rounds from the enemy's eyes fly past 1.2 m to the east, and what
//           follows is bCombat's reaction to them)
//   cls     shooter's class           rng    metres to the enemy, due north
//   screen  what hides him: wall (four-metre concrete, he runs behind it), reeds (hides, stops no bullet; he runs behind
//           it), low (concrete barrier in front of him, he lies down), own (a wall 3 m in front of the shooter), veil
//           (reeds 6 m in front of the shooter), open
//   stale   true: staleAt seconds (10) after he is lost he is moved 40 m away, behind the same screen
//   age     seconds after he was last in view (all rays) at which the command comes; after the move if stale
//   prior   form (no order) | stop (doStop before) | move (under way on a doMove when the command comes)
//   pre     AI features to switch off before the command, or BLUE / GREEN / uBLUE (combat mode of group / soldier)
//   act     what is done ivt s after the command: keep | watchNull | sf0 | stop | follow | move | targetNull | fireNull |
//           redirect (again, 25 m to the west) | watchPos | BLUE | GREEN | uBLUE | <AI feature to switch off> |
//           appear (a second enemy stands up in plain view, 40 degrees to the east) | dsfNull | dsfZero (the same command
//           at objNull / at [0, 0, 0]) | forget (his group forgets the engine's aim object) | commandStop | commandMove | groupWaypoint |
//           pulse (his own combat mode to BLUE and back in one frame) | pulseFollow | pulseStop | pulseMove |
//           hold (his own combat mode BLUE until he no longer holds the command, then back) | holdFollow | holdStop | holdMove
//   then    [seconds after the command, act]: a second intervention
//   back    s after the command at which the leader walks 15 m and the soldier gets doFollow (-1: no doFollow)
//   backMode  follow | lead (the leader walks and the soldier gets no order, to see whose order he is still under)
//   appearAt  s after the command at which the second enemy stands up (-1: never)
//   end     s after the command at which the lane stops
//   retry   times the command is given again when he does not hold it 0.5 s later
//   mag     rounds left in the rifle at the command (-1: as it is)      attack  whether the leader may send him to attack
//   known   false: the enemy is hidden from the start and nobody is told of him       sure    general skill 1, so that
//           return fire does not hang on a roll
//   gap     metres between the reeds and the enemy's line
//   barrier a low barrier 1.3 m in front of the shooter      fixed   the shooter may not walk (PATH off from the start)
UF_params params [["_waves", []], ["_defaults", []], ["_settings", []]];
private _isB = isClass (configFile >> "CfgPatches" >> "bcombat");
if (_isB) then {
	bcombat_allowed_sides = [west, east];
	// As shipped. The test mission's settings file forces riflemen to 0.2 s; run.py leaves that file out.
	bcombat_suppressive_fire_duration = [1.5, 4];
};
{ missionNamespace setVariable _x; diag_log text format ["[UF] setting %1=%2", _x select 0, _x select 1] } forEach _settings;
if (_isB) then { diag_log text format ["[UF] burst lengths rifle, machine gun=%1 allowed sides=%2", bcombat_suppressive_fire_duration, bcombat_allowed_sides] };
UF_t0 = 0;
if (_isB && { fileExists "uf_watch.sqf" }) then { call compile preprocessFileLineNumbers "uf_watch.sqf" };
UF_row = {
	params ["_kind", "_pairs"];
	diag_log text format ["[UF] %1 %2", _kind, (_pairs apply { format ["%1=%2", _x select 0, _x select 1] }) joinString " "];
};
// Distance of a point from the line of a round (its position and direction at the muzzle).
UF_miss = {
	params ["_p", "_v", "_q"];
	if (_q isEqualTo []) exitWith { -1 };
	private _d = _q vectorDiff _p;
	vectorMagnitude (_d vectorDiff (_v vectorMultiply (_d vectorDotProduct _v)))
};
UF_view = {
	params ["_s", "_e"];
	private _from = eyePos _s;
	private _best = 0;
	{ _best = _best max ([_s, "VIEW", _e] checkVisibility [_from, _x]) } forEach [eyePos _e, aimPos _e, (getPosASL _e) vectorAdd [0, 0, 0.4]];
	_best
};
UF_features = ["TARGET", "AUTOTARGET", "MOVE", "PATH", "AUTOCOMBAT", "COVER", "SUPPRESSION", "FIREWEAPON", "CHECKVISIBLE", "FSM"];

UF_make = {
	params ["_i", "_wave", "_spec"];
	private _l = createHashMapFromArray [
		["cmd", "dsfPos"], ["cls", "B_Soldier_F"], ["rng", 150], ["screen", "wall"], ["stale", false], ["staleAt", 10], ["age", 4], ["prior", "form"],
		["pre", []], ["act", "keep"], ["ivt", 4], ["back", 22], ["end", 36], ["mag", -1], ["attack", false], ["barrier", false], ["gap", 3], ["fixed", false], ["appearAt", -1], ["backMode", "follow"], ["retry", 0], ["then", []], ["known", true], ["sure", false]
	];
	{ _l set _x } forEach _defaults;
	{ _l set _x } forEach _spec;
	private _rng = _l get "rng";
	private _o = [500 + 1300 * (_i mod 6) + 110 * (_wave mod 6), 500 + 1300 * floor (_i / 6), 0];
	private _g = createGroup [west, true];
	private _lead = _g createUnit ["B_Soldier_TL_F", _o vectorAdd [0, -6, 0], [], 0, "CAN_COLLIDE"];
	private _s = _g createUnit [_l get "cls", _o, [], 0, "CAN_COLLIDE"];
	_s setPosATL _o;
	_g selectLeader _lead;
	_lead setUnitCombatMode "BLUE";
	_lead disableAI "PATH";
	{ _x allowDamage false; _x allowFleeing 0; _x setDir 0 } forEach [_lead, _s];
	if (_l get "fixed") then { _s disableAI "PATH" };
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	_g enableAttack (_l get "attack");
	private _eg = createGroup [east, true];
	private _e = _eg createUnit ["O_Soldier_F", _o vectorAdd [0, _rng, 0], [], 0, "CAN_COLLIDE"];
	_e setPosATL (_o vectorAdd [0, _rng, 0]);
	_e setDir 180;
	_e allowDamage false;
	_e allowFleeing 0;
	_e setUnitPos (["DOWN", "UP"] select (_l get "known" || { (_l get "screen") != "low" }));
	if (_l get "sure") then { _s setSkill ["general", 1] };
	{ _e disableAI _x } forEach ["PATH", "AUTOCOMBAT", "SUPPRESSION", "COVER"];
	_eg setBehaviour "CARELESS";
	_eg setCombatMode "BLUE";
	private _objs = [];
	switch (_l get "screen") do {
		case "wall": {
			{
				private _w = createVehicle ["Land_CncWall4_F", _o vectorAdd [_x, _rng - 3, 0], [], 0, "CAN_COLLIDE"];
				_w setDir 0;
				_objs pushBack _w;
			} forEach [6, 10, 14, 18, 22, 26];
		};
		case "reeds": {
			for "_x" from 6 to 26 step 1.5 do {
				_objs pushBack createSimpleObject ["a3\plants_f\Bush\b_arundoD2s_F.p3d", AGLToASL (_o vectorAdd [_x, _rng - (_l get "gap"), 0])];
			};
		};
		case "low": {
			private _w = createVehicle ["Land_CncBarrier_F", _o vectorAdd [0, _rng - 1.3, 0], [], 0, "CAN_COLLIDE"];
			_w setDir 0;
			_objs pushBack _w;
		};
	};
	if (!(_l get "known") && { (_l get "screen") in ["wall", "reeds"] }) then { _e setPosATL (_o vectorAdd [15, _rng + 1.5, 0]) };
	if (_l get "barrier") then {
		private _w = createVehicle ["Land_CncBarrier_F", _o vectorAdd [0, 1.3, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 0;
		_objs pushBack _w;
	};
	_l insert [
		["id", format ["w%1l%2", _wave, _i]], ["o", _o], ["g", _g], ["lead", _lead], ["s", _s], ["e", _e], ["objs", _objs], ["e2", objNull],
		["phase", 0], ["tHide", -1], ["tCmd", -1], ["aim", []], ["shots", []], ["strikes", createHashMap], ["sup", []], ["reloads", []],
		["cmdLog", []], ["stLog", []], ["taskLog", []], ["tgtLog", []], ["dstLog", []], ["memLog", []], ["first2", -1], ["maxDisp", 0], ["dispAt", []], ["prone", 0], ["samples", 0]
	];
	_l set ["thenAct", ((_l get "then") param [1, "-"]) + "@" + str ((_l get "then") param [0, -1])];
	// Whether the engine tells a script of an order that the running command hides.
	_g setVariable ["UF_lane", _l];
	_g addEventHandler ["CommandChanged", {
		private _l = (_this select 0) getVariable "UF_lane";
		if ((_l get "tCmd") >= 0) then {
			["event", [["lane", _l get "id"], ["t", (time - (_l get "tCmd")) toFixed 2], ["args", ((str (_this select [1])) splitString " ") joinString "_"], ["soldier", currentCommand (_l get "s")]]] call UF_row;
		};
	}];
	_s setVariable ["UF_lane", _l];
	_e setVariable ["UF_lane", _l];
	_s addEventHandler ["FiredMan", {
		params ["_u", "_weapon", "", "", "", "", "_b"];
		private _l = _u getVariable "UF_lane";
		if (_weapon != primaryWeapon _u || { isNull _b }) exitWith {};
		private _p = getPosASL _b;
		private _v = vectorNormalized (velocity _b);
		private _t = [time - UF_t0 - 1000, time - (_l get "tCmd")] select ((_l get "tCmd") >= 0);
		private _e2 = _l get "e2";
		private _m2 = if (isNull _e2) then { -1 } else { [_p, _v, aimPos _e2] call UF_miss };
		if (_m2 >= 0 && { _m2 < 5 } && { (_l get "first2") < 0 }) then { _l set ["first2", _t] };
		// Bearing and elevation of the round against the commanded point, in degrees.
		private _off = if ((_l get "aim") isEqualTo []) then { [0, 0] } else {
			private _d = (_l get "aim") vectorDiff _p;
			private _az = ((_v select 0) atan2 (_v select 1)) - ((_d select 0) atan2 (_d select 1));
			[((_az + 540) mod 360) - 180, asin (_v select 2) - asin ((vectorNormalized _d) select 2)]
		};
		(_l get "shots") pushBack ([_t, [_p, _v, _l get "aim"] call UF_miss, [_p, _v, aimPos (_l get "e")] call UF_miss, _m2] + _off);
		if ((_l get "tCmd") >= 0) then {
			_b setVariable ["UF_lane", _l get "id"];
			_b addEventHandler ["HitPart", {
				params ["_b", "_hit", "", "_pos"];
				if (_b getVariable ["UF_struck", false]) exitWith {};
				_b setVariable ["UF_struck", true];
				private _id = _b getVariable ["UF_lane", ""];
				private _l = (UF_lanes select { (_x get "id") == _id }) param [0, createHashMap];
				if (_l isEqualTo createHashMap) exitWith {};
				private _d = (getPosASL (_l get "s")) distance _pos;
				private _k = switch (true) do {
					case (_hit isEqualTo (_l get "e")): { "enemy" };
					case (!isNull (_l get "e2") && { _hit isEqualTo (_l get "e2") }): { "second" };
					case (_hit in (_l get "objs")): { if (_d < 10) then { "ownscreen" } else { "screen" } };
					case (_hit isKindOf "CAManBase"): { "man" };
					case (_d < (_l get "rng") - 15): { "short" };
					default { "ground" };
				};
				(_l get "strikes") set [_k, ((_l get "strikes") getOrDefault [_k, 0]) + 1];
			}];
		};
	}];
	_s addEventHandler ["Reloaded", {
		params ["_u"];
		private _l = _u getVariable "UF_lane";
		if ((_l get "tCmd") >= 0) then { (_l get "reloads") pushBack ((time - (_l get "tCmd")) toFixed 1) };
	}];
	_e addEventHandler ["Suppressed", {
		params ["_u", "_distance", "_shooter"];
		private _l = _u getVariable "UF_lane";
		if ((_l get "tCmd") >= 0 && { _shooter == (_l get "s") }) then { (_l get "sup") pushBack [time - (_l get "tCmd"), _distance] };
	}];
	_l
};

UF_lock = {
	params ["_l", "_what"];
	private _s = _l get "s";
	switch (_what) do {
		case "BLUE": { (_l get "g") setCombatMode "BLUE" };
		case "GREEN": { (_l get "g") setCombatMode "GREEN" };
		case "uBLUE": { _s setUnitCombatMode "BLUE" };
		default { _s disableAI _what };
	};
};

UF_command = {
	params ["_l"];
	private _s = _l get "s";
	private _e = _l get "e";
	{ [_l, _x] call UF_lock } forEach (_l get "pre");
	// What the soldier himself believes: his own knowledge of the enemy, never the enemy's position.
	private _tk = _s targetKnowledge _e;
	private _mem = +(_tk select 6);
	private _aim = [_mem select 0, _mem select 1, (getTerrainHeightASL _mem) + 1.0];
	_l set ["aim", _aim];
	_l set ["mem", _mem];
	if ((_l get "mag") >= 0) then { _s setAmmo [primaryWeapon _s, _l get "mag"] };
	["cmd", [["lane", _l get "id"], ["cmd", _l get "cmd"], ["cls", _l get "cls"], ["rng", _l get "rng"], ["screen", _l get "screen"], ["stale", _l get "stale"], ["staleAt", _l get "staleAt"],
		["prior", _l get "prior"], ["pre", (_l get "pre") joinString ","], ["act", _l get "act"], ["t", (time - UF_t0) toFixed 1],
		["hidFor", (time - (_l get "tHide")) toFixed 1], ["seenAge", (time - (_tk select 2)) toFixed 1], ["err", (_tk select 5) toFixed 2],
		["known", [_tk select 0, _tk select 1] joinString "/"], ["memOff", (_e distance2D _mem) toFixed 1], ["memFromStart", (_mem distance2D ((_l get "o") vectorAdd [0, _l get "rng", 0])) toFixed 1],
		["view", ([_s, _e] call UF_view) toFixed 2], ["was", currentCommand _s], ["ammo", _s ammo primaryWeapon _s], ["mags", count magazines _s],
		["speed", (vectorMagnitude velocity _s) toFixed 1], ["fireLine", ([_s, "FIRE", _e] checkVisibility [eyePos _s, _aim]) toFixed 2]]] call UF_row;
	_l set ["pos0", getPosATL _s];
	_l set ["rounds0", (_s ammo primaryWeapon _s)];
	_l set ["tCmd", time];
	switch (_l get "cmd") do {
		case "dsfPos": { _s doSuppressiveFire _aim };
		case "dsfObj": { _s doSuppressiveFire _e };
		case "csfPos": { _s commandSuppressiveFire _aim };
		case "csfObj": { _s commandSuppressiveFire _e };
		case "sfWatch": { _s doWatch (ASLToAGL _aim); _s suppressFor 15 };
		case "sfTarget": { _s doTarget _e; _s suppressFor 15 };
		case "doFire": { _s doFire _e };
		case "fireAt": { _s doWatch (ASLToAGL _aim) };
		case "force": { _s doWatch (ASLToAGL _aim) };
		case "burst": { [_s, _e, bcombat_suppressive_fire_duration select ([currentWeapon _s] call bcombat_fnc_is_mgun)] call bcombat_fnc_suppress };
		case "task": { [_s, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_e, 1]] call bcombat_fnc_task_set };
		case "pass": { { [UF_pass, [_s, _e], _x] call CBA_fnc_waitAndExecute } forEach [0, 0.1, 0.2] };
	};
};

// One round from _e's eyes past _s, 1.2 m to his east at chest height.
UF_pass = {
	params ["_s", "_e"];
	private _from = eyePos _e;
	private _to = (aimPos _s) vectorAdd [1.2, 0, 0];
	private _fly = (_from distance _to) / 800;
	private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	_b setPosASL _from;
	_b setShotParents [_e, _e];
	private _v = ((_to vectorDiff _from) vectorMultiply (1 / _fly)) vectorAdd [0, 0, 4.9 * _fly];
	_b setVectorDirAndUp [vectorNormalized _v, [0, 0, 1]];
	_b setVelocity _v;
};

// The soldier's own combat mode to BLUE and back within one frame, as cover moves already end an engine ATTACK.
UF_pulse = {
	params ["_l"];
	private _s = _l get "s";
	private _mode = unitCombatMode _s;
	private _was = currentCommand _s;
	_s setUnitCombatMode "BLUE";
	private _below = currentCommand _s;
	_s setUnitCombatMode _mode;
	["pulse", [["lane", _l get "id"], ["t", (time - (_l get "tCmd")) toFixed 1], ["mode", _mode], ["was", _was], ["below", _below], ["after", currentCommand _s], ["modeAfter", unitCombatMode _s],
		["assigned", typeOf assignedTarget _s], ["destination", (expectedDestination _s) select 1]]] call UF_row;
};

// The same, but BLUE stays until the command has gone. Ends in UF_step.
UF_holdEnd = {
	params ["_l"];
	private _s = _l get "s";
	private _below = currentCommand _s;
	_s setUnitCombatMode (_l get "holdMode");
	_l set ["holdUntil", -1];
	switch (_l get "holdNext") do {
		case "holdFollow": { _s doFollow (_l get "lead") };
		case "holdStop": { doStop _s };
		case "holdMove": { _s doMove ((getPosATL _s) vectorAdd [12, 0, 0]) };
	};
	["hold", [["lane", _l get "id"], ["t", (time - (_l get "tCmd")) toFixed 2], ["took", (time - (_l get "holdFrom")) toFixed 2], ["frames", diag_frameNo - (_l get "holdFrame")], ["below", _below],
		["after", currentCommand _s], ["modeAfter", unitCombatMode _s], ["assigned", typeOf assignedTarget _s], ["attack", typeOf getAttackTarget _s]]] call UF_row;
};

UF_act = {
	params ["_l", "_what"];
	private _s = _l get "s";
	private _aim = _l get "aim";
	switch (_what) do {
		case "keep": {};
		case "watchNull": { _s doWatch objNull };
		case "watchPos": { _s doWatch (ASLToAGL _aim) };
		case "sf0": { _s suppressFor 0 };
		case "stop": { doStop _s };
		case "follow": { _s doFollow (_l get "lead") };
		case "move": { _s doMove ((getPosATL _s) vectorAdd [12, 0, 0]) };
		case "targetNull": { _s doTarget objNull };
		case "fireNull": { _s doFire objNull };
		case "hold";
		case "holdFollow";
		case "holdStop";
		case "holdMove": {
			_l insert [["holdMode", unitCombatMode _s], ["holdFrom", time], ["holdFrame", diag_frameNo], ["holdUntil", time + 1], ["holdNext", _what]];
			_s setUnitCombatMode "BLUE";
		};
		case "pulse": { [_l] call UF_pulse };
		case "pulseFollow": { [_l] call UF_pulse; _s doFollow (_l get "lead") };
		case "pulseStop": { [_l] call UF_pulse; doStop _s };
		case "pulseMove": { [_l] call UF_pulse; _s doMove ((getPosATL _s) vectorAdd [12, 0, 0]) };
		case "dsfNull": { _s doSuppressiveFire objNull };
		case "dsfZero": { _s doSuppressiveFire [0, 0, 0] };
		case "forget": { (_l get "g") forgetTarget (assignedTarget _s) };
		case "commandStop": { commandStop _s };
		case "commandMove": { _s commandMove ((getPosATL _s) vectorAdd [12, 0, 0]) };
		case "groupWaypoint": { (_l get "lead") enableAI "PATH"; (_l get "g") move ((getPosATL _s) vectorAdd [40, 0, 0]) };
		case "watchStop": { _s doWatch objNull; doStop _s };
		case "watchFollow": { _s doWatch objNull; _s doFollow (_l get "lead") };
		case "redirect": {
			_l set ["aim", _aim vectorAdd [-25, 0, 0]];
			_s doSuppressiveFire (_l get "aim");
		};
		case "appear": {
			private _r = 0.7 * (_l get "rng");
			private _at = (_l get "o") vectorAdd [_r * sin 40, _r * cos 40, 0];
			private _e2 = (createGroup [east, true]) createUnit ["O_Soldier_F", _at, [], 0, "CAN_COLLIDE"];
			_e2 setPosATL _at;
			_e2 setDir 220;
			_e2 allowDamage false;
			_e2 setUnitPos "UP";
			_e2 disableAI "PATH";
			(group _e2) setCombatMode "BLUE";
			_l set ["e2", _e2];
			_s reveal [_e2, 4];
		};
		default { [_l, _what] call UF_lock };
	};
};

// One pass over a lane, about 20 times a second.
UF_step = {
	params ["_l"];
	private _s = _l get "s";
	private _e = _l get "e";
	private _now = time - UF_t0;
	private _phase = _l get "phase";
	private _screen = _l get "screen";
	if (_phase == 0 && { _now >= 8 }) then {
		_l set ["phase", 1];
		switch ([_screen, "never known"] select !(_l get "known")) do {
			case "wall";
			case "reeds": {
				_e enableAI "PATH";
				(group _e) setSpeedMode "FULL";
				_e doMove ((_l get "o") vectorAdd [15, (_l get "rng") + 1.5, 0]);
			};
			case "low": { _e setUnitPos "DOWN" };
			case "own": {
				{
					private _w = createVehicle ["Land_CncWall4_F", (_l get "o") vectorAdd [_x, 3, 0], [], 0, "CAN_COLLIDE"];
					_w setDir 0;
					(_l get "objs") pushBack _w;
				} forEach [-4, 0, 4];
			};
			case "veil": {
				for "_x" from -6 to 6 step 1.5 do {
					(_l get "objs") pushBack createSimpleObject ["a3\plants_f\Bush\b_arundoD2s_F.p3d", AGLToASL ((_l get "o") vectorAdd [_x, 6, 0])];
				};
			};
		};
		if (_l get "prior" == "stop") then { doStop _s };
		if (_screen == "open") then { _l set ["tHide", time] };
	};
	if (_phase == 1) then {
		if ((_l get "tHide") < 0) then {
			if (([_s, _e] call UF_view) < 0.05) then { _l set ["tHide", time] };
			if (_now > 25) then { _l set ["tHide", time]; _l set ["neverHid", true] };
		} else {
			private _hid = time - (_l get "tHide");
			if (_l get "stale" && { !(_l getOrDefault ["moved", false]) } && { _hid >= (_l get "staleAt") }) then {
				_l set ["moved", true];
				_e setPosATL ((getPosATL _e) vectorAdd [0, 40, 0]);
			};
			// A soldier under way when the command comes: a long walk to the east, started a second before it.
			if (_l get "prior" == "move" && { !(_l getOrDefault ["sent", false]) } && { _hid >= (_l get "age") - 1.5 }) then {
				_l set ["sent", true];
				_s doMove ((getPosATL _s) vectorAdd [60, 0, 0]);
			};
			if (_hid >= (_l get "age")) then { _l set ["phase", 2]; [_l] call UF_command };
		};
	};
	private _since = [-1, time - (_l get "tCmd")] select ((_l get "tCmd") >= 0);
	if (_since >= 0 && { (_l getOrDefault ["tries", 0]) < (_l get "retry") } && { _since >= 0.5 * (1 + (_l getOrDefault ["tries", 0])) }) then {
		_l set ["tries", (_l getOrDefault ["tries", 0]) + 1];
		if (currentCommand _s != "Suppress") then {
			["retry", [["lane", _l get "id"], ["t", _since toFixed 1], ["has", currentCommand _s], ["task", if (_isB) then { (_s getVariable ["bcombat_task", []]) param [1, "-"] } else { "-" }]]] call UF_row;
			_s doSuppressiveFire (_l get "aim");
		};
	};
	if (_phase == 2 && { _since >= (_l get "ivt") }) then { _l set ["phase", 3]; [_l, _l get "act"] call UF_act };
	if ((_l get "then") isNotEqualTo [] && { _since >= ((_l get "then") select 0) }) then { private _next = (_l get "then") select 1; _l set ["then", []]; [_l, _next] call UF_act };
	if (_phase == 3 && { (_l get "back") >= 0 } && { _since >= (_l get "back") }) then {
		_l set ["phase", 4];
		private _lead = _l get "lead";
		_l set ["posBack", getPosATL _s];
		_lead enableAI "PATH";
		_lead doMove ((getPosATL _lead) vectorAdd [15, 0, 0]);
		if ((_l get "backMode") == "follow") then { _s doFollow _lead };
	};
	if ((_l get "appearAt") >= 0 && { isNull (_l get "e2") } && { _since >= (_l get "appearAt") }) then { _l set ["t2", _since]; [_l, "appear"] call UF_act };
	if (_since >= 2 * count (_l get "dispAt")) then { (_l get "dispAt") pushBack (((getPosATL _s) distance2D (_l get "pos0")) toFixed 0) };
	if (_since >= 0 && { _since < (_l get "ivt") } && { (_l get "cmd") in ["force", "fireAt"] } && { time >= (_l getOrDefault ["nextForce", 0]) }) then {
		private _to = vectorNormalized ((_l get "aim") vectorDiff (eyePos _s));
		if (((_s weaponDirection currentWeapon _s) vectorDotProduct _to) > cos 1) then {
			_l set ["nextForce", time + 0.4];
			if (_l get "cmd" == "force") then { _s forceWeaponFire [currentMuzzle _s, currentWeaponMode _s] } else { _s fireAtTarget [_e, currentMuzzle _s] };
		};
	};
	if ((_l getOrDefault ["holdUntil", -1]) > 0 && { currentCommand _s != "Suppress" || { time > (_l get "holdUntil") } }) then { [_l] call UF_holdEnd };
	if (time < (_l getOrDefault ["nextSample", 0])) exitWith {};
	_l set ["nextSample", time + 0.25];
	private _t = ([_now - 1000, _since] select (_since >= 0)) toFixed 1;
	{
		_x params ["_key", "_val"];
		private _log = _l get _key;
		if (_log isEqualTo [] || { ((_log select (count _log - 1)) select 1) != _val }) then { _log pushBack [_t, _val] };
	} forEach [
		["tgtLog", ([getAttackTarget _s, assignedTarget _s] apply { if (isNull _x) then { "-" } else { if (_x == _e) then { "enemy" } else { if (_x == (_l get "e2")) then { "second" } else { typeOf _x } } } }) joinString "/"],
		["dstLog", ((expectedDestination _s) select 1) + "@" + str round (((expectedDestination _s) select 0) distance2D (_l get "o"))],
		["cmdLog", [currentCommand _s, "-"] select (currentCommand _s == "")], ["stLog", (stance _s) select [0, 2]],
		["taskLog", if (_isB) then { private _n = ((_s getVariable ["bcombat_task", []]) param [1, ""]) select [12]; [_n, "-"] select (_n == "") } else { "-" }]
	];
	if (_since >= 0) then {
		_l set ["maxDisp", (_l get "maxDisp") max ((getPosATL _s) distance2D (_l get "pos0"))];
		if (_since <= 15) then {
			_l set ["samples", (_l get "samples") + 1];
			if (stance _s == "PRONE") then { _l set ["prone", (_l get "prone") + 1] };
			if (_isB) then { _l set ["lvMax", (_l getOrDefault ["lvMax", 0]) max (_e getVariable ["bcombat_suppression_level", 0])] };
			_l set ["gsMax", (_l getOrDefault ["gsMax", 0]) max getSuppression _e];
		};
		if (_since >= 5 * count (_l get "memLog")) then {
			private _tk = _s targetKnowledge _e;
			(_l get "memLog") pushBack format ["%1:%2:%3", _since toFixed 0, ((_tk select 6) distance2D _e) toFixed 1, (time - (_tk select 2)) toFixed 0];
		};
	};
};

UF_emit = {
	params ["_l", "_fps", "_ratio"];
	private _s = _l get "s";
	private _join = { (_this apply { (_x select 0) + ":" + (_x select 1) }) joinString ";" };
	private _shots = _l get "shots";
	["lane", [["lane", _l get "id"], ["cmd", _l get "cmd"], ["cls", _l get "cls"], ["rng", _l get "rng"], ["screen", _l get "screen"], ["known", _l get "known"], ["age", _l get "age"], ["who", netId _s], ["stale", _l get "stale"], ["staleAt", _l get "staleAt"],
		["prior", _l get "prior"], ["pre", (_l get "pre") joinString ","], ["act", _l get "act"], ["then", _l get "thenAct"], ["ivt", _l get "ivt"], ["back", _l get "back"], ["end", _l get "end"], ["barrier", _l get "barrier"], ["gap", _l get "gap"], ["attack", _l get "attack"],
		["neverHid", _l getOrDefault ["neverHid", false]], ["shots", { (_x select 0) >= 0 } count _shots],
		["strikes", ((keys (_l get "strikes")) apply { format ["%1:%2", _x, (_l get "strikes") get _x] }) joinString ";"],
		["sup", count (_l get "sup")], ["lvMax", _l getOrDefault ["lvMax", -1]], ["gsMax", (_l getOrDefault ["gsMax", -1]) toFixed 2],
		["reloads", (_l get "reloads") joinString ";"], ["first2", (_l get "first2") toFixed 1], ["maxDisp", (_l get "maxDisp") toFixed 1],
		["endDisp", ((getPosATL _s) distance2D (_l get "pos0")) toFixed 1], ["backDisp", ((getPosATL _s) distance2D (_l getOrDefault ["posBack", getPosATL _s])) toFixed 1],
		["slot", (_s distance2D (formationPosition _s)) toFixed 1], ["prone", ((_l get "prone") / ((_l get "samples") max 1)) toFixed 2],
		["ammoEnd", _s ammo primaryWeapon _s], ["magsEnd", count magazines _s], ["off", (UF_features select { !(_s checkAIFeature _x) }) joinString ","],
		["mode", combatMode _s], ["unitPos", unitPos _s], ["fps", round _fps], ["ratio", _ratio toFixed 2]]] call UF_row;
	["log", [["lane", _l get "id"], ["cmds", (_l get "cmdLog") call _join], ["stance", (_l get "stLog") call _join], ["mem", (_l get "memLog") joinString ";"],
		["tgt", (_l get "tgtLog") call _join], ["dst", (((_l get "dstLog") call _join) splitString " ") joinString "_"]]] call UF_row;
	["walk", [["lane", _l get "id"], ["disp", (_l get "dispAt") joinString ";"]]] call UF_row;
	if (_isB) then { ["tasks", [["lane", _l get "id"], ["tasks", (_l get "taskLog") call _join]]] call UF_row };
	for "_k" from 0 to (count _shots - 1) step 30 do {
		["shots", [["lane", _l get "id"], ["s", ((_shots select [_k, 30]) apply { format ["%1:%2:%3:%4:%5", (_x select 0) toFixed 1, (_x select 1) toFixed 1, (_x select 2) toFixed 1, (_x select 4) toFixed 1, (_x select 5) toFixed 1] }) joinString ";"]]] call UF_row;
	};
	if ((_l get "sup") isNotEqualTo []) then {
		["sup", [["lane", _l get "id"], ["s", (((_l get "sup") select [0, 60]) apply { format ["%1:%2", (_x select 0) toFixed 1, (_x select 1) toFixed 1] }) joinString ";"]]] call UF_row;
	};
};

{
	private _wave = _forEachIndex;
	UF_lanes = [];
	{ UF_lanes pushBack ([_forEachIndex, _wave, _x] call UF_make) } forEach _x;
	sleep 2;
	UF_t0 = time;
	{ if (_x get "known") then { (_x get "s") reveal [_x get "e", 4]; (_x get "lead") reveal [_x get "e", 4] } } forEach UF_lanes;
	private _fpsMin = 1000;
	private _ratioMin = 10;
	private _lastT = time;
	private _lastR = diag_tickTime;
	while { (UF_lanes findIf { (_x get "tCmd") < 0 || { time - (_x get "tCmd") < (_x get "end") } }) >= 0 && { time - UF_t0 < 110 } } do {
		{ if ((_x get "tCmd") < 0 || { time - (_x get "tCmd") < (_x get "end") }) then { [_x] call UF_step } } forEach UF_lanes;
		sleep 0.03;
		if (time - _lastT > 1) then {
			_fpsMin = _fpsMin min diag_fps;
			_ratioMin = _ratioMin min ((time - _lastT) / ((diag_tickTime - _lastR) max 0.001));
			_lastT = time;
			_lastR = diag_tickTime;
		};
	};
	{ [_x, _fpsMin, _ratioMin] call UF_emit } forEach UF_lanes;
	{
		private _l = _x;
		{ deleteVehicle _x } forEach ((_l get "objs") + [_l get "s", _l get "lead", _l get "e", _l get "e2"]);
	} forEach UF_lanes;
	UF_lanes = [];
	sleep 1;
} forEach _waves;
true
