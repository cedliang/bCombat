// The same corner fought three ways. One rifleman a lane, kneeling where the anchor will be, and an enemy SC_range metres
// off who stands and cannot be hurt. The soldier watches him for three seconds without leave to fire. Then, in one frame,
// the cover appears between them, he is given leave to fire (combat mode YELLOW, Arma's own default), and the arm begins:
//   "plain"  nothing more: Arma alone
//   "mod"    bCombat holds the spot as its own cover (the hold is set up as its lean tests set it up); with SC_lean its
//            lean setting is on. Only in a run with bCombat loaded, which is made to act with no player near.
//   "lean"   the prototype's routine, a turn by the lean every SC_rest seconds
//   "step"   the same by a step out
//   "auto"   by whichever of the two the routine's own figures prefer at that corner
//            each may carry "+switch" (the tool stops a stride with switchMove) and one of the ways of keeping him at the corner
//            in RED, "+yellow", "+pulse" ... (corner.sqf, SCR_keep_begin), and "+hush" (he holds his fire while hidden)
// kind "corner", "wall"; "crate" the corner with a container where he would come out; "crateE" the same container with the enemy
// on its other side; "jog" the step in a wall. His squad SC_squad is "solo" or "led" (a leader 25 m behind who takes no part).
// know "seen" he knows what he saw; "told" the mission also tells him every three seconds where the enemy is; "reported" the cover
// stands from the start and he has never seen the enemy: his leader sees him from the open side, does not fire, and Arma passes the
// place on.
// enemy "quiet" does nothing; "firing" fights back, and the soldier cannot be hurt either: his hits are counted.
// Records:
//   A <n> kind mirror stance arm enemy know rep | the corner offered: kind, side, m to its anchor, or what is missing | turns begun, done
//     | rounds, hits, s to the first round, s to the first hit | hits taken | where he ends: m from the anchor, his order, anim
//     | how the routine ended | most he knows of another lane's enemy | s until his order was another than STOP, s he stood more than
//     1.5 m from the anchor, farthest from it, how often the routine had to act to keep him | 8 s after the routine or the lane
//     ended: m from the anchor, his order, his own combat mode
//   Y <n> the routine's turns: method, s from the start of the routine, s until out, s until the first round, rounds, s until the word back,
//     why it came, s from it until at the anchor, m from it, degrees off his facing
//   R <n> rounds: t from the frame the cover appeared, 1 if it struck the enemy
//   E <n> what the enemy could hit: t, cells of 63, of them head, m he stood from the anchor
//   U <n> the routine's funnel: t, what
//   I <n> in "reported": his own sight time of the enemy when the arm began (below 0: never), and at the end
//   K <n> grenades: t, "threw <magazine>" (bCombat's task at that moment, where he stood) or what burst near him, how much of him it would have taken
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_reps") then { SC_reps = 3; };
if (isNil "SC_kinds") then { SC_kinds = ["corner", "wall"]; };
if (isNil "SC_mirrors") then { SC_mirrors = [1, -1]; };
if (isNil "SC_range") then { SC_range = 40; };
if (isNil "SC_stances") then { SC_stances = ["kneel"]; };
if (isNil "SC_enemies") then { SC_enemies = ["quiet", "firing"]; };
if (isNil "SC_knows") then { SC_knows = ["seen", "told"]; };
if (isNil "SC_arms") then { SC_arms = if (SC_mod) then { ["mod"] } else { ["plain", "lean", "step"] }; };
if (isNil "SC_lean") then { SC_lean = false; };
if (isNil "SC_time") then { SC_time = 60; };
if (isNil "SC_rest") then { SC_rest = 4; };
if (isNil "SC_window") then { SC_window = 5; };
if (isNil "SC_mode") then { SC_mode = "YELLOW"; };
if (isNil "SC_perWave") then { SC_perWave = 48; };
if (isNil "SC_squad") then { SC_squad = "solo"; };
// Where he stands and where his enemy is, by kind, in the lane's frame. Behind the crate the place is the one the recogniser gives.
SC_places = createHashMapFromArray [["crateE", [-1.09, -2.26, "E"]], ["jog", [0.6, -0.3, "W"]]];
if (SC_mod) then {
	// bCombat stands down far from every player. Here there is none.
	bcombat_degradation_distance = -1;
	bcombat_player_positions_until = -1;
	bcombat_allow_lean = SC_lean;
	if (!isNil "SC_grenades") then { bcombat_allow_grenades = SC_grenades; };
};
private _cells = [];
{
	private _kind = _x;
	{
		private _mirror = _x;
		{
			private _stance = _x;
			{
				private _arm = _x;
				{
					private _enemy = _x;
					{ private _know = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_kind, _mirror, _stance, _arm, _enemy, _know, _r]; }; } forEach SC_knows;
				} forEach SC_enemies;
			} forEach SC_arms;
		} forEach SC_stances;
	} forEach SC_mirrors;
} forEach SC_kinds;
_cells = _cells select { ((_x select 6) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL arms cells=%1 reps=%2 range=%3 time=%4 rest=%5 window=%6 mode=%7 mod=%8 lean=%9 spots=%10 standoff=%11 squad=%12", count _cells, SC_reps, SC_range, SC_time, SC_rest, SC_window, SC_mode,
	SC_mod, SC_lean, toArray SCC_spots, SCC_standoffs, SC_squad] call SC_log;
SC_enemiesAll = [];

SC_fired = {
	params ["_u"];
	private _rec = _u getVariable "SC_rec";
	if (isNil "_rec") exitWith {};
	// A grenade is no round. What he threw, and what burst near him, has rows of its own.
	if ((_this select 1) == "Throw") exitWith {
		// With bCombat: whether the throw is a task of its own, how he stands to his place and which way he looks.
		private _task = (_u getVariable ["bcombat_task", []]) param [1, "no task"];
		(_rec get "bangs") pushBack [time, format ["threw %1 (%2; %3 m off; %4 deg off the enemy)", _this select 5, _task, (_u distance2D (_rec get "anchor")) toFixed 1, round abs ([getDir _u, _u getDir (_rec get "e")] call SCT_angle)], 0];
	};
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
	_cell params ["_kind", "_mirror", "_stance", "_arm", "_enemy", "_know", "_rep"];
	// The lane's frame without its things: they come when he has seen the enemy.
	private _lane = ["open", _at, _mirror] call SCL_build;
	_lane set ["kind", _kind];
	(SC_places getOrDefault [_kind, [-(([_stance, _mirror] call SCC_spot) select 0), -(SCC_standoffs select 0), "N"]]) params ["_ax", "_ay", "_side"];
	[_lane, SC_range, _side] call SCL_screen;
	SC_things append (_lane get "things");
	private _anchor = [_lane, _ax, _ay] call SCL_at;
	private _where = [_lane, _side, SC_range] call SCL_threat;
	private _u = [ASLToATL _anchor, _anchor getDir _where, _stance, "BLUE"] call SC_soldier;
	if (SC_squad == "led" || { _know == "reported" }) then {
		private _lead = [ASLToATL ([_lane, [-3, 7] select (_know == "reported"), [-12, -4] select (_know == "reported")] call SCL_at), 0, "kneel", "BLUE"] call SC_soldier;
		if (_know == "reported") then { _lead disableAI "PATH"; _lead setUnitCombatMode "BLUE"; _lead allowDamage false; } else { { _lead disableAI _x; } forEach ["PATH", "TARGET", "AUTOTARGET"]; };
		[_u] joinSilent (group _lead);
		(group _lead) selectLeader _lead;
		doStop _u;
		SC_units pushBack _lead;
	};
	if (SC_mod) then {
		_u setUnitPos "AUTO";
		_u setUnitPosWeak (["Middle", "Up"] select (_stance == "stand"));
		_u setVariable ["bcombat_stance", ["Middle", "Up"] select (_stance == "stand")];
		[group _u] call bcombat_fnc_group_halt_state;
	};
	private _e = [east, ASLToATL _where] call BCT_spawnUnit;
	_e setPosASL _where;
	_e setDir (_e getDir _u);
	_e allowDamage false;
	_e setUnitPos "UP";
	_e allowFleeing 0;
	_e disableAI "PATH";
	(group _e) setBehaviourStrong "COMBAT";
	(group _e) setCombatMode "BLUE";
	// Nobody can die in a lane: what would have hurt him is counted.
	_u allowDamage false;
	_u addEventHandler ["Explosion", {
		params ["_who", "_damage", "_source"];
		private _r = _who getVariable "SC_rec";
		if (!isNil "_r") then { (_r get "bangs") pushBack [time, "burst of " + (["another", "his own"] select (_source == _who || { isNull _source })), _damage]; };
	}];
	if (_enemy == "quiet") then { { _e disableAI _x; } forEach ["MOVE", "TARGET", "AUTOTARGET", "FSM", "COVER", "SUPPRESSION"]; } else {
		_e addEventHandler ["Fired", { (_this select 0) setAmmo [_this select 1, 30]; }];
	};
	// Smoke would hide the one from the other for the rest of the lane.
	{ private _man = _x; { _man removeMagazines _x; } forEach ((magazines _man) select { _x isKindOf ["SmokeShell", configFile >> "CfgMagazines"] }); } forEach [_u, _e];
	SC_units append [_u, _e];
	SC_enemiesAll pushBack _e;
	if (_know == "reported") then {
		_lane = [[_kind, "crate"] select (_kind == "crateE"), _at, _mirror] call SCL_build;
		SC_things append (_lane get "things");
	};
	private _rec = createHashMapFromArray [["u", _u], ["e", _e], ["n", _n], ["cell", _cell], ["phase", 0], ["born", time], ["shots", []], ["lane", _lane], ["anchor", _anchor],
		["seen", []], ["taken", 0], ["sample", 0], ["told", 0], ["offer", "-"], ["routine", "-"], ["funnel", []], ["begun", 0], ["turns", 0], ["at", _at], ["mirror", _mirror],
		["bangs", []], ["leftStop", -1], ["away", 0], ["farthest", 0]];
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
	(_rec get "cell") params ["_kind", "_mirror", "_stance", "_arm", "_enemy", "_know"];
	private _phase = _rec get "phase";
	if (_phase >= 1 && { _know == "told" } && { time - (_rec get "told") > 3 }) then { _u reveal [_e, 4]; _rec set ["told", time]; };
	if (_phase >= 1 && { time - (_rec get "sample") >= 0.4 }) then {
		_rec set ["sample", time];
		([_u, eyePos _e, _e] call SCO_cells) params ["_cells", "_head"];
		private _d = _u distance2D (_rec get "anchor");
		if (_phase < 3) then {
			(_rec get "seen") pushBack (format ["%1,%2,%3,%4", (time - (_rec get "t0")) toFixed 2, _cells, _head, _d toFixed 2]);
			if (_d > 1.5) then { _rec set ["away", (_rec get "away") + 0.4]; };
			_rec set ["farthest", (_rec get "farthest") max _d];
		};
	};
	if (_phase in [1, 2] && { (_rec get "leftStop") < 0 } && { currentCommand _u != "STOP" }) then { _rec set ["leftStop", time - (_rec get "t0")]; };
	switch (_phase) do {
		// He has seen the enemy himself for three seconds, in the stop of his stance.
		case 0: {
			private _age = time - ((_u targetKnowledge _e) select 2);
			private _knows = if (_know == "reported") then { (_u targetKnowledge _e) select 0 && { ((_u targetKnowledge _e) select 6) distance2D _e < 3 } } else { _age <= 0.5 && { (_u knowsAbout _e) >= 1.5 } };
			if (!_knows || { ([_u] call SCT_stance) != _stance }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 30) then { _rec set ["done", true]; _rec set ["routine", format ["never saw him: knows %1 in %2", _u knowsAbout _e, animationState _u]]; };
			};
			if (time - (_rec getOrDefault ["since", time]) < 3) exitWith {};
			// The cover, the leave to fire and the arm, in one frame.
			if (_know != "reported") then {
				private _lane = [[_kind, "crate"] select (_kind == "crateE"), _rec get "at", _mirror] call SCL_build;
				SC_things append (_lane get "things");
				_rec set ["lane", _lane];
			};
			// Whether he has ever seen him: his own sight time, -1 for never.
			_rec set ["ownSight", (_u targetKnowledge _e) select 2];
			_rec set ["t0", time];
			// The lanes of a wave begin together: their looks at what shows are spread over the frames between two of them.
			_rec set ["sample", time - 0.4 + 0.02 * ((_rec get "n") mod 20)];
			(group _u) setCombatMode SC_mode;
			if (_know == "reported") then { (leader _u) setUnitCombatMode "BLUE"; };
			if (_enemy == "firing") then { (group _e) setCombatMode "RED"; };
			(_arm splitString "+") params ["_method"];
			private _extra = (_arm splitString "+") select [1, 9];
			_rec set ["method", _method];
			switch (_method) do {
				case "mod": {
					private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
					private _at = getPosATL _u;
					[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
					[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
					[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
					[_u] call bcombat_fnc_cover_end_move;
					_rec set ["routine", format ["hold %1", [_u, time + 4, time + SC_time, 4, _e] call bcombat_fnc_cover_hold_begin]];
					[_u, _at, 30] call bcombat_fnc_cover_blacklist_add;
				};
				case "lean"; case "step"; case "auto": {
					// Where he believes the enemy: what he saw himself.
					private _believed = (_u targetKnowledge _e) select 6;
					private _offer = [_u, _believed, _stance] call SCR_offer;
					if (count _offer == 0) then {
						private _all = [_u, getPosASL _u, _believed, _stance] call SCC_find;
						_rec set ["offer", format ["none: %1", (_all apply { _x get "why" }) joinString ", "]];
					} else {
						_rec set ["offer", format ["%1 %2%4 %3", _offer get "kind", _offer get "side", (_offer get "reach") toFixed 2, [" no lean", ""] select (_offer get "lean")]];
						private _keeps = _extra - ["switch", "hush"];
						_rec set ["scr", [_u, _offer, createHashMapFromArray [["keep", _keeps param [0, "none"]], ["stopBy", ["move", "switch"] select ("switch" in _extra)], ["hush", "hush" in _extra]]] call SCR_begin];
						_rec set ["restFrom", time];
					};
				};
			};
			_rec set ["phase", 1];
		};
		case 1: {
			private _scr = _rec get "scr";
			if (!isNil "_scr") then {
				if ((_scr get "result") != "") exitWith {};
				if ((_scr get "state") == "hold") then {
					if (isNil { _rec get "restFrom" }) then { _rec set ["restFrom", time]; };
					// Where he believes the enemy now is asked before every turn.
					if (time - (_rec get "restFrom") >= SC_rest && { ([_u, _rec get "method", SC_window, (_u targetKnowledge _e) select 6] call SCR_turn) == "" }) then { _rec set ["restFrom", nil]; };
				};
			};
			if (time - (_rec get "t0") > SC_time) then {
				if (!isNil "_scr" && { (_scr get "result") == "" }) then { [_u, "time"] call SCR_stop; _rec set ["phase", 2]; _rec set ["closing", time]; } else { _rec set ["phase", 3]; };
			};
		};
		// The routine is told to stop, and is given three seconds to be behind cover.
		case 2: { if (((_rec get "scr") get "result") != "" || { time - (_rec get "closing") > 4 }) then { _rec set ["phase", 3]; }; };
		case 3: {
			if (isNil { _rec get "endAt" }) exitWith {
				_rec set ["endAt", time];
				_rec set ["last", format ["%1 %2 %3", (_u distance2D (_rec get "anchor")) toFixed 2, [currentCommand _u, "none"] select (currentCommand _u == ""), animationState _u]];
			};
			if (time - (_rec get "endAt") < 8) exitWith {};
			_rec set ["later", format ["%1 %2 %3", (_u distance2D (_rec get "anchor")) toFixed 2, [currentCommand _u, "none"] select (currentCommand _u == ""), unitCombatMode _u]];
			_rec set ["done", true];
		};
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	private _e = _rec get "e";
	(_rec get "cell") params ["_kind", "_mirror", "_stance", "_arm", "_enemy", "_know", "_rep"];
	private _cross = 0;
	{ if (_x != _e) then { _cross = _cross max (_u knowsAbout _x); }; } forEach SC_enemiesAll;
	if (isNil { _rec get "t0" }) exitWith { ["NOT %1 %2 %3 %4 %5 %6 %7 %8 | %9", _rec get "n", _kind, _mirror, _stance, _arm, _enemy, _know, _rep, _rec get "routine"] call SC_log; };
	private _t0 = _rec get "t0";
	private _shots = (_rec get "shots") select { (_x select 0) >= _t0 && { (_x select 0) <= (_rec getOrDefault ["endAt", 1e9]) } };
	private _hits = _shots select { (_x select 1) > 0 };
	private _scr = _rec get "scr";
	private _turns = [0, 0];
	if (!isNil "_scr") then {
		_turns = [_scr get "begun", _scr get "turns"];
		_rec set ["routine", [_scr get "result", "running in " + (_scr get "state")] select ((_scr get "result") == "")];
		[format ["Y %1", _rec get "n"], (_scr get "log") apply { (_x apply { if (_x isEqualType 0) then { _x toFixed 2 } else { _x } }) joinString "," }, 8] call SC_rows;
		[format ["U %1", _rec get "n"], (_scr get "funnel") apply { format ["%1,%2", (_x select 0) toFixed 2, _x select 1] }, 12] call SC_rows;
	};
	["A %1 %2 %3 %4 %5 %6 %7 %8 | %9 | %10 | %11 | %12 | %13 | %14 | %15 | %16 | %17", _rec get "n", _kind, _mirror, _stance, _arm, _enemy, _know, _rep, _rec get "offer", _turns joinString " ",
		format ["%1 %2 %3 %4", count _shots, count _hits, if (_shots isEqualTo []) then { -1 } else { (((_shots select 0) select 0) - _t0) toFixed 2 },
			if (_hits isEqualTo []) then { -1 } else { (((_hits select 0) select 0) - _t0) toFixed 2 }],
		_rec get "taken", _rec getOrDefault ["last", "- - unfinished"], _rec get "routine", _cross toFixed 2,
		format ["%1 %2 %3 %4", (_rec get "leftStop") toFixed 2, (_rec get "away") toFixed 1, (_rec get "farthest") toFixed 2, if (isNil "_scr") then { 0 } else { _scr get "kept" }],
		_rec getOrDefault ["later", "- - -"]] call SC_log;
	if (_know == "reported") then { ["I %1 | %2 %3", _rec get "n", (_rec get "ownSight") toFixed 1, ((_u targetKnowledge _e) select 2) toFixed 1] call SC_log; };
	[format ["K %1", _rec get "n"], (_rec get "bangs") apply { format ["%1,%2,%3", ((_x select 0) - _t0) toFixed 2, _x select 1, (_x select 2) toFixed 2] }, 8] call SC_rows;
	[format ["R %1", _rec get "n"], _shots apply { format ["%1,%2", ((_x select 0) - _t0) toFixed 2, _x select 1] }] call SC_rows;
	[format ["E %1", _rec get "n"], _rec get "seen"] call SC_rows;
};

[_cells, SC_perWave, 300, 24, _make, _tick, _report, 55 + SC_time, [400, 400, 0]] call SC_waves;
true
