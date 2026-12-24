// Out again after a time behind cover: how soon does he fire, and at what, once his own sighting has aged?
// One rifleman a lane at the end of a wall (or SC_kind), an enemy SC_range metres beyond it who stands and cannot be hurt.
// The soldier begins at the place he will come out to, finds the enemy himself and fires two rounds. The tool then steps
// him behind the wall, to one of SC_anchors = [metres inside the edge, metres from the face, metres past the edge that he comes
// out to (default SC_out)], with the open side on his
// right or, for SC_mirrors -1, on his left. After the cell's time there he comes
// out for SC_window seconds and goes back:
//   method "lean"  the lean towards the open side; "step" the tool's step to the place he began at
//   aid    "none"     nothing more
//          "target"   doTarget at the enemy with the order to come out
//          "watch"    doWatch at the enemy with it
//          "reveal"   reveal [enemy, 4] in every half second in which his own eye has a clear line to the enemy
//          "told"     reveal [enemy, 4] every second from the start: the mission tells him
//          "suppress" doSuppressiveFire at the enemy with the order to come out
//          "forget"   forgetTarget when he has gone behind the wall
//   enemy  "quiet" does nothing; "firing" fights back (the soldier cannot be hurt either, his hits are counted)
// Records:
//   X <n> kind stance method aid hidden-s enemy rep inside-m from-the-face-m mirror out-m | s until his second round | the step in: s, error m | at the order to
//     come out: age of his sighting s, error of the place he believes m, is the enemy his target, knowsAbout, his order | s until out
//     (lean settled or step arrived) | back: s until at rest behind the wall, error m | hits he took | most he knows of
//     another lane's enemy | what went wrong or ok
//   R <n> rounds: t from the order to go behind the wall, 1 if it struck the enemy
//   E <n> what the enemy could hit: t, cells of 63, of them head
//   M <n> marks: t of hidden, of the order out, of out reached, of the order back, of back
//   W <n> with SC_trace, five times a second from the order to come out: t from that order, how freely his eye sees the enemy's
//         middle (0 to 1), how freely a point half a metre along the barrel from his right hand does, age of his sighting, degrees between
//         barrel and enemy, how far his eye is past the edge, his animation's number, degrees between the way his eyes look and the enemy, how
//         freely his eye sees the enemy's eye, how far his head bone and his place are past the edge
//   S <n> a second after he is out: how far his place and his eye have gone towards the open side, and where his place and
//         his eye then are from the edge (past it is positive)
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_reps") then { SC_reps = 3; };
if (isNil "SC_kind") then { SC_kind = "wall"; };
if (isNil "SC_range") then { SC_range = 40; };
if (isNil "SC_hides") then { SC_hides = [1, 4, 10, 25]; };
if (isNil "SC_methods") then { SC_methods = ["lean", "step"]; };
if (isNil "SC_aids") then { SC_aids = ["none", "target", "watch", "reveal", "told", "suppress", "forget"]; };
if (isNil "SC_stances") then { SC_stances = ["kneel"]; };
if (isNil "SC_enemies") then { SC_enemies = ["quiet", "firing"]; };
if (isNil "SC_anchor") then { SC_anchor = [0.33, 0.8]; };
if (isNil "SC_out") then { SC_out = 0.3; };
if (isNil "SC_window") then { SC_window = 7; };
if (isNil "SC_mode") then { SC_mode = "RED"; };
// His squad: "solo" alone, "soloNoAttack" alone in a squad that may not attack (enableAttack false), "led" under a leader
// who stands 25 m behind and takes no part, "ledNoAttack" both.
if (isNil "SC_squad") then { SC_squad = "soloNoAttack"; };
if (isNil "SC_perWave") then { SC_perWave = 48; };
if (isNil "SC_anchors") then { SC_anchors = [SC_anchor]; };
if (isNil "SC_mirrors") then { SC_mirrors = [1]; };
if (isNil "SC_trace_on") then { SC_trace_on = false; };
private _cells = [];
{
	private _stance = _x;
	{
		private _method = _x;
		{
			private _aid = _x;
			{
				private _hide = _x;
				{
					private _enemy = _x;
					{
						private _anchor = _x;
						{ private _mirror = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _method, _aid, _hide, _enemy, _r, _anchor, _mirror]; }; } forEach SC_mirrors;
					} forEach SC_anchors;
				} forEach SC_enemies;
			} forEach SC_hides;
		} forEach SC_aids;
	} forEach SC_methods;
} forEach SC_stances;
_cells = _cells select { ((_x select 5) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL resight cells=%1 reps=%2 kind=%3 range=%4 anchor=%5 out=%6 window=%7 mode=%8", count _cells, SC_reps, SC_kind, SC_range, SC_anchor, SC_out, SC_window, [SC_mode, SC_squad]] call SC_log;
SC_enemiesAll = [];

SC_fired = {
	params ["_u"];
	private _rec = _u getVariable "SC_rec";
	if (isNil "_rec") exitWith {};
	private _shot = [time, 0];
	(_rec get "shots") pushBack _shot;
	_u setAmmo [_this select 1, 30];
	private _round = _this select 6;
	if (!isNull _round) then { _round setVariable ["SC_shot", _shot]; };
};
SC_struck = {
	params ["_target", "_shooter", "_round"];
	private _shot = _round getVariable "SC_shot";
	if (!isNil "_shot") then { _shot set [1, 1]; };
};

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance", "_method", "_aid", "_hide", "_enemy", "_rep", "_anchor", "_mirror"];
	private _lane = [SC_kind, _at, _mirror] call SCL_build;
	[_lane, SC_range] call SCL_screen;
	SC_things append (_lane get "things");
	private _out = [_lane, _anchor param [2, SC_out], -(_anchor select 1)] call SCL_at;
	private _u = [ASLToATL _out, 0, _stance, SC_mode] call SC_soldier;
	if (SC_squad in ["led", "ledNoAttack"]) then {
		private _lead = [ASLToATL ([_lane, -3, -25] call SCL_at), 0, "kneel", SC_mode] call SC_soldier;
		{ _lead disableAI _x; } forEach ["PATH", "TARGET", "AUTOTARGET"];
		[_u] joinSilent (group _lead);
		(group _lead) selectLeader _lead;
		doStop _u;
		SC_units pushBack _lead;
	};
	if (SC_squad in ["soloNoAttack", "ledNoAttack"]) then { (group _u) enableAttack false; };
	private _where = [_lane, "N", SC_range] call SCL_threat;
	private _e = [east, ASLToATL _where] call BCT_spawnUnit;
	_e setPosASL _where;
	_e setDir (_e getDir _u);
	_e allowDamage false;
	_e setUnitPos "UP";
	_e allowFleeing 0;
	if (_enemy == "quiet") then {
		{ _e disableAI _x; } forEach ["MOVE", "TARGET", "AUTOTARGET", "FSM", "PATH", "COVER", "SUPPRESSION"];
		(group _e) setCombatMode "BLUE";
	} else {
		_e disableAI "PATH";
		(group _e) setBehaviourStrong "COMBAT";
		(group _e) setCombatMode "RED";
		_u allowDamage false;
		_e addEventHandler ["Fired", { (_this select 0) setAmmo [_this select 1, 30]; }];
	};
	SC_units append [_u, _e];
	SC_enemiesAll pushBack _e;
	private _rec = createHashMapFromArray [["u", _u], ["e", _e], ["n", _n], ["cell", _cell], ["phase", 0], ["born", time], ["shots", []], ["lane", _lane],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["out", _out], ["anchor", [_lane, -(_anchor select 0), -(_anchor select 1)] call SCL_at],
		["side", ["L", "R"] select (_mirror > 0)],
		["seen", []], ["marks", [-1, -1, -1, -1, -1]], ["taken", 0], ["sample", 0], ["told", 0], ["why", "ok"]];
	_u setVariable ["SC_rec", _rec];
	_u addEventHandler ["Fired", { _this call SC_fired }];
	_e addEventHandler ["HitPart", { (_this select 0) call SC_struck }];
	_u addEventHandler ["HitPart", { private _r = ((_this select 0) select 0) getVariable "SC_rec"; if (!isNil "_r") then { _r set ["taken", (_r get "taken") + 1]; }; }];
	_rec
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	private _e = _rec get "e";
	(_rec get "cell") params ["_stance", "_method", "_aid", "_hide"];
	private _marks = _rec get "marks";
	private _phase = _rec get "phase";
	if (_aid == "told" && { time - (_rec get "told") > 1 }) then { _u reveal [_e, 4]; _rec set ["told", time]; };
	// What the enemy could hit of him, every 0.4 s from the order to go behind the wall.
	if (_phase >= 1 && { time - (_rec get "sample") >= 0.4 }) then {
		_rec set ["sample", time];
		([_u, eyePos _e, _e] call SCO_cells) params ["_cells", "_head"];
		(_rec get "seen") pushBack (format ["%1,%2,%3", (time - (_rec get "t0")) toFixed 2, _cells, _head]);
	};
	switch (_phase) do {
		// He finds the enemy himself and fires two rounds from the stop of his stance.
		case 0: {
			if (count (_rec get "shots") < 2 || { toLowerANSI (animationState _u) != (_rec get "stop") }) exitWith {
				if (time - (_rec get "born") > 40) then { _rec set ["done", true]; _rec set ["why", format ["never fired two rounds: %1 rounds, knows %2, in %3", count (_rec get "shots"), _u knowsAbout _e, animationState _u]]; };
			};
			_rec set ["acquired", time - (_rec get "born")];
			_rec set ["t0", time];
			_rec set ["step", [_u, _rec get "anchor", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start];
			_rec set ["phase", 1];
		};
		case 1: {
			private _step = _rec get "step";
			if ((_step get "result") == "") exitWith {};
			if ((_step get "result") != "arrived") exitWith { _rec set ["done", true]; _rec set ["why", "the step in: " + (_step get "result")]; };
			_rec set ["stepIn", [time - (_rec get "t0"), (getPosASL _u) distance2D (_rec get "anchor")]];
			_marks set [0, time - (_rec get "t0")];
			if (_aid == "forget") then { _u forgetTarget _e; };
			_rec set ["hiddenAt", time];
			_rec set ["phase", 2];
		};
		// Behind the wall for the cell's time, then out.
		case 2: {
			if (time - (_rec get "hiddenAt") < _hide) exitWith {};
			if (toLowerANSI (animationState _u) != (_rec get "stop")) exitWith {
				if (time - (_rec get "hiddenAt") > _hide + 8) then { _rec set ["done", true]; _rec set ["why", "not in his stop behind the wall: " + animationState _u]; };
			};
			private _know = _u targetKnowledge _e;
			_rec set ["know", [time - (_know select 2), if ((_know select 6) isEqualTo [0, 0, 0]) then { -1 } else { (_know select 6) distance2D (getPosASL _e) }, assignedTarget _u == _e, _u knowsAbout _e, currentCommand _u]];
			_marks set [1, time - (_rec get "t0")];
			_rec set ["outAt", time];
			_rec set ["outFrom", [getPosASL _u, eyePos _u]];
			switch (_aid) do {
				case "target": { _u doTarget _e; };
				case "watch": { _u doWatch _e; };
				case "suppress": { _u doSuppressiveFire _e; };
			};
			if (_method == "lean") then {
				if !([_u, _rec get "side"] call SCT_lean_in) then { _rec set ["why", "no lean: " + ([_u] call SCT_locked)]; };
			} else {
				_rec set ["step", [_u, _rec get "out", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start];
			};
			_rec set ["phase", 3];
		};
		case 3: {
			if (SC_trace_on && { time - (_rec getOrDefault ["traced", 0]) >= 0.2 }) then {
				_rec set ["traced", time];
				private _hand = (_u modelToWorldVisualWorld (_u selectionPosition "righthand")) vectorAdd ((_u weaponDirection (currentWeapon _u)) vectorMultiply 0.5);
				(_rec getOrDefaultCall ["watch", { [] }, true]) pushBack (format ["%1,%2,%3,%4,%5,%6,%7,%8,%9,%10,%11", (time - (_rec get "outAt")) toFixed 2, ([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) toFixed 2,
					([_u, "FIRE", _e] checkVisibility [_hand, aimPos _e]) toFixed 2, (time - ((_u targetKnowledge _e) select 2)) toFixed 1,
					(acos (((_u weaponDirection (currentWeapon _u)) vectorDotProduct (vectorNormalized ((aimPos _e) vectorDiff _hand))) min 1 max -1)) toFixed 1,
					([_rec get "lane", eyePos _u] call SCL_rel) select 0 toFixed 2, SC_names getOrDefaultCall [toLowerANSI (animationState _u), { count SC_names }, true],
					(acos (((eyeDirection _u) vectorDotProduct (vectorNormalized ((aimPos _e) vectorDiff (eyePos _u)))) min 1 max -1)) toFixed 1, ([_u, "VIEW", _e] checkVisibility [eyePos _u, eyePos _e]) toFixed 2,
					(([_rec get "lane", _u modelToWorldVisualWorld (_u selectionPosition "head")] call SCL_rel) select 0) toFixed 2, (([_rec get "lane", getPosASL _u] call SCL_rel) select 0) toFixed 2]);
			};
			if ((_marks select 2) < 0) then {
				private _reached = if (_method == "lean") then { toLowerANSI (animationState _u) == (((SCT_leans get _stance) get (_rec get "side")) select 1) } else { ((_rec get "step") get "result") != "" };
				if (_reached) then { _marks set [2, time - (_rec get "t0")]; };
			};
			// Where the turn has taken him, a second after he is out: his place and his eye, in metres towards the open side.
			if ((_marks select 2) >= 0 && { isNil { _rec get "shift" } } && { time - (_rec get "t0") - (_marks select 2) > 1 }) then {
				(_rec get "outFrom") params ["_p0", "_e0"];
				private _m = (_rec get "lane") get "m";
				_rec set ["shift", [(((getPosASL _u) select 0) - (_p0 select 0)) * _m, (((eyePos _u) select 0) - (_e0 select 0)) * _m, ([_rec get "lane", getPosASL _u] call SCL_rel) select 0,
					(((eyePos _u) select 0) - (((_rec get "lane") get "o") select 0)) * _m]];
			};
			if (_aid == "reveal" && { time - (_rec get "told") > 0.5 } && { ([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) > 0.5 }) then { _u reveal [_e, 4]; _rec set ["told", time]; };
			if (time - (_rec get "outAt") < SC_window) exitWith {};
			if (_method == "step" && { ((_rec get "step") get "result") == "" }) exitWith {};
			_marks set [3, time - (_rec get "t0")];
			_rec set ["backAt", time];
			if (_aid in ["target", "watch"]) then { _u doWatch objNull; };
			if (_method == "lean") then { [_u, "action"] call SCT_lean_out; _rec set ["phase", 4]; } else {
				_rec set ["step", [_u, _rec get "anchor", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start];
				_rec set ["phase", 5];
			};
		};
		// The lean is left, and from the stop the tool brings him back to where he hid.
		case 4: {
			if (toLowerANSI (animationState _u) != (_rec get "stop")) exitWith {
				if (time - (_rec get "backAt") > 5) then { _rec set ["done", true]; _rec set ["why", "never out of the lean: " + animationState _u]; };
			};
			_rec set ["step", [_u, _rec get "anchor", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start];
			_rec set ["phase", 5];
		};
		case 5: {
			private _step = _rec get "step";
			if ((_step get "result") == "") exitWith {};
			_marks set [4, time - (_rec get "t0")];
			_rec set ["back", [time - (_rec get "backAt"), (getPosASL _u) distance2D (_rec get "anchor"), _step get "result"]];
			_rec set ["phase", 6];
			_rec set ["restAt", time];
		};
		case 6: { if (time - (_rec get "restAt") > 3) then { _rec set ["done", true]; }; };
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	private _e = _rec get "e";
	(_rec get "cell") params ["_stance", "_method", "_aid", "_hide", "_enemy", "_rep", "_anchor", "_mirror"];
	private _cross = 0;
	{ if (_x != _e) then { _cross = _cross max (_u knowsAbout _x); }; } forEach SC_enemiesAll;
	if (isNil { _rec get "t0" }) exitWith { ["NOT %1 %2 %3 %4 %5 %6 %7 %8 | %9", _rec get "n", SC_kind, _stance, _method, _aid, _hide, _enemy, _rep, _rec get "why"] call SC_log; };
	private _why = _rec get "why";
	if (_why == "ok" && { !(_rec get "done") }) then { _why = "unfinished in phase " + str (_rec get "phase"); };
	["X %1 %2 %3 %4 %5 %6 %7 %8 %17 %18 %19 | %9 | %10 | %11 | %12 | %13 | %14 | %15 | %16", _rec get "n", SC_kind, _stance, _method, _aid, _hide, _enemy, _rep, (_rec get "acquired") toFixed 1,
		(_rec getOrDefault ["stepIn", [-1, -1]]) apply { _x toFixed 2 }, (_rec getOrDefault ["know", [-1, -1, false, -1, "-"]]) apply { if (_x isEqualType 0) then { _x toFixed 2 } else { _x } },
		(((_rec get "marks") select 2) - ((_rec get "marks") select 1)) toFixed 2, (_rec getOrDefault ["back", [-1, -1, "-"]]) apply { if (_x isEqualType 0) then { _x toFixed 2 } else { _x } },
		_rec get "taken", _cross toFixed 2, _why, _anchor select 0, _anchor select 1, str _mirror + " " + str (_anchor param [2, SC_out])] call SC_log;
	["S %1 %2", _rec get "n", ((_rec getOrDefault ["shift", [-9, -9, -9, -9]]) apply { _x toFixed 3 }) joinString ","] call SC_log;
	private _t0 = _rec get "t0";
	[format ["R %1", _rec get "n"], (_rec get "shots") apply { format ["%1,%2", ((_x select 0) - _t0) toFixed 2, _x select 1] }] call SC_rows;
	[format ["E %1", _rec get "n"], _rec get "seen"] call SC_rows;
	if (SC_trace_on) then { [format ["W %1", _rec get "n"], _rec getOrDefault ["watch", []], 10] call SC_rows; };
	["M %1 %2", _rec get "n", ((_rec get "marks") apply { _x toFixed 2 }) joinString ","] call SC_log;
};

// 300 m between lanes and walls round each: a soldier is to fight his own enemy and no other lane's.
[_cells, SC_perWave, 300, 24, _make, _tick, _report, 60 + (selectMax SC_hides) + SC_window, [400, 400, 0]] call SC_waves;
if (SC_trace_on) then { call SC_logNames; };
true
