// Part 2: a soldier on a waypoint, at a steady gait, is given a cover. plans.sqf lists the cells of the panel MS_panel as
// [gait, bearing, distance, method, obstacle, where it stands]. Every cell has MS_reps trials, spread over MS_missions
// missions and both sides. The records are named in read.py.
//   method    today, brake, carry, upright, turn, clear (with the mod, prototype.sqf), arma (doMove and nothing else)
//   after     by the number of the repeat. "order": a doMove 15 m off once he stands; "waypoint": left alone, does he go on?
//   obstacle  "": none. "squad": none either, but he is the last man of a squad of four that runs on. "wall": the end
//             of a wall in the ground a turning runner sweeps, clear of the ground a stop needs. "shut": a wall end that closes
//             that too. "corner": a wall end across the straight line. "man": a squadmate in the swept ground. "late": he appears there 0.3 s after the cover is named.
//             "beyond" and "back": a squadmate 1 m or the face of a wall 0.6 m past the spot, straight on
// The cover is a high wall MS_back metres (1.45 unless set) beyond the spot, square to a threat 60 m off at 90 degrees to his motion, on the side of
// the cover. There is no enemy: the threat is a point. He counts as under fire until he is there, as in a fight.
call compile preprocessFileLineNumbers "ms_arc.sqf";
if (MS_mod) then { call compile preprocessFileLineNumbers "ms_prototype.sqf"; };
MS_wallHalf = 0;
isNil {
	private _wall = createVehicle ["Land_CncWall4_F", [100, 100, 0], [], 0, "CAN_COLLIDE"];
	MS_wallHalf = (boundingBoxReal [_wall, "Geometry"]) select 1 select 1;
	deleteVehicle _wall;
};
private _cells = call compile preprocessFileLineNumbers "ms_plans.sqf";
if (isNil "MS_mood") then { MS_mood = "COMBAT"; };
if (isNil "MS_back") then { MS_back = 1.45; };
MS_window = 12;
private _perWave = 96;

MS_ask = {
	params ["_u", "_rec"];
	private _course = [_u] call MS_course;
	private _side = _rec get "side";
	private _dir = _course + _side * (_rec get "bearing");
	private _from = getPosATL _u;
	_from set [2, 0];
	private _dist = _rec get "dist";
	private _goal = _from vectorAdd [_dist * sin _dir, _dist * cos _dir, 0];
	private _east = _course + 90 * _side;
	private _out = [sin _east, cos _east, 0];
	private _wall = createVehicle ["Land_CncWall4_F", _goal vectorAdd (_out vectorMultiply MS_back), [], 0, "CAN_COLLIDE"];
	_wall setDir _east;
	_wall setPosATL (_goal vectorAdd (_out vectorMultiply MS_back));
	MS_things pushBack _wall;
	if (isNil "MS_boxed") then { MS_boxed = true; ["BOX %1", boundingBoxReal [_wall, "Geometry"]] call MS_log; };
	_rec set ["goal", _goal];
	_rec set ["course0", _course];
	_rec set ["asked", _from];
	_rec set ["state0", format ["%1|%2|%3|%4", (vectorMagnitude velocity _u) toFixed 2, stance _u, toLowerANSI animationState _u, currentCommand _u]];
	[_u, _rec] call MS_traceStart;
	(MS_gaits get (_rec get "gait")) params ["", "_stance", "_cap"];
	if (_cap >= 0) then { { _x forceSpeed -1; } forEach units _u; };
	if (_stance != "AUTO") then { _u setUnitPos "AUTO"; _u setUnitPosWeak _stance; };
	(group _u) setSpeedMode "NORMAL";
	if (MS_mood != "AWARE") then { (group _u) setBehaviour MS_mood; };
	// The obstacle stands off the straight line, at the outside of the arc.
	private _what = _rec get "obstacle";
	if (_what in ["wall", "shut", "corner", "back", "man", "beyond", "late"]) then {
		(_rec get "spot") params ["_ahead", "_aside"];
		private _fwd = [sin _course, cos _course, 0];
		_rec set ["block", (_from vectorAdd (_fwd vectorMultiply _ahead)) vectorAdd (_out vectorMultiply _aside)];
		_rec set ["blockAt", [_ahead, _aside]];
		if (_what in ["wall", "shut", "corner", "back"]) then {
			private _o = createVehicle ["Land_CncWall4_F", (_rec get "block"), [], 0, "CAN_COLLIDE"];
			_o setDir (_course + ([0, _side * (_rec get "bearing")] select (_what in ["corner", "back"])));
			_o setPosATL (_rec get "block");
			MS_things pushBack _o;
		};
		if (_what in ["man", "beyond"]) then { [_u, _rec] call MS_mate; };
	};
	_rec set ["phase", 2];
	_rec set ["go", false];
	[_u, _rec] call MS_go;
};

MS_mate = {
	params ["_u", "_rec"];
	private _m = _rec get "mate";
	_m setPosATL (_rec get "block");
	_rec set ["mated", true];
};

// Hands the cover to the method, or brakes first.
MS_go = {
	params ["_u", "_rec"];
	private _method = _rec get "method";
	private _goal = _rec get "goal";
	private _t = time - (_rec get "t0");
	if (_method == "arma") exitWith { _u doMove _goal; _rec set ["go", true]; _rec set ["goAt", _t]; };
	private _moving = vectorMagnitude velocity _u >= bcombat_hop_moving_speed;
	if (_method == "brake" && { _moving } && { !("brakeAt" in _rec) }) then {
		_rec set ["brakeAt", _t];
		_u forceSpeed 0.01;
	};
	// A takeover that is refused outright leaves him to the shipped code from here on.
	if (_method in ["carry", "upright", "turn", "clear"] && { _moving }) then {
		private _why = ([_u, _goal] call bcombat_fnc_hop_probe) get "why";
		(_u getVariable ["MS_taken", [["", ""], 0]]) params ["_answer", "_ms"];
		_rec set ["ms", _ms];
		_rec set ["mode", [_answer select 0, "left"] select (_why != "")];
		_rec set ["notCarried", _answer param [5, ""]];
		if (_why != "") then { _rec set ["left", [_why, _answer select 1] select (_why == "no room to blend")]; _u setVariable ["MS_method", ""]; };
	};
	if ("brakeAt" in _rec && { !("brakeEnd" in _rec) }) then {
		if (vectorMagnitude velocity _u < 0.5 || { _t - (_rec get "brakeAt") > 1.5 }) then { _rec set ["brakeEnd", _t]; _u forceSpeed -1; };
	};
	if ("brakeAt" in _rec && { !("brakeEnd" in _rec) }) exitWith {};
	private _course = _rec get "course0";
	private _east = _course + 90 * (_rec get "side");
	private _threat = (ATLToASL _goal) vectorAdd [60 * sin _east, 60 * cos _east, 1.4];
	private _meta = createHashMapFromArray [["threatASL", _threat]];
	private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], objNull, "incoming fire"]] call bcombat_fnc_task_set;
	_rec set ["go", true];
	_rec set ["goAt", _t];
	_rec set ["accepted", _ok];
};

MS_features = {
	params ["_u"];
	format ["%1%2%3%4/%5/%6", parseNumber (_u checkAIFeature "MOVE"), parseNumber (_u checkAIFeature "TARGET"), parseNumber (_u checkAIFeature "AUTOTARGET"),
		parseNumber (_u checkAIFeature "PATH"), getForcedSpeed _u, currentCommand _u]
};

MS_follow = {
	params ["_u", "_rec"];
	private _t = time - (_rec get "t0");
	[_u, _rec, false, _t < MS_window && { !("orderAt" in _rec) }] call MS_trace;
	if !(_rec get "go") then { [_u, _rec] call MS_go; };
	if (MS_mod && { !("movedAt" in _rec) }) then {
		_u setVariable ["bcombat_suppression_time", time];
		if (_rec get "go" && { _t - (_rec get "goAt") > 0.3 } && { !([_u] call bcombat_fnc_cover_moving) }) then { _rec set ["movedAt", _t]; };
	};
	if (_rec get "obstacle" == "late" && { _t >= 0.3 } && { !("mated" in _rec) }) then { [_u, _rec] call MS_mate; };
	if (stance _u == "CROUCH" && { !("low" in _rec) } && { vectorMagnitude velocity _u < 0.5 } && { _u distance2D (_rec get "goal") < 2.5 }) then { _rec set ["low", _t]; };
	// He stands: below 0.5 m/s for half a second after getting going, or the move to cover is over.
	if (vectorMagnitude velocity _u >= 0.5) then { _rec set ["lastMove", _t]; };
	private _over = if (MS_mod) then { "movedAt" in _rec } else { _t > 1.5 && { unitReady _u || { moveToCompleted _u } } };
	if (!("overAt" in _rec) && { _over } && { _t - (_rec getOrDefault ["lastMove", 0]) >= 0.5 }) then {
		_rec set ["overAt", _t];
		_rec set ["overPos", getPosATL _u];
		_rec set ["way", ["frames", "turns", "maxTurn", "step", "jump"] apply { _rec get _x }];
	};
	if (!("back" in _rec) && { "overAt" in _rec } && { _t - (_rec get "overAt") >= 1 }) then { _rec set ["back", [_u] call MS_features]; };
	if (_rec get "after" == "order") then {
		if (!("orderAt" in _rec) && { ("overAt" in _rec && { _t - (_rec get "overAt") >= 1.5 }) || { _t >= MS_window - 1 } }) then {
			_rec set ["orderAt", _t];
			private _west = (_rec get "course0") - 90 * (_rec get "side");
			_rec set ["orderPos", getPosATL _u];
			_rec set ["orderTo", (getPosATL _u) vectorAdd [15 * sin _west, 15 * cos _west, 0]];
			_u doMove (_rec get "orderTo");
		};
		if ("orderAt" in _rec) then {
			private _gain = 15 - (_u distance2D (_rec get "orderTo"));
			if (_gain >= 2 && { !("obeyed" in _rec) }) then { _rec set ["obeyed", _t - (_rec get "orderAt")]; };
			if (_t - (_rec get "orderAt") > 7) then { _rec set ["phase", 3]; };
		};
	} else {
		if ("overAt" in _rec && { !("onAt" in _rec) }) then {
			private _c = _rec get "course0";
			private _d = (getPosATL _u) vectorDiff (_rec get "overPos");
			if ((_d select 0) * sin _c + (_d select 1) * cos _c >= 5) then { _rec set ["onAt", _t - (_rec get "overAt")]; };
		};
		if (_t > 30 || { "onAt" in _rec && { _t > MS_window } && { _rec get "obstacle" != "squad" } }) then { _rec set ["phase", 3]; };
	};
	if (_rec get "phase" == 3) then {
		_rec set ["checks", _u getVariable ["MS_checks", 0]];
		_rec set ["end", [_u] call MS_features];
		private _c = _rec get "course0";
		private _d = (getPosATL _u) vectorDiff (_rec get "asked");
		_rec set ["gone", (_d select 0) * sin _c + (_d select 1) * cos _c];
		if (leader _u != _u) then { _rec set ["toLeader", _u distance2D leader _u]; };
	};
};

private _mine = [];
for "_rep" from 0 to MS_reps - 1 do {
	{
		private _id = _rep * count _cells + _forEachIndex;
		if ((_id + _rep) mod MS_missions == MS_mission mod MS_missions) then { _mine pushBack [(_id * 7919) mod 10007, _id, _rep, _x]; };
	} forEach _cells;
};
_mine sort true;
private _waves = ceil (count _mine / _perWave);
for "_wave" from 0 to _waves - 1 do {
	MS_lanes = [];
	MS_things = [];
	{
		_x params ["", "_id", "_rep", "_cell"];
		_cell params ["_gait", "_bearing", "_dist", "_method", ["_obstacle", ""], ["_spot", [0, 0]]];
		private _after = ["order", "waypoint"] select (_obstacle == "squad" || { floor (_rep / 2) mod 2 == 1 });
		private _start = [900 + 62 * (_forEachIndex mod 48) + 31 * (floor (_forEachIndex / 48)), 1500 + 1400 * (floor (_forEachIndex / 48)), 0];
		private _u = [_start, _gait] call MS_runner;
		if (_obstacle == "squad") then {
			private _g = group _u;
			private _men = [_u];
			for "_i" from 1 to 3 do {
				private _m = _g createUnit ["B_Soldier_F", _start vectorAdd [3 * _i, -3 * _i, 0], [], 0, "NONE"];
				_m setDir 0;
				_m allowFleeing 0;
				_m forceSpeed getForcedSpeed _u;
				_men pushBack _m;
			};
			_g selectLeader _u;
			MS_things append (_men select [0, 3]);
			_u = _men select 3;
		};
		private _rec = createHashMapFromArray [["u", _u], ["id", _id], ["gait", _gait], ["bearing", _bearing], ["dist", _dist], ["method", _method], ["after", _after],
			["obstacle", _obstacle], ["spot", _spot], ["side", [1, -1] select (_rep mod 2)], ["phase", 0]];
		_u setVariable ["MS_method", _method];
		_u setVariable ["MS_hops", []];
		if (_obstacle in ["man", "beyond", "late"]) then {
			private _m = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [0, -60, 0], [], 0, "CAN_COLLIDE"];
			(group _u) selectLeader _u;
			_m disableAI "ALL";
			_rec set ["mate", _m];
			MS_things pushBack _m;
		};
		MS_lanes pushBack _rec;
	} forEach (_mine select [_wave * _perWave, _perWave]);
	if (MS_mod) then { { [[_x get "u"] call BCT_waitUnitInit, "a soldier initialised"] call BCT_assertTrue; } forEach MS_lanes; };
	private _t = time;
	MS_nextAsk = 0;
	MS_eh = addMissionEventHandler ["EachFrame", {
		{
			private _rec = _x;
			private _u = _rec get "u";
			switch (_rec get "phase") do {
				case 0: {
					if !([_u, _rec get "gait", _rec] call MS_steady) exitWith {};
					// One man every 0.12 s, so that nobody's cover script waits for a place in the scheduler behind the others'.
					if (time < MS_nextAsk) exitWith {};
					MS_nextAsk = time + 0.12;
					if (_rec get "gait" != "dive") exitWith { [_u, _rec] call MS_ask; };
					_u setUnitPos "DOWN";
					_rec set ["downAt", time];
					_rec set ["phase", 1];
				};
				// A man on his way down: the cover is named when the animation has begun and he still moves.
				case 1: {
					if ((toLowerANSI animationState _u) find "_amovppne" >= 0 || { time - (_rec get "downAt") > 1.5 }) then { _u setUnitPos "AUTO"; [_u, _rec] call MS_ask; };
				};
				case 2: { [_u, _rec] call MS_follow; };
			};
		} forEach MS_lanes;
	}];
	waitUntil { sleep 0.25; time - _t > 75 || { (MS_lanes findIf { _x get "phase" < 3 }) < 0 } };
	removeMissionEventHandler ["EachFrame", MS_eh];
	isNil {
		{
			private _rec = _x;
			private _u = _rec get "u";
			private _key = format ["%1 %2 %3 %4 %5 %6 %7 %8", _rec get "id", _rec get "gait", _rec get "bearing", _rec get "dist", _rec get "method", _rec get "after",
				[_rec get "obstacle", "-"] select ((_rec get "obstacle") == ""), _rec get "side"];
			if (_rec get "phase" < 2) then { ["NOT %1 speed=%2 %3 course=%4", _key, (vectorMagnitude velocity _u) toFixed 2, animationState _u, ([_u] call MS_course) toFixed 0] call MS_log; continue };
			private _values = [["state", _rec get "state0"], ["course", (_rec get "course0") toFixed 1], ["phase", _rec get "phase"], ["alive", alive _u && { local _u }]];
			{ if (_x in _rec) then { private _v = _rec get _x; _values pushBack [_x, if (_v isEqualType 0) then { _v toFixed 2 } else { _v }]; }; } forEach
				["accepted", "goAt", "brakeAt", "brakeEnd", "mode", "left", "notCarried", "ms", "checks", "movedAt", "overAt", "back", "orderAt", "obeyed", "onAt", "low", "end", "gone", "toLeader", "blockAt", "way", "step", "jump", "jumpAt"];
			["T %1 | %2", _key, (_values apply { (_x select 0) + "=" + str (_x select 1) }) joinString " ; "] call MS_log;
			private _id = str (_rec get "id");
			private _rel = { private _d = _this vectorDiff (_rec get "at"); format ["%1,%2", (_d select 0) toFixed 2, (_d select 1) toFixed 2] };
			{
				private _hop = _x;
				private _off = { params ["_k"]; if (_k in _hop && { (_hop get _k) isEqualType 0 } && { (_hop get _k) >= 0 }) then { ((_hop get _k) - (_rec get "t0")) toFixed 2 } else { "-" } };
				["H %1 start=%2 anim=%3 run=%4 brake=%5 ended=%6 result=%7 speed=%8 move=%9 stop=%10 mode=%11 path=%12 end=%13", _id, ["start"] call _off, ["animAt"] call _off, ["runAt"] call _off,
					["brakeAt"] call _off, ["endedAt"] call _off, ((_hop get "result") splitString " ") joinString "_", (_hop get "MS_speed") toFixed 2, _hop get "move", _hop get "stop", (_hop getOrDefault ["MS_mode", "-"]) + (["", "+corner"] select ("MS_corner" in _hop)),
					((if ("MS_mode" in _hop) then { _hop get "MS_ways" } else { [[_hop get "MS_from"] + (_hop get "path")] }) apply { (_x apply { _x call _rel }) joinString "/" }) joinString "+",
					if ("endPos" in _hop) then { (_hop get "endPos") call _rel } else { "-" }] call MS_log;
			} forEach (_u getVariable ["MS_hops", []]);
			if (MS_mod) then {
				["O " + _id, ((_u getVariable ["bcombat_owner_log", []]) select { (_x select 0) >= (_rec get "t0") - 0.01 && { (_x select 1) in ["cover", "attack"] } }) apply {
					format ["%1~%2~%3~%4", ((_x select 0) - (_rec get "t0")) toFixed 2, _x select 2, _x select 4, _x select 5] }] call MS_rows;
			};
			["P " + _id, _rec get "path"] call MS_rows;
		} forEach MS_lanes;
	};
	[(MS_lanes apply { _x get "u" }) + MS_things] call BCT_cleanup;
	sleep 0.5;
};
call MS_logNames;
true
