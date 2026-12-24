// The prototype of a hop that takes over a moving soldier. It lives in the probe's mission and replaces shipped functions
// there. A soldier takes part only while "MS_method" on him is one of
//   "brake"      stopped with a speed cap first, then the shipped hop from rest (start.sqf does the braking)
//   "carry"      his stride goes on and he turns in it; crouched run as shipped
//   "upright"    the same in the upright run, crouched on arrival, for a man who is up
//   "turn"       stopped by the hop itself and turned meanwhile, the run asked for once 75 degrees or less are left; an
//                upright run if he is up, else the crouched one
//   "clear"      the same, and only where the ground straight on past the spot is free: 1 m upright, 0.6 m crouched
// "carry" and "upright" fall back to the stop of "turn" where the arc is refused or the way goes round a corner. Where that is refused too he is left to
// the shipped code, and so is everyone else. Every later hop of a soldier who was taken over is the shipped one. A refused
// soldier's first hop from rest still kneels on arrival, looks farther ahead and runs upright if he is up.

MS_active = { private _u = _this; (_u getVariable ["MS_method", ""]) in ["carry", "upright", "turn", "clear"] && { (_u getVariable ["MS_hops", []]) isEqualTo [] } };
MS_upright = { private _u = _this; (_u getVariable ["MS_method", ""]) in ["upright", "turn", "clear"] && { (toLowerANSI animationState _u) find "amovpknl" != 0 } };

// Two stops in a hundred take one step more than the others and carry him past the spot, 1.28 m at most upright and 0.79 m
// crouched. An animation passes through men and walls alike, so straight on from the last leg _from to _spot that ground
// must be free of both, dry and without a step.
MS_pastFree = {
	params ["_unit", "_from", "_spot", "_metres"];
	private _dir = _from getDir _spot;
	private _end = _spot vectorAdd [_metres * sin _dir, _metres * cos _dir, 0];
	!surfaceIsWater _end && { abs (getTerrainHeightASL _end - (_spot select 2)) <= 0.45 }
	&& { !([_unit, _spot, _end] call bcombat_fnc_hop_man_in_lane) }
	&& { [_unit, _spot, _end, [0.3, 0.8, 1.3, 1.7], [], false, false] call bcombat_fnc_hop_capsule_clear }
};

MS_ship_can_join = bcombat_fnc_hop_can_join;
bcombat_fnc_hop_can_join = {
	params ["_unit", "_to", "_offset"];
	if !(_unit call MS_active && { vectorMagnitude velocity _unit >= bcombat_hop_moving_speed }) exitWith { _this call MS_ship_can_join };
	// The answer holds until his next step: the ways begin where he stands now, for a step that comes at any moment.
	(_unit getVariable ["MS_taken", [["", ""], 0, [0, 0, 0], [0, 0, 0]]]) params ["_answer", "", "_at", "_for"];
	if (_at distance2D getPosASL _unit > 0.02 || { _for distance2D _to > 0.02 }) then {
		// In one frame, or he runs on while it is worked out.
		isNil {
			private _t = diag_tickTime;
			// The first leg round a corner is not the spot: he is stopped for it, as the shipped corner hop starts from rest.
			private _goal = _unit getVariable ["MS_goal", _to];
			private _corner = _to distance2D _goal > 0.1;
			private _method = _unit getVariable "MS_method";
			_answer = [_unit, _to, _unit call MS_upright, [["carry", "turn"], ["turn"]] select (_corner || { _method in ["turn", "clear"] }), _offset] call MS_takeover;
			if (_method == "clear" && { _answer select 0 != "" }) then {
				private _spot = [_goal select 0, _goal select 1, getTerrainHeightASL _goal];
				private _metres = [0.6, 1] select (_unit call MS_upright);
				private _before = if (_corner) then { [_to] } else { (_answer select 2) apply { _x select (count _x - 2) } };
				if ((_before findIf { !([_unit, _x, _spot, _metres] call MS_pastFree) }) >= 0) then {
					_answer = ["", "not free past the spot", [], 0, "not free past the spot", _answer select 5];
				};
			};
			_unit setVariable ["MS_taken", [_answer, (diag_tickTime - _t) * 1000, getPosASL _unit, _to]];
			_unit setVariable ["MS_checks", (_unit getVariable ["MS_checks", 0]) + 1];
		};
	};
	(_answer select 0) != ""
};

MS_ship_probe = bcombat_fnc_hop_probe;
bcombat_fnc_hop_probe = {
	private _args = +_this;
	private _unit = _args select 0;
	if (_unit call MS_active) then {
		if (_unit call MS_upright && { count _args < 3 || { (_args select 2) == "" } }) then { _args set [2, "upright"]; };
		_unit setVariable ["MS_goal", _args select 1];
	};
	_args call MS_ship_probe
};

MS_ship_start = bcombat_fnc_hop_start;
bcombat_fnc_hop_start = {
	private _unit = _this select 0;
	// The shipped function calls itself once for its unscheduled part. Only that part starts anything.
	if (canSuspend) exitWith { _this call MS_ship_start };
	private _speed = vectorMagnitude velocity _unit;
	private _mine = _unit call MS_active && { _speed >= bcombat_hop_moving_speed };
	// The shipped function gives the first turn before it returns the record, so the steering below finds the mode here.
	_unit setVariable ["MS_starting", _mine];
	private _hop = _this call MS_ship_start;
	_unit setVariable ["MS_starting", nil];
	if !("start" in _hop) exitWith { _hop };
	if (_mine) then {
		((_unit getVariable "MS_taken") select 0) params ["_mode", "", "_ways", "_side"];
		_hop set ["MS_mode", _mode];
		if (count (_hop get "path") > 1) then { _ways = _ways apply { _x + [_hop get "dest"] }; _hop set ["MS_corner", true]; };
		_hop set ["MS_ways", _ways];
		_hop set ["MS_side", _side];
	};
	if (_unit call MS_active && { _hop get "stance" == "Up" || { (_hop get "moveL") find "amovperc" == 0 } }) then { _hop set ["MS_up", true]; };
	_hop set ["MS_stop", [_hop get "stop", _hop get "slide"]];
	_hop set ["MS_speed", _speed];
	_hop set ["MS_from", getPosASL _unit];
	private _all = _unit getVariable "MS_hops";
	if (!isNil "_all") then { _all pushBack _hop; };
	_hop
};

MS_ship_steer = bcombat_fnc_hop_steer;
bcombat_fnc_hop_steer = {
	params ["_unit", "_hop", "_dest", "_dist", "_last", "_now"];
	private _first = _unit getVariable ["MS_starting", false];
	private _taken = if (_first) then { (_unit getVariable "MS_taken") select 0 } else { ["", "", [], _hop getOrDefault ["MS_side", 0]] };
	// The stop: asked for in the frame that takes MOVE from him, unless Arma has begun one. He turns after each step meanwhile.
	if (_first && { _taken select 0 == "turn" }) then {
		_hop set ["MS_halt", _now];
		private _a = toLowerANSI (animationState _unit);
		if (_a find "mstp" < 0) then { _unit playMoveNow (["AmovPercMstpSrasWrflDnon", "AmovPknlMstpSrasWrflDnon"] select (_a find "amovpknl" == 0)); };
	};
	if ("MS_halt" in _hop) then {
		if (_now - (_hop get "MS_halt") > 1.1 || { vectorMagnitude velocity _unit < 0.5 }) then { _hop deleteAt "MS_halt"; };
	};
	if ("MS_halt" in _hop) exitWith {
		private _dir = _hop getOrDefault ["turnDir", getDir _unit];
		private _step = bcombat_hop_turn_rate * (if ((_hop get "stepAt") >= 0) then { _hop get "stepTime" } else { (_now - (_hop get "turnAt")) min diag_deltaTime min 0.05 });
		_dir = _dir + ((([(_unit getDir _dest) - (_hop get "moveOff"), _dir] call MS_angle) min _step) max -_step);
		_hop set ["turnDir", (_dir + 360) mod 360];
		_hop set ["turnAt", _now];
		_unit setVectorDir [sin _dir, cos _dir, 0];
	};
	// He stands: turned at the shipped rate of a man at rest, and asked to run a little before he faces the spot. The first
	// stride comes 0.3 s after it is asked for, time for 90 degrees.
	if (_hop getOrDefault ["MS_mode", ""] == "turn" && { !("MS_left" in _hop) }) exitWith {
		if ((_hop get "animAt") >= 0 && { vectorMagnitude velocity _unit >= 0.5 }) exitWith { _hop set ["MS_left", true]; };
		private _dir = _hop getOrDefault ["turnDir", getDir _unit];
		private _diff = [(_unit getDir _dest) - (_hop get "moveOff"), _dir] call MS_angle;
		private _step = (300 * ((_now - (_hop get "turnAt")) min diag_deltaTime min 0.05)) min 12;
		_dir = _dir + ((_diff min _step) max -_step);
		_hop set ["turnDir", (_dir + 360) mod 360];
		_hop set ["turnAt", _now];
		_unit setVectorDir [sin _dir, cos _dir, 0];
		if ((_hop get "animAt") < 0 && { abs _diff <= 75 }) then { [_unit, _hop, _dist, _now] call bcombat_fnc_hop_play; };
	};
	// The shipped steering turns the shorter way. For the other one it is shown a point to that side until he is half round.
	private _side = _taken select 3;
	if (_side != 0) then {
		private _dir = _hop getOrDefault ["turnDir", getDir _unit];
		if (abs ([_unit getDir _dest, _dir] call MS_angle) > 100) then {
			_dest = (getPosASL _unit) vectorAdd [10 * sin (_dir + 90 * _side), 10 * cos (_dir + 90 * _side), 0];
			_dist = 10;
			_last = false;
		} else { _hop set ["MS_side", 0]; };
	};
	[_unit, _hop, _dest, _dist, _last, _now] call MS_ship_steer;
};

// While he comes round, the distance to the spot may grow and the way ahead is the arc, not the line he faces along. The
// shipped look-ahead is shortened to 0.9 m for a man on a route who faces off his aim; the same rule serves here.
MS_ship_tick = bcombat_fnc_hop_tick;
bcombat_fnc_hop_tick = {
	params ["_hop"];
	if ((_hop get "result") == "" && { (_hop get "braking") == "" }) then {
		private _unit = _hop get "unit";
		if ("MS_mode" in _hop && { !("MS_came" in _hop) }) then {
			private _dest = (_hop get "path") select (_hop get "leg");
			private _dist = _unit distance2D _dest;
			private _off = abs ([(_unit getDir _dest) - (_hop get "moveOff"), getDir _unit] call MS_angle);
			if ("MS_halt" in _hop || { _off > 15 }) then {
				_hop set ["aim", _dest];
				_hop set ["minDist", _dist];
				_hop set ["progDist", _dist];
				_hop set ["progT", time];
			} else { _hop deleteAt "aim"; _hop set ["MS_came", true]; };
		};
		// Stop out of the stride he is in. The crouched stop asked of an upright runner carries him 2.1 m on, the upright
		// one 0.85 m, from a sprint 1.1 m (blend.sqf, gaits.sqf).
		if ("MS_mode" in _hop || { "MS_up" in _hop }) then {
			private _a = toLowerANSI (animationState _unit);
			if (_a find "amovperc" == 0 && { currentWeapon _unit == primaryWeapon _unit }) then {
				_hop set ["stop", "AmovPercMstpSrasWrflDnon"];
				_hop set ["slide", [0.85, 1.09] select (_a find "meva" >= 0)];
			} else { { _hop set [["stop", "slide"] select _forEachIndex, _x]; } forEach (_hop get "MS_stop"); };
		};
	};
	_this call MS_ship_tick;
	// He ends crouched: ask for it as soon as he brakes, and MOVE carries it out when it is his again.
	if (("MS_mode" in _hop || { "MS_up" in _hop }) && { (_hop get "braking") != "" } && { !("MS_down" in _hop) }) then {
		_hop set ["MS_down", true];
		private _unit = _hop get "unit";
		_unit setUnitPosWeak "Middle";
		_unit setVariable ["bcombat_stance", "Middle"];
		_unit playMove "AmovPknlMstpSrasWrflDnon";
	};
};

// The shipped look-ahead is the usual slide and a metre. A stop asked for shortly before his next step takes hold one step
// later (blend.sqf), so the longest way to a halt is 1.24 m crouched and 1.63 m upright. The prototype looks over that and
// the step in which the obstacle came into view.
MS_ship_check = bcombat_fnc_hop_check;
bcombat_fnc_hop_check = {
	params ["_unit", "_hop"];
	if !("MS_mode" in _hop || { "MS_up" in _hop }) exitWith { _this call MS_ship_check };
	private _slide = _hop get "slide";
	_hop set ["slide", [0.82, 1.42] select ((toLowerANSI animationState _unit) find "amovperc" == 0)];
	private _why = _this call MS_ship_check;
	_hop set ["slide", _slide];
	_why
};
