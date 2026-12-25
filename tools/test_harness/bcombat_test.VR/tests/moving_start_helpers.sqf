// A soldier who is given a cover, for test_moving_start, test_upright_start and bench_moving_start. He runs north along a
// waypoint, alone in his squad, until his gait and course are steady. Or he stands there: "stand" ready with his rifle up,
// "idle" in one of Arma's idle animations, "kneel" on his way down on one knee.

// gait: [squad's speed mode, stance, speed cap, behaviour, least and highest pace in m/s]
BCT_msGaits = createHashMapFromArray [
	["sprint", ["FULL", "AUTO", -1, "AWARE", 4.7, 5.8]],
	["run", ["NORMAL", "AUTO", 4, "AWARE", 3.6, 4.3]],
	["crouch", ["NORMAL", "MIDDLE", -1, "COMBAT", 2.7, 3.1]],
	["slow", ["NORMAL", "AUTO", 3, "AWARE", 2.7, 3.3]],
	["stand", ["NORMAL", "AUTO", -1, "AWARE", 0, 0]],
	["idle", ["NORMAL", "AUTO", -1, "AWARE", 0, 0]],
	["kneel", ["NORMAL", "AUTO", -1, "AWARE", 0, 0]]
];

BCT_msRunner = {
	params ["_pos", "_gait"];
	private _u = [west, _pos] call BCT_spawnUnit;
	_u setPosATL _pos;
	_u setDir 0;
	_u allowFleeing 0;
	(group _u) setCombatMode "YELLOW";
	_u setVariable ["BCT_msGait", _gait];
	_u
};

BCT_msRun = {
	params ["_u"];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["_mode", "_stance", "_cap", "_mood"];
	private _g = group _u;
	_g setBehaviour _mood;
	_g setSpeedMode _mode;
	_u forceSpeed _cap;
	if (_stance != "AUTO") then { _u setUnitPos _stance; };
	if ((BCT_msGaits get (_u getVariable "BCT_msGait")) select 5 > 0) then { (_g addWaypoint [(getPosATL _u) vectorAdd [0, 700, 0], 0]) setWaypointType "MOVE"; };
	_u setVariable ["BCT_msWeave", [time + 6]];
	_u setVariable ["BCT_msFrom", getPosATL _u];
	_u setVariable ["BCT_msSteady", [time, 999]];
};

// True once he has run at his gait's pace for a second, 6 m from where he began, with his body along a steady course.
// Arma lets a soldier with a cap of 4 m/s sprint now and then. _anyPace is for a test that does not care.
// Now and then a runner weaves, 15 degrees to either side of his way, and Arma can keep that up for over 20 s. A slower
// step ends it, turning him straight does not: whoever has not been steady for six seconds walks for a second and a half.
BCT_msSteady = {
	params ["_u", ["_anyPace", false]];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["", "", "", "", "_lo", "_hi"];
	if (_hi == 0) exitWith { [_u] call BCT_msStands };
	if (_anyPace) then { _lo = 2.5; _hi = 6; };
	// When he is to be slowed down, or how long he walks and the speed cap he had.
	(_u getVariable "BCT_msWeave") params ["_until", "_cap"];
	if (!isNil "_cap") exitWith {
		if (time > _until) then { _u forceSpeed _cap; _u setVariable ["BCT_msWeave", [time + 6]]; };
		_u setVariable ["BCT_msSteady", [time, 999]];
		false
	};
	(_u getVariable "BCT_msSteady") params ["_since", "_course"];
	private _speed = vectorMagnitude velocity _u;
	private _now = [0, 0, 0] getDir velocity _u;
	private _off = [3, 10] select _anyPace;
	if (_speed < _lo || { _speed > _hi } || { cos (_now - getDir _u) < cos 8 } || { cos (_now - _course) < cos _off }) exitWith {
		_u setVariable ["BCT_msSteady", [time, _now]];
		if (time > _until) then {
			_u setVariable ["BCT_msWeave", [time + 1.5, getForcedSpeed _u]];
			_u forceSpeed 1.5;
		};
		false
	};
	if (time - _since < 1 || { _u distance2D (_u getVariable "BCT_msFrom") <= 6 }) exitWith { false };
	_u setVariable ["BCT_msWeave", [time + 6]];
	true
};

// The same for one who stands. A soldier who is aware, but not in combat, goes into an idle animation as soon as he
// stands with his rifle up, so the other two are put out of it by hand: for the first time after a second, from then on in
// the frame he goes into it. Arma puts him into it on a beat of 0.2 s of his own, so he then stands ready for one whole
// beat. Put out of it at any fixed interval he stands ready for what is left of the beat, and at 900 frames a second that
// is the same few hundredths of a second every time.
BCT_msStands = {
	params ["_u"];
	private _anim = toLowerANSI animationState _u;
	private _gait = _u getVariable "BCT_msGait";
	private _idle = _anim find "aidlperc" == 0;
	(_u getVariable "BCT_msSteady") params ["_since", "_mark"];
	if (_gait == "idle") exitWith {
		if (!_idle) then { _u setVariable ["BCT_msSteady", [time, 0]]; };
		_idle && { time - _since > 1 }
	};
	if (_gait == "kneel" && { _anim find "amovpercmstpsraswrfldnon_amovpknl" == 0 }) exitWith { true };
	// The mark is 0 once he has been put out of it (see BCT_msRun).
	if (_idle && { _mark == 0 || { time - _since > 1 } }) then {
		_u switchMove "AmovPercMstpSrasWrflDnon";
		_u setVariable ["BCT_msSteady", [time, 0]];
	};
	if (_anim != "amovpercmstpsraswrfldnon" || { time - _since <= 0.1 }) exitWith { false };
	// He goes down even if Arma puts him into the idle animation first, which takes him a second longer. Leave him to it.
	if (_gait == "kneel") then {
		_u setUnitPosWeak "MIDDLE";
		_u playMoveNow "AmovPknlMstpSrasWrflDnon";
		_u setVariable ["BCT_msSteady", [time + 3, 1]];
	};
	_gait == "stand"
};

// Takes the mission's hand off his pace and stance, as a cover request in a fight finds a soldier.
BCT_msFree = {
	params ["_u"];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["", "_stance"];
	_u forceSpeed -1;
	if (_stance != "AUTO") then { _u setUnitPos "AUTO"; _u setUnitPosWeak _stance; };
	(group _u) setSpeedMode "NORMAL";
};

// Metres from _pos to the nearest of the legs a takeover's check found free.
BCT_msOutside = {
	params ["_pos", "_legs"];
	private _least = 1e9;
	{
		_x params ["_a", "_b"];
		private _dx = (_b select 0) - (_a select 0);
		private _dy = (_b select 1) - (_a select 1);
		private _len2 = (_dx * _dx + _dy * _dy) max 0.0001;
		private _t = ((((_pos select 0) - (_a select 0)) * _dx + ((_pos select 1) - (_a select 1)) * _dy) / _len2) max 0 min 1;
		_least = _least min (_pos distance2D [(_a select 0) + _t * _dx, (_a select 1) + _t * _dy, 0]);
	} forEach _legs;
	_least
};

// One frame of his record: how far outside the checked ground he has been while the hop ran ("off"), and the most a step
// had beyond his pace before or after it ("jump").
BCT_msSample = {
	params ["_u", "_rec"];
	private _pos = getPosASL _u;
	private _pace = vectorMagnitude velocity _u;
	private _moved = _pos distance2D (_rec getOrDefault ["pos", _pos]);
	if (_moved > 0.001) then {
		private _jump = _moved - ((_pace max (_rec getOrDefault ["pace", _pace])) * ((time - (_rec getOrDefault ["stepAt", time - 0.2])) max 0.02));
		if (_jump > (_rec getOrDefault ["jump", 0])) then { _rec set ["jump", _jump]; };
		_rec set ["stepAt", time];
		_rec set ["pace", _pace];
	};
	_rec set ["pos", _pos];
	private _hop = _u getVariable "bcombat_hop";
	if (!isNil "_hop" && { !("hop" in _rec) }) then { _rec set ["hop", _hop]; };
	_hop = _rec get "hop";
	if (!isNil "_hop" && { "ground" in _hop } && { (_hop get "result") == "" }) then {
		private _off = [_pos, _hop get "ground"] call BCT_msOutside;
		if (_off > (_rec getOrDefault ["off", 0])) then { _rec set ["off", _off]; };
	};
};

BCT_msRestored = {
	params ["_u"];
	["MOVE", "PATH", "TARGET", "AUTOTARGET"] findIf { !(_u checkAIFeature _x) } < 0
		&& { getForcedSpeed _u == -1 }
		&& { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } }
};

// The orders of a soldier's cover moves: how, and why so.
BCT_msNotes = { params ["_u"]; (([_u] call BCT_ownerEntries) select { (_x select 2) == "moving" }) apply { [_x select 4, _x select 5] } };

BCT_msAskCover = {
	params ["_u", "_rec"];
	[_u] call BCT_msFree;
	if ("before" in _rec) then { [_u, _rec] call (_rec get "before"); };
	if ("stanceOrder" in _rec) then { _u setUnitPos (_rec get "stanceOrder"); };
	private _dir = getDir _u + (_rec get "bearing");
	private _goal = (getPosATL _u) vectorAdd [(_rec get "dist") * sin _dir, (_rec get "dist") * cos _dir, 0];
	_goal set [2, 0];
	_rec set ["goal", _goal];
	_rec set ["asked", time];
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
	_rec set ["accepted", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _rec getOrDefault ["meta", createHashMap]], objNull, "incoming fire"]] call bcombat_fnc_task_set];
};

// Runs a batch side by side: each soldier is asked once he is steady and followed for _seconds after it. "before" is done to
// him in the frame of the request, ahead of it. "act" is done to
// him 0.2 s after the start of his hop, or after its first stride where "actFrom" is "runAt".
// Returns the records of those who were given their cover. Whoever was not is one failure here, and has no "goal": there
// is nothing more to ask about him.
BCT_msRunBatch = {
	params ["_recs", "_seconds"];
	{ [_x get "unit"] call BCT_msRun; _x set ["phase", 0]; _x set ["born", time]; } forEach _recs;
	BCT_msBatch = [_recs, _seconds];
	private _eh = addMissionEventHandler ["EachFrame", {
		BCT_msBatch params ["_recs", "_seconds"];
		{
			private _rec = _x;
			private _u = _rec get "unit";
			switch (_rec get "phase") do {
				case 0: {
					if ([_u, true] call BCT_msSteady) then { [_u, _rec] call BCT_msAskCover; _rec set ["phase", 1]; };
					if (time - (_rec get "born") > 20) then { _rec set ["phase", 2]; };
				};
				case 1: {
					// Under fire until he is there, so that he does not get up at once.
					_u setVariable ["bcombat_suppression_time", time];
					[_u, _rec] call BCT_msSample;
					private _hop = _rec get "hop";
					if (!isNil "_hop") then {
						if ("act" in _rec && { !("acted" in _rec) } && { (_hop get (_rec getOrDefault ["actFrom", "start"])) >= 0 } && { time - (_hop get (_rec getOrDefault ["actFrom", "start"])) >= 0.2 }) then { [_u, _rec] call (_rec get "act"); _rec set ["acted", time]; };
						if ((_hop get "result") != "") then {
							if !("ended" in _rec) then { _rec set ["ended", time]; };
							if (stance _u == "CROUCH") then { _rec set ["low", true]; };
							if !("miss" in _rec) then { if (time - (_rec get "ended") > 0.2) then { _rec set ["miss", _u distance2D (_rec get "goal")]; }; };
						};
					};
					if (time - (_rec get "asked") >= _seconds) then { _rec set ["phase", 2]; };
				};
			};
		} forEach _recs;
	}];
	[{ (_recs findIf { (_x get "phase") < 2 }) < 0 }, 45, 0.1] call BCT_waitUntil;
	removeMissionEventHandler ["EachFrame", _eh];
	private _given = _recs select { _x getOrDefault ["accepted", false] };
	{ [format ["%1: %2 (speed=%3 anim=%4 body=%5 course=%6 steady=%7)", _x get "label",
		["not prepared, he never stood or ran as asked and was given no cover", "the cover move was refused"] select ("asked" in _x),
		vectorMagnitude velocity (_x get "unit"), animationState (_x get "unit"), getDir (_x get "unit"), [0, 0, 0] getDir velocity (_x get "unit"), (_x get "unit") getVariable "BCT_msSteady"]] call BCT_fail; } forEach (_recs select { !(_x getOrDefault ["accepted", false]) });
	_given
};
