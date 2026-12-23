// Can a soldier whom Arma's alarm holds in COMBAT plan a long stretch of his MOVE route, and keep walking it?
// Nine squads per mission, 2 km apart, each on a MOVE waypoint 500 m north. An opponent shows himself 80 m ahead for
// 6 s and the leader is told (reveal 4). Then he lies down inside a ring of walls 250 m ahead and 70 m to the side,
// alive and known, so the alarm stays up for minutes. The probe watches each soldier it treats every frame.
//
// Case: order-arms[-stimulus[-who]]
//   order     AWARE or COMBAT: what the squad is ordered into before the alarm (combatBehaviour of the units).
//   arms      dot-separated, cycled over the nine squads (shifted by the rotation):
//             control  nothing; the same moments are recorded as virtual events
//             aware    the merged strides' treatment: AWARE borrowed if ordered COMBAT, until the first path or 1 s
//             ac       AUTOCOMBAT off (if on), plus AWARE borrowed if ordered COMBAT, until the first path or 1 s;
//                      given back on the next frame after the path
//             accb     the same, given back inside the PathCalculated handler itself
//             acnb     AUTOCOMBAT off only, never a borrowed AWARE, until the first path or 1 s
//             ac3      as ac, but for 3 s whatever happens
//             acl25    as ac, but a leader more than 25 m ahead of his followers' centre is left alone (a leash)
//             acl50    the same at 50 m
//             domove   no behaviour change: doMove to the squad's waypoint for a leader who has stood 3 s, again every
//                      3 s while he stands (what v1.25's recovery routine did)
//   stimulus  none, round (a near miss), hit (a round into him, no harm) or view (a second opponent stands up 60 m
//             ahead of him for 6 s). Given to a walking leader 1.5 s after he sets off from a treated stop.
//   who       leader (default) or all: followers standing 2 s away from their place get the same treatment.
// --param: seconds a leader must have stood before a treatment (default 6).
// Every second each squad also records how far its leader is ahead of his followers' centre, along the route, and
// how far his nearest follower is.
(_case splitString "-") params ["_order", "_armList", ["_stim", "none"], ["_who", "leader"]];
private _arms = _armList splitString ".";
private _thr = [6, parseNumber _param] select (_param != "");
AS_T0 = time;

AS_restore = {
	params ["_u", "_ev"];
	if ("tEnd" in _ev) exitWith {};
	_ev set ["tEnd", time - (_ev get "t0")];
	if (_ev get "acOff") then { _u enableAI "AUTOCOMBAT" };
	if ((_ev get "borrowed") && { combatBehaviour _u == "AWARE" }) then { _u setCombatBehaviour "COMBAT" };
	_ev set ["behRestore", (behaviour _u) call AS_behCode];
};

AS_start = {
	params ["_u", "_rec", "_role", "_stood"];
	private _arm = _rec get "arm";
	private _ev = createHashMapFromArray [
		["t0", time], ["k", _u getVariable "AS_k"], ["role", _role], ["arm", _arm], ["pos0", getPosATL _u],
		["order0", (combatBehaviour _u) call AS_behCode], ["beh0", (behaviour _u) call AS_behCode],
		["alarm0", (combatBehaviour group _u) call AS_behCode], ["wp0", _u distance2D (_rec get "wp")],
		["edMode", (expectedDestination _u) param [1, ""]], ["edDist", _u distance2D ((expectedDestination _u) param [0, getPosATL _u])],
		["stood", _stood], ["paths", []], ["beh", []], ["lastB", -9], ["acOff", false], ["borrowed", false],
		["marks", []], ["gotPath", false], ["ac0", _u checkAIFeature "AUTOCOMBAT"]
	];
	switch (_arm) do {
		case "control": { _ev set ["tEnd", 0] };
		case "domove": { _u doMove (_rec get "wp"); _ev set ["tEnd", 0] };
		case "aware": {
			if (combatBehaviour _u == "COMBAT") then { _u setCombatBehaviour "AWARE"; _ev set ["borrowed", true] };
		};
		case "acnb": {
			if (_u checkAIFeature "AUTOCOMBAT") then { _u disableAI "AUTOCOMBAT"; _ev set ["acOff", true] };
		};
		default {
			if (_u checkAIFeature "AUTOCOMBAT") then { _u disableAI "AUTOCOMBAT"; _ev set ["acOff", true] };
			if (combatBehaviour _u == "COMBAT") then { _u setCombatBehaviour "AWARE"; _ev set ["borrowed", true] };
		};
	};
	_ev set ["behNow", (behaviour _u) call AS_behCode];
	_ev set ["alarmNow", (combatBehaviour group _u) call AS_behCode];
	_u setVariable ["AS_ev", _ev];
	(_rec get "events") pushBack _ev;
	_ev
};

AS_emit = {
	params ["_ev", "_rec"];
	_ev set ["closed", true];
	private _p0 = _ev get "pos0";
	([["kind", "ev"], ["arm", _ev get "arm"], ["cell", _rec get "i"], ["k", _ev get "k"], ["role", _ev get "role"],
		["t0", ((_ev get "t0") - AS_T0) call AS_r], ["stood", (_ev get "stood") call AS_r],
		["order0", _ev get "order0"], ["beh0", _ev get "beh0"], ["alarm0", _ev get "alarm0"], ["ac0", _ev get "ac0"],
		["behNow", _ev get "behNow"], ["alarmNow", _ev get "alarmNow"], ["edMode", _ev get "edMode"], ["edDist", (_ev get "edDist") call AS_r],
		["wp0", (_ev get "wp0") call AS_r], ["tEnd", (_ev getOrDefault ["tEnd", -1]) call AS_r], ["gotPath", _ev get "gotPath"],
		["behRestore", _ev getOrDefault ["behRestore", -1]], ["beh", (_ev get "beh") select [0, 6]],
		["paths", (_ev get "paths") select [0, 5]], ["marks", _ev get "marks"],
		["startAt", (_ev getOrDefault ["startAt", -1]) call AS_r], ["stopAt", (_ev getOrDefault ["stopAt", -1]) call AS_r],
		["stopDisp", (_ev getOrDefault ["stopDisp", -1]) call AS_r], ["stopProg", (_ev getOrDefault ["stopProg", -1]) call AS_r],
		["stim", _ev getOrDefault ["stim", ""]], ["stimAt", (_ev getOrDefault ["stimAt", -1]) call AS_r],
		["stimOut", _ev getOrDefault ["stimOut", []]], ["acEnd", _ev getOrDefault ["acEnd", -1]]
	]) call MX_row;
};

private _recs = [];
for "_i" from 0 to 8 do {
	private _pos = [_i] call AS_cell;
	private _arm = _arms select ((_i + _rotation) mod (count _arms));
	private _g = [_pos, 6, _order] call AS_squad;
	private _s = [[_i] call AS_park] call AS_enemy;
	private _v = [([_i] call AS_park) vectorAdd [0, 15, 0]] call AS_enemy;
	private _hidePos = _pos vectorAdd [70, 250, 0];
	private _walls = [_hidePos] call AS_ring;
	private _rec = createHashMapFromArray [["i", _i], ["arm", _arm], ["g", _g], ["s", _s], ["v", _v], ["wp", _pos vectorAdd [0, 500, 0]],
		["hide", _hidePos], ["walls", _walls], ["events", []], ["paths", []], ["alarmLog", []], ["lastAlarm", -9],
		["stims", 0], ["pos", _pos], ["start", []], ["coh", []]];
	private _l = leader _g;
	if (_stim == "hit") then {
		_l allowDamage true;
		_l addEventHandler ["HandleDamage", { 0 }];
	};
	{
		_x setVariable ["AS_rec", _rec];
		_x setVariable ["AS_k", _forEachIndex];
		_x setVariable ["AS_still", [time, getPosATL _x, true]];
		_x addEventHandler ["PathCalculated", {
			params ["_u", "_path"];
			private _rec = _u getVariable "AS_rec";
			if (isNil "_rec" || { "stop" in _rec }) exitWith {};
			private _len = _path call AS_pathLen;
			private _end = if (_path isEqualTo []) then { getPosATL _u } else { _path select -1 };
			private _ev = _u getVariable "AS_ev";
			private _inWin = !isNil "_ev" && { !("tEnd" in _ev) };
			(_rec get "paths") pushBack [(time - AS_T0) call AS_r, _u getVariable "AS_k", (behaviour _u) call AS_behCode,
				_len call AS_r, (_end distance2D (_rec get "wp")) call AS_r, [0, 1] select _inWin];
			if (!isNil "_ev" && { !("closed" in _ev) }) then {
				(_ev get "paths") pushBack [(time - (_ev get "t0")) call AS_r, _len call AS_r, (behaviour _u) call AS_behCode];
				if (_inWin) then {
					_ev set ["gotPath", true];
					if ((_ev get "arm") == "accb") then { [_u, _ev] call AS_restore };
				};
			};
		}];
	} forEach units _g;
	_rec set ["start", (units _g) apply { getPosATL _x }];
	_recs pushBack _rec;

	_rec set ["h", [{
		params ["_args", "_h"];
		_args params ["_rec", "_thr", "_stim", "_who"];
		private _g = _rec get "g";
		if ("stop" in _rec || { isNull _g }) exitWith { [_h] call CBA_fnc_removePerFrameHandler };
		private _alarm = (combatBehaviour _g) call AS_behCode;
		if (_alarm != (_rec get "lastAlarm")) then {
			(_rec get "alarmLog") pushBack [(time - AS_T0) call AS_r, _alarm];
			_rec set ["lastAlarm", _alarm];
		};
		if (!("armed" in _rec)) exitWith {};
		// Cohesion, once a second: the leader's lead over his followers' centre along the route, and his nearest man.
		private _l = leader _g;
		private _mates = (units _g) select { alive _x && { _x != _l } };
		private _ahead = 0;
		if (_mates isNotEqualTo []) then {
			private _c = [0, 0, 0];
			{ _c = _c vectorAdd (getPosATL _x) } forEach _mates;
			_c = _c vectorMultiply (1 / count _mates);
			_ahead = (_c distance2D (_rec get "wp")) - (_l distance2D (_rec get "wp"));
			if (time >= (_rec getOrDefault ["nextCoh", 0])) then {
				_rec set ["nextCoh", time + 1];
				private _near = selectMin (_mates apply { _x distance2D _l });
				(_rec get "coh") pushBack [_ahead, _near, _l distance2D _c];
			};
		};
		{
			private _u = _x;
			if (!alive _u) then { continue };
			private _still = _u getVariable "AS_still";
			private _spd = vectorMagnitude velocity _u;
			if (_spd > 0.3 || { _u distance2D (_still select 1) > 1 }) then {
				private _armed = (_still select 2) || { _u distance2D (_u getVariable ["AS_lastEvPos", [0, 0, 0]]) > 3 };
				_still = [time, getPosATL _u, _armed];
				_u setVariable ["AS_still", _still];
			};
			private _role = ["follower", "leader"] select (_u == leader _g);
			private _ev = _u getVariable "AS_ev";
			private _open = !isNil "_ev" && { !("tEnd" in _ev) };
			if (!_open && { _still select 2 } && { currentCommand _u == "MOVE" } && { combatBehaviour _g == "COMBAT" }
				&& { _role == "leader" || { _who == "all" } }) then {
				private _stood = time - (_still select 0);
				private _ed = expectedDestination _u;
				private _arm = _rec get "arm";
				private _ok = if (_role == "leader") then {
					_stood >= ([_thr, 3] select (_arm == "domove"))
						&& { !(_arm in ["acl25", "acl50"]) || { _ahead <= ([50, 25] select (_arm == "acl25")) } }
				} else {
					_arm != "domove" &&
					_stood >= 2 && { (_ed param [1, ""]) == "FORMATION PLANNED" } && { _u distance2D (_ed select 0) > 3 }
				};
				if (_ok) then {
					[_u, _rec, _role, _stood] call AS_start;
					_still set [2, false];
					_u setVariable ["AS_lastEvPos", getPosATL _u];
					// v1.25 re-issued the move every 3 s for as long as he stood.
					if (_arm == "domove") then { _u setVariable ["AS_still", [time, getPosATL _u, true]] };
				};
			};
		} forEach units _g;

		{
			private _ev = _x;
			if ("closed" in _ev) then { continue };
			private _u = (_rec get "units") select (_ev get "k");
			private _dt = time - (_ev get "t0");
			if (!alive _u || { _dt > 30 }) then { [_ev, _rec] call AS_emit; continue };
			if (!("tEnd" in _ev)) then {
				private _limit = [1, 3] select ((_ev get "arm") == "ac3");
				if (((_ev get "gotPath") && { (_ev get "arm") != "ac3" }) || { _dt > _limit }) then { [_u, _ev] call AS_restore };
			};
			private _b = (behaviour _u) call AS_behCode;
			if (_b != (_ev get "lastB")) then { (_ev get "beh") pushBack [_dt call AS_r, _b]; _ev set ["lastB", _b] };
			if (!("acEnd" in _ev) && { _dt > 5 }) then { _ev set ["acEnd", _u checkAIFeature "AUTOCOMBAT"] };
			private _marks = _ev get "marks";
			if (count _marks < 6 && { _dt >= ([1, 3, 5, 10, 20, 30] select (count _marks)) }) then {
				_marks pushBack [(_u distance2D (_ev get "pos0")) call AS_r, ((_ev get "wp0") - (_u distance2D (_rec get "wp"))) call AS_r];
			};
			private _spd = vectorMagnitude velocity _u;
			if (!("startAt" in _ev)) then {
				if (_spd > 0.5) then { _ev set ["startAt", _dt] };
			} else {
				if (!("stopAt" in _ev)) then {
					if (_spd < 0.3) then {
						if (!("slowSince" in _ev)) then { _ev set ["slowSince", _dt] };
						if (_dt - (_ev get "slowSince") >= 2) then {
							_ev set ["stopAt", _ev get "slowSince"];
							_ev set ["stopDisp", _u distance2D (_ev get "pos0")];
							_ev set ["stopProg", (_ev get "wp0") - (_u distance2D (_rec get "wp"))];
						};
					} else { _ev deleteAt "slowSince" };
				};
			};
			// One stimulus per treated stop, to the leader, 1.5 s into the walk that follows.
			if (_stim != "none" && { (_ev get "role") == "leader" } && { !("stimAt" in _ev) } && { "startAt" in _ev }
				&& { !("stopAt" in _ev) } && { _dt - (_ev get "startAt") >= 1.5 } && { _spd > 0.5 } && { (_rec get "stims") < 3 }) then {
				_ev set ["stimAt", _dt];
				_ev set ["stim", _stim];
				_rec set ["stims", (_rec get "stims") + 1];
				private _s = _rec get "s";
				private _from = (AGLToASL ((_rec get "hide") getPos [6, (_rec get "hide") getDir _u])) vectorAdd [0, 0, 1.4];
				switch (_stim) do {
					case "round": { [_u, _s, _from, false] call AS_round };
					case "hit": { [_u, _s, _from, true] call AS_round };
					case "view": {
						private _v = _rec get "v";
						private _dir = getDir _u;
						private _p = _u getPos [60, _dir];
						_v setPosATL _p;
						_v setDir (_dir + 180);
						_v setUnitPos "UP";
						[{ (_this select 0) setPosATL (_this select 1) }, [_v, ([_rec get "i"] call AS_park) vectorAdd [0, 15, 0]], 6] call CBA_fnc_waitAndExecute;
					};
				};
				_ev set ["stimOut", []];
				_ev set ["stimSpd0", _spd];
			};
			if ("stimAt" in _ev) then {
				private _out = _ev get "stimOut";
				private _ds = _dt - (_ev get "stimAt");
				if (count _out < 6 && { _ds >= ([0.5, 1, 2, 3, 5, 8] select (count _out)) }) then {
					private _v = _rec get "v";
					_out pushBack [_spd call AS_r, (behaviour _u) call AS_behCode, (_u knowsAbout _v) call AS_r];
				};
			};
		} forEach (_rec get "events");
	}, 0, [_rec, _thr, _stim, _who]] call CBA_fnc_addPerFrameHandler];
	_rec set ["units", units _g];
};

// Contact: each squad sees its opponent 80 m ahead for 6 s and the leader is told. Then he hides, alive.
sleep 3;
{
	private _s = _x get "s";
	_s setPosATL ((_x get "pos") vectorAdd [20, 80, 0]);
	_s setUnitPos "UP";
	(leader (_x get "g")) reveal [_s, 4];
} forEach _recs;
sleep 6;
{
	private _s = _x get "s";
	_s setPosATL (_x get "hide");
	_s setUnitPos "DOWN";
	_x set ["armed", true];
} forEach _recs;
sleep _window;
{
	_x set ["stop", true];
	private _rec = _x;
	{ if (!("closed" in _x)) then { [_x, _rec] call AS_emit } } forEach (_x get "events");
	private _g = _x get "g";
	private _units = _x get "units";
	private _start = _x get "start";
	private _wp = _x get "wp";
	private _gain = [];
	{ _gain pushBack (((_start select _forEachIndex) distance2D _wp) - (_x distance2D _wp)) } forEach _units;
	private _l = _units select 0;
	private _paths = _x get "paths";
	([["kind", "sq"], ["arm", _x get "arm"], ["cell", _x get "i"], ["alarmLog", (_x get "alarmLog") select [0, 12]],
		["alarmEnd", (combatBehaviour _g) call AS_behCode], ["leaderGain", (_gain select 0) call AS_r],
		["meanGain", ((_gain call BIS_fnc_arithmeticMean)) call AS_r], ["minGain", (selectMin _gain) call AS_r],
		["events", count (_x get "events")], ["leaderEvents", { (_x get "role") == "leader" } count (_x get "events")],
		["ka", ((leader _g) knowsAbout (_x get "s")) call AS_r], ["nPaths", count _paths],
		["leaderSame", leader _g == _l], ["acAll", _units findIf { !(_x checkAIFeature "AUTOCOMBAT") } < 0],
		["fps", diag_fps call AS_r], ["fpsMin", diag_fpsMin call AS_r]]) call MX_row;
	// Cohesion, one row per squad: seconds sampled, seconds 25 / 50 / 100 m or more ahead, the largest lead, and the
	// lead, nearest man and distance to the centre every 10 s.
	private _coh = _x get "coh";
	private _every = [];
	for "_k" from 0 to (count _coh - 1) step 10 do { _every pushBack ((_coh select _k) apply { _x call AS_r }) };
	([["kind", "coh"], ["arm", _x get "arm"], ["cell", _x get "i"], ["n", count _coh],
		["over25", { (_x select 0) >= 25 } count _coh], ["over50", { (_x select 0) >= 50 } count _coh],
		["over100", { (_x select 0) >= 100 } count _coh],
		["aheadMax", ([-1, selectMax (_coh apply { _x select 0 })] select (_coh isNotEqualTo [])) call AS_r], ["every10", _every select [0, 16]]]) call MX_row;
	// Every path, compactly: [t, unit, behaviour, length, end to waypoint, in a treatment window].
	for "_k" from 0 to (count _paths - 1) step 40 do {
		diag_log text format ["[PATHS] %1 %2 %3", _x get "i", _x get "arm", toJSON (_paths select [_k, 40])];
	};
} forEach _recs;
sleep 0.5;
{ [(_x get "units") + [_x get "s", _x get "v"] + (_x get "walls")] call BCT_cleanup } forEach _recs;
true
