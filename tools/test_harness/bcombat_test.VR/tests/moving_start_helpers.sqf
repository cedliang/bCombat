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
	_u setVariable ["BCT_msFrom", getPosATL _u];
	_u setVariable ["BCT_msSteady", [time, 999]];
};

// True once he has run at his gait's pace for a second, 6 m from where he began, with his body along a steady course.
// Arma lets a soldier with a cap of 4 m/s sprint now and then. _anyPace is for a test that does not care.
BCT_msSteady = {
	params ["_u", ["_anyPace", false]];
	(BCT_msGaits get (_u getVariable "BCT_msGait")) params ["", "", "", "", "_lo", "_hi"];
	if (_hi == 0) exitWith { [_u] call BCT_msStands };
	if (_anyPace) then { _lo = 2.5; _hi = 6; };
	(_u getVariable "BCT_msSteady") params ["_since", "_course"];
	private _speed = vectorMagnitude velocity _u;
	private _now = [0, 0, 0] getDir velocity _u;
	private _off = [3, 10] select _anyPace;
	if (_speed < _lo || { _speed > _hi } || { cos (_now - getDir _u) < cos 8 } || { cos (_now - _course) < cos _off }) exitWith {
		_u setVariable ["BCT_msSteady", [time, _now]];
		false
	};
	time - _since >= 1 && { _u distance2D (_u getVariable "BCT_msFrom") > 6 }
};

// The same for one who stands. A soldier who is aware, but not in combat, goes into an idle animation as soon as he
// stands with his rifle up, so the other two are put out of it by hand.
BCT_msStands = {
	params ["_u"];
	private _anim = toLowerANSI animationState _u;
	private _gait = _u getVariable "BCT_msGait";
	private _idle = _anim find "aidlperc" == 0;
	(_u getVariable "BCT_msSteady") params ["_since"];
	if (_gait == "idle") exitWith {
		if (!_idle) then { _u setVariable ["BCT_msSteady", [time, 0]]; };
		_idle && { time - _since > 1 }
	};
	if (_gait == "kneel" && { _anim find "amovpercmstpsraswrfldnon_amovpknl" == 0 }) exitWith { true };
	if (_idle && { time - _since > 1 }) then {
		_u switchMove "AmovPercMstpSrasWrflDnon";
		_u setVariable ["BCT_msSteady", [time, 0]];
	};
	if (_anim != "amovpercmstpsraswrfldnon" || { time - _since <= 0.1 }) exitWith { false };
	if (_gait == "kneel") then { _u setUnitPosWeak "MIDDLE"; _u playMoveNow "AmovPknlMstpSrasWrflDnon"; };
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
