// The scenes of the mission to watch: the step in each stance, the seating onto the anchor, and the corner fought from, one place
// at a time. No screen is needed here: initPlayerLocal.sqf has the menu, the camera and the drawing, and the probe watch.sqf
// runs all of this on a server without one. It needs neither bCombat nor CBA. With bCombat loaded, bCombat is told to leave the
// two soldiers alone, except where the menu asks for bCombat's own hold at the same place.
call compile preprocessFileLineNumbers (SCW_folder + "tool.sqf");
call compile preprocessFileLineNumbers (SCW_folder + "corner.sqf");

SCW_origin = [3000, 3000, 0];
SCW_range = 40;
// What the menu sets. "side" 1 the open side is on his right, -1 on his left. "who" fights from the place: "routine", "arma"
// (nothing but his STOP) or "bcombat" (bCombat's own hold, with its lean setting on).
SCW_options = createHashMapFromArray [["stance", "kneel"], ["side", 1], ["method", "auto"], ["stopBy", "move"], ["enemy", "quiet"], ["mode", "YELLOW"], ["who", "routine"]];
SCW_last = ["", "corner"];
SCW_run = 0;
SCW_things = [];
SCW_men = [];
SCW_soldier = objNull;
SCW_enemy = objNull;
SCW_offer = createHashMap;
SCW_marks = [];
SCW_status = "";
SCW_result = "";
SCW_taken = 0;
SCW_hits = 0;
SCW_rounds = 0;
SCW_seats = 0;
SCW_modLoaded = !isNil "bcombat_fnc_cover_hold_begin";
SCW_leanWas = missionNamespace getVariable ["bcombat_allow_lean", false];

// What happened goes to the screen's corner and to the RPT, where it can be read afterwards.
SCW_say = {
	params ["_text"];
	SCW_result = _text;
	diag_log text ("[SCW] " + _text);
};

SCW_clear = {
	SCW_run = SCW_run + 1;
	{ if (!isNull _x) then { [_x, "scene cleared"] call SCT_step_stop; [_x, "scene cleared"] call SCR_stop; }; } forEach SCW_men;
	{ if (!isNull _x) then { private _g = group _x; deleteVehicle _x; if (!isNull _g) then { deleteGroup _g; }; }; } forEach SCW_men;
	{ deleteVehicle _x; } forEach SCW_things;
	if (SCW_modLoaded) then { bcombat_allow_lean = SCW_leanWas; };
	SCW_things = [];
	SCW_men = [];
	SCW_soldier = objNull;
	SCW_enemy = objNull;
	SCW_offer = createHashMap;
	SCW_marks = [];
	SCW_status = "";
	SCW_taken = 0;
	SCW_hits = 0;
	SCW_rounds = 0;
};

SCW_man = {
	params ["_side", "_class", "_posASL", "_dir", "_stance", ["_mode", "BLUE"]];
	private _u = (createGroup [_side, true]) createUnit [_class, ASLToATL _posASL, [], 0, "CAN_COLLIDE"];
	_u setPosASL _posASL;
	_u setDir _dir;
	_u allowDamage false;
	(group _u) setBehaviourStrong "COMBAT";
	(group _u) setCombatMode _mode;
	_u allowFleeing 0;
	_u setUnitPos (["UP", "MIDDLE", "DOWN"] select (["stand", "kneel", "prone"] find _stance));
	{ _u removeMagazines _x; } forEach ((magazines _u) select { _x isKindOf ["SmokeShell", configFile >> "CfgMagazines"] || { _x isKindOf ["HandGrenade", configFile >> "CfgMagazines"] } });
	_u addEventHandler ["Fired", { (_this select 0) setAmmo [_this select 1, 30]; }];
	doStop _u;
	SCW_men pushBack _u;
	_u
};
// bCombat acts for a soldier it has set up, and marks him so. The mark is taken from him.
SCW_ownHands = { params ["_u"]; if (_u getVariable ["bcombat_init_done", false]) then { _u setVariable ["bcombat_init_done", false]; }; };

// Waits for a soldier to be at rest in his stance. False if he is not within the time.
SCW_settle = {
	params ["_u", "_stance", ["_time", 8], ["_run", SCW_run]];
	private _until = time + _time;
	waitUntil { sleep 0.05; _run != SCW_run || { time > _until } || { ([_u] call SCT_stance) == _stance } };
	_run == SCW_run && { ([_u] call SCT_stance) == _stance }
};

// --- the step ----------------------------------------------------------------------------------------------------------------
// From the middle to a mark a metre off and back, on four sides: to the right, to the left, back, ahead.
SCW_steps = {
	params ["_stance"];
	call SCW_clear;
	private _run = SCW_run;
	SCW_last = ["steps", _stance];
	private _u = [west, "B_Soldier_F", AGLToASL SCW_origin, 0, _stance] call SCW_man;
	SCW_soldier = _u;
	SCW_status = "getting ready";
	if !([_u, _stance, 12, _run] call SCW_settle) exitWith {};
	[_u] call SCW_ownHands;
	private _home = getPosASL _u;
	private _metres = if (_stance == "prone") then { 0.6 } else { 1 };
	private _errors = [];
	{
		_x params ["_name", "_dx", "_dy"];
		private _to = _home vectorAdd [_dx * _metres, _dy * _metres, 0];
		SCW_marks = [["home", _home, [1, 1, 1, 1]], ["mark", _to, [0.3, 1, 0.3, 1]]];
		{
			_x params ["_way", "_mark"];
			if (_run != SCW_run) exitWith {};
			SCW_status = format ["%1, %2, stop by %3", _name, _way, SCW_options get "stopBy"];
			private _t0 = time;
			private _rec = [_u, _mark, 0, createHashMapFromArray [["stopBy", SCW_options get "stopBy"]]] call SCT_step_start;
			waitUntil { sleep 0.02; _run != SCW_run || { (_rec get "result") != "" } || { time - _t0 > 12 } };
			if (_run != SCW_run) exitWith {};
			private _error = (getPosASL _u) distance2D _mark;
			_errors pushBack _error;
			[format ["step %1 %2 %3 (stop by %4): %5, %6 s to rest, %7 m from the mark, Arma moved him every %8 s", _stance, _name, _way, SCW_options get "stopBy", _rec get "result",
				(((_rec get "restAt") max _t0) - _t0) toFixed 2, _error toFixed 3, (_rec get "gap") toFixed 3]] call SCW_say;
			sleep 0.8;
		} forEach [["out", _to], ["back", _home]];
		if (_run != SCW_run) exitWith {};
	} forEach [["to the right", 1, 0], ["to the left", -1, 0], ["backward", 0, -1], ["forward", 0, 1]];
	if (_run != SCW_run) exitWith {};
	_errors sort true;
	SCW_status = "done, take it again from the menu";
	if (_errors isNotEqualTo []) then {
		[format ["%1 steps %2: m from the mark: middle %3, worst %4", count _errors, _stance, (_errors select (floor (count _errors / 2))) toFixed 3, (selectMax _errors) toFixed 3]] call SCW_say;
	};
};

// --- the places ----------------------------------------------------------------------------------------------------------------
// Where he starts, in the lane's frame, and where his enemy is, by kind. The first is within a step of the anchor, where there is one.
SCW_places = createHashMapFromArray [
	["corner", ["the corner of a house, the enemy along its far face", [-1.1, -1.7], "N"]],
	["wall", ["the end of a free-standing wall", [-1.1, -1.7], "N"]],
	["crate", ["the same corner with a crate where he would come out, the enemy along the far face", [-0.45, -1.3], "N"]],
	["crateE", ["the crate's own far corner, the enemy on its other side", [-1.6, -1.5], "E"]],
	["jog", ["a jog in a wall, narrower than a man", [0.6, -0.4], "W"]],
	["house", ["a garage, its corners found by the recogniser", [0, 0], "N"]]
];

// Puts the lane, the soldier and the enemy there. Returns [soldier, enemy, where the enemy is] or [].
SCW_place = {
	params ["_kind", "_run"];
	(SCW_places get _kind) params ["_words", "_from", "_name"];
	private _stance = SCW_options get "stance";
	private _side = SCW_options get "side";
	private _lane = [[_kind, "crate"] select (_kind == "crateE"), SCW_origin, _side] call SCL_build;
	SCW_things append (_lane get "things");
	private _where = [_lane, _name, SCW_range] call SCL_threat;
	private _start = [_lane, _from select 0, _from select 1] call SCL_at;
	if (_kind == "house") then {
		private _h = createVehicle ["Land_i_Garage_V1_F", SCW_origin, [], 0, "CAN_COLLIDE"];
		_h setPosATL SCW_origin;
		SCW_things pushBack _h;
		_where = AGLToASL (SCW_origin vectorAdd [0, SCW_range, 0]);
		// Off to the side, on the ground behind the house: he is put near the corner once it is found.
		_start = AGLToASL (SCW_origin vectorAdd [0, -12, 0]);
	};
	private _u = [west, "B_Soldier_F", _start, _start getDir _where, _stance] call SCW_man;
	private _e = [east, "O_Soldier_F", _where, _where getDir _start, "stand"] call SCW_man;
	_e disableAI "PATH";
	SCW_soldier = _u;
	SCW_enemy = _e;
	_u addEventHandler ["Fired", { SCW_rounds = SCW_rounds + 1; (_this select 6) setVariable ["SCW_his", true]; }];
	_u addEventHandler ["HitPart", { SCW_taken = SCW_taken + 1; }];
	_e addEventHandler ["HitPart", { if (((_this select 0) select 2) getVariable ["SCW_his", false]) then { SCW_hits = SCW_hits + 1; }; }];
	if ((SCW_options get "enemy") == "quiet") then { { _e disableAI _x; } forEach ["MOVE", "TARGET", "AUTOTARGET", "FSM", "COVER", "SUPPRESSION"]; };
	SCW_status = "getting ready";
	if !([_u, _stance, 12, _run] call SCW_settle) exitWith { [] };
	if (_kind == "house") then {
		private _o = SCW_things select 0;
		(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx"];
		// Asked from places round its outline until one has a corner on the hand the menu wants, half a metre to 1.4 m away.
		private _best = [];
		private _ring = [];
		for "_px" from ((_mn select 0) - 0.8) to ((_mx select 0) + 0.8) step 0.8 do { _ring pushBack [_px, (_mn select 1) - 0.8]; _ring pushBack [_px, (_mx select 1) + 0.8]; };
		for "_py" from ((_mn select 1) + 0.7) to ((_mx select 1) - 0.7) step 0.8 do { _ring pushBack [(_mn select 0) - 0.8, _py]; _ring pushBack [(_mx select 0) + 0.8, _py]; };
		{
			private _p = _o modelToWorldWorld [_x select 0, _x select 1, 0];
			_p set [2, getTerrainHeightASL _p];
			if ((([_u, _p, _where, _stance] call SCC_find) findIf { (_x get "why") == "" && { (_x get "side") == _side } && { (_x get "reach") < 1.4 } && { (_x get "reach") > 0.5 } }) >= 0) exitWith { _best = _p; };
		} forEach _ring;
		if (_best isNotEqualTo []) then { _u setPosASL _best; _u setDir (_best getDir _where); };
		sleep 0.5;
	};
	if !((SCW_options get "who") in ["bcombat", "mod"]) then { { [_x] call SCW_ownHands; } forEach [_u, _e]; };
	// The scene tells him where the enemy is, as a squadmate's report would. From then on he believes what he sees.
	_u reveal [_e, 4];
	if ((SCW_options get "enemy") == "firing") then { _e reveal [_u, 4]; (group _e) setCombatMode "RED"; };
	sleep 0.5;
	// Told of the enemy he turns to him: a step can only begin once he is at rest again.
	if !([_u, _stance, 5, _run] call SCW_settle) exitWith { [] };
	[_u, _e, _where]
};
SCW_believed = { params ["_u", "_e", "_where"]; private _p = (_u targetKnowledge _e) select 6; if (_p isEqualTo [0, 0, 0] || { _p distance2D _where > 60 }) then { _where } else { _p } };
SCW_draw = {
	params ["_offer", "_where"];
	SCW_marks = [["anchor", _offer get "anchor", [0.3, 1, 0.3, 1]], ["out", _offer get "out", [1, 0.85, 0.2, 1]], ["edge", _offer get "edge", [1, 1, 1, 1]], ["", _where, [1, 0.3, 0.3, 1]]];
};

// Seated from the eight sides in turn, a metre off the anchor, then once more from there. No turn is taken.
SCW_seating = {
	call SCW_clear;
	private _run = SCW_run;
	SCW_last = ["seating", ""];
	(["corner", _run] call SCW_place) params [["_u", objNull], "_e", "_where"];
	if (isNull _u) exitWith {};
	private _stance = SCW_options get "stance";
	private _offer = [_u, _where, _stance] call SCR_offer;
	if (count _offer == 0) exitWith { ["no corner offered"] call SCW_say; };
	[_offer, _where] call SCW_draw;
	private _anchor = _offer get "anchor";
	{
		_x params ["_dx", "_dy"];
		if (_run != SCW_run) exitWith {};
		private _from = _anchor vectorAdd [_dx, _dy, 0];
		if (([_u, _anchor, _from, SCT_heights get _stance, 0.3, false] call SCT_lane) != "") then { continue; };
		// Put there by the scene. Everything after that he does with his feet.
		_u setPosASL _from;
		_u setDir ((_offer get "facing") + 40 - random 80);
		SCW_status = "put beside the anchor";
		sleep 1.2;
		if !([_u, _stance, 4, _run] call SCW_settle) exitWith {};
		SCW_status = "seating";
		private _t0 = time;
		private _far = (getPosASL _u) distance2D _anchor;
		private _rec = [_u, _anchor, _offer get "facing", createHashMapFromArray [["boxes", false], ["stopBy", SCW_options get "stopBy"]]] call SCT_step_start;
		waitUntil { sleep 0.02; _run != SCW_run || { (_rec get "result") != "" } || { time - _t0 > 12 } };
		if (_run != SCW_run) exitWith {};
		SCW_seats = SCW_seats + 1;
		[format ["seated from %1 m: %2, %3 s, %4 m from the anchor, %5 degrees off his facing", _far toFixed 2, _rec get "result", (time - _t0) toFixed 2, ((getPosASL _u) distance2D _anchor) toFixed 3,
			(abs ([getDir _u, _offer get "facing"] call SCT_angle)) toFixed 1]] call SCW_say;
		SCW_status = "seated";
		sleep 1.5;
	} forEach [[1, 0], [0.7, -0.7], [0, -1], [-0.7, -0.7], [-1, 0], [-0.4, 0.3], [0.3, 0.2], [-1.2, -0.6]];
	if (_run == SCW_run) then { SCW_status = "done, take it again from the menu"; };
};

// One place, fought from until the next choice in the menu, for two minutes at most.
SCW_fight = {
	params ["_kind"];
	call SCW_clear;
	private _run = SCW_run;
	SCW_last = ["fight", _kind];
	([_kind, _run] call SCW_place) params [["_u", objNull], "_e", "_where"];
	if (isNull _u) exitWith {};
	private _words = (SCW_places get _kind) select 0;
	private _stance = SCW_options get "stance";
	private _who = SCW_options get "who";
	private _believed = [_u, _e, _where] call SCW_believed;
	private _offer = [_u, _believed, _stance] call SCR_offer;
	SCW_offer = _offer;
	private _refused = "";
	if (count _offer > 0) then { [_offer, _where] call SCW_draw; } else {
		private _whys = ([_u, getPosASL _u, _believed, _stance] call SCC_find) apply { (["on his left: ", "on his right: "] select ((_x get "side") > 0)) + (_x get "why") };
		_refused = if (_whys isEqualTo []) then { "no edge within a step" } else { _whys joinString "; " };
		SCW_marks = [["", _where, [1, 0.3, 0.3, 1]]];
	};
	(group _u) setCombatMode (SCW_options get "mode");
	private _t0 = time;
	switch (true) do {
		case (_who == "arma"): { [format ["%1: Arma alone, he only has his STOP", _words]] call SCW_say; SCW_status = "Arma alone"; };
		case (_who == "bcombat" && { SCW_modLoaded }): {
			// Held as bCombat's own tests set a hold up, at the anchor if there is one.
			if (count _offer > 0) then { _u setPosASL (_offer get "anchor"); };
			_u setUnitPos "AUTO";
			_u setUnitPosWeak (["Middle", "Up"] select (_stance == "stand"));
			_u setVariable ["bcombat_stance", ["Middle", "Up"] select (_stance == "stand")];
			bcombat_allow_lean = true;
			private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
			private _at = getPosATL _u;
			[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
			[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
			[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
			[_u] call bcombat_fnc_cover_end_move;
			private _holds = [_u, time + 4, time + 120, 4, _e] call bcombat_fnc_cover_hold_begin;
			[format ["%1: bCombat's own hold (%2), its lean setting on", _words, ["refused", "begun"] select (_holds isEqualTo true)]] call SCW_say;
			SCW_status = "bCombat's hold";
		};
		// The same hold with the dev feature on: bCombat seats him itself, kneeling, and takes the turns.
		case (_who == "mod" && { SCW_modLoaded } && { !isNil "bcombat_fnc_corner_state" }): {
			private _saved = bcombat_dev_body;
			bcombat_dev_body = true;
			_u setUnitPos "AUTO";
			_u setUnitPosWeak "Middle";
			_u setVariable ["bcombat_stance", "Middle"];
			private _at = getPosATL _u;
			[_u, _at, "incoming fire", -1] call bcombat_fnc_cover_begin;
			[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
			[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
			[_u] call bcombat_fnc_cover_end_move;
			[_u, time + 120, time + 120, 4, _e] call bcombat_fnc_cover_hold_begin;
			private _r = _u getVariable ["bcombat_corner", createHashMap];
			[format ["%1: bCombat's corner routine, 120 s of cover", _words]] call SCW_say;
			private _told = 0;
			while { _run == SCW_run && { !("result" in _r) } && { time - _t0 < 120 } } do {
				private _state = _r getOrDefault ["state", "none"];
				SCW_status = switch (_state) do {
					case "ask": { "looks for a corner: " + (_r get "why") };
					case "wait"; case "seat": { "seating" };
					case "hold": { ["hidden", "hidden, no turn: " + (_r get "why")] select ((_r get "why") != "") };
					case "out": { "coming out" };
					case "fire": { "out" };
					case "away": { "his own fight" };
					default { "going back" };
				};
				private _spot = _r getOrDefault ["offer", createHashMap];
				if ("out" in _spot) then { SCW_marks = [["anchor", _spot get "anchor", [0.3, 1, 0.3, 1]], ["out", _spot get "out", [1, 0.85, 0.2, 1]], ["", _where, [1, 0.3, 0.3, 1]]]; };
				if ((_r getOrDefault ["turns", 0]) > _told) then {
					_told = _r get "turns";
					[format ["turn %1 by the %2: %3 rounds, back because of ""%4""", _told, _r get "method", _r get "rounds", _r get "backWhy"]] call SCW_say;
				};
				sleep 0.05;
			};
			bcombat_dev_body = _saved;
			if (_run == SCW_run) then {
				[format ["bCombat's routine ended: %1, after %2 turns", _r getOrDefault ["result", "time"], _r getOrDefault ["turns", 0]]] call SCW_say;
				SCW_status = "ended: " + (_r getOrDefault ["result", "time"]);
			};
		};
		case (_who in ["bcombat", "mod"]): { ["bCombat is not loaded, or it has no corner routine"] call SCW_say; };
		case (count _offer == 0): {
			[format ["%1: the routine does not serve here (%2). He fights as before", _words, _refused]] call SCW_say;
			SCW_status = "no corner: " + _refused;
		};
		default {
			private _r = [_u, _offer, createHashMapFromArray [["keep", "pulse"], ["hush", true], ["stopBy", SCW_options get "stopBy"]]] call SCR_begin;
			[format ["%1: corner of the kind ""%2"", open on his %3, %4 m to the anchor", _words, _offer get "kind", ["left", "right"] select ((_offer get "side") > 0), (_offer get "reach") toFixed 2]] call SCW_say;
			private _rest = time;
			private _told = 0;
			while { _run == SCW_run && { (_r get "result") == "" } && { time - _t0 < 120 } } do {
				SCW_status = switch (_r get "state") do { case "seat": { "seating" }; case "hold": { "hidden" }; case "out": { "coming out" }; case "fire": { "out" }; default { "going back" }; };
				if (count (_r get "log") > _told) then {
					private _row = (_r get "log") select _told;
					_told = _told + 1;
					_rest = time;
					_row params ["_method", "", "_out", "_first", "_rounds", "_word", "_why", "_back", "_error"];
					[format ["turn %1 by the %2: out after %3 s, first round after %4, %5 rounds, back at %6 s (%7), at the anchor %8 s later and %9 m from it", _told, _method, _out toFixed 2,
						[(_first toFixed 2) + " s", "none"] select (_first < 0), _rounds, _word toFixed 1, _why, _back toFixed 2, _error toFixed 3]] call SCW_say;
				};
				if ((_r get "state") == "hold" && { time - _rest > 3 }) then {
					private _no = [_u, SCW_options get "method", 5, [_u, _e, _where] call SCW_believed] call SCR_turn;
					if (_no != "") then { SCW_status = "hidden, no turn: " + _no; };
				};
				sleep 0.05;
			};
			if (_run == SCW_run) then {
				[_u, "time"] call SCR_stop;
				private _until = time + 5;
				waitUntil { sleep 0.05; (_r get "result") != "" || { time > _until } };
				[format ["the routine ended: %1, after %2 turns", _r get "result", _r get "turns"]] call SCW_say;
				SCW_status = "ended: " + (_r get "result");
			};
		};
	};
};

// The word to stop, in the middle of whatever he does: how long until nothing more moves?
SCW_stopNow = {
	private _u = SCW_soldier;
	private _r = _u getVariable "SCR";
	if (isNil "_r") exitWith { ["nothing to stop"] call SCW_say; };
	private _state = _r get "state";
	private _t0 = time;
	[_u, "told to stop"] call SCR_stop;
	waitUntil { sleep 0.02; (_r get "result") != "" || { time - _t0 > 6 } };
	[format ["told to stop while ""%1"": over after %2 s, %3 m from the anchor", _state, (time - _t0) toFixed 2, ((getPosASL _u) distance2D ((_r get "offer") get "anchor")) toFixed 2]] call SCW_say;
};

SCW_again = {
	SCW_last params ["_what", "_arg"];
	switch (_what) do {
		case "steps": { [_arg] call SCW_steps; };
		case "seating": { call SCW_seating; };
		case "fight": { [_arg] call SCW_fight; };
	};
};
