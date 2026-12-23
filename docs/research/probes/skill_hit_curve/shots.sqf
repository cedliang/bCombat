// Appended to the fire-effect study's common.sqf by fire_shots.py. It observes: one row for every round of the lanes'
// riflemen, with the soldier's state at that moment and where the round went. It gives no order.
FES_say = { diag_log text _this };

// Every frame: when did his stance, his eyes' height and Arma's suppression last change?
FES_track = {
	{
		private _s = _x get "subject";
		if (isNull _s) then { continue };
		private _m = _x getOrDefaultCall ["fes", { createHashMapFromArray [["stance", stance _s], ["stanceT", -99], ["z", 9], ["zT", -99], ["moveT", -99], ["sup", []], ["shots", []], ["last", -99], ["pass", -99], ["pos", getPosASL _s], ["near", []]] }, true];
		private _st = stance _s;
		if (_st != (_m get "stance")) then { _m set ["stance", _st]; _m set ["stanceT", time]; };
		private _z = ((eyePos _s) select 2) - ((getPosASL _s) select 2);
		// His eyes rise or sink faster than 0.25 m/s.
		if (abs (_z - (_m get "z")) > 0.25 * (diag_deltaTime max 0.001)) then { _m set ["zT", time]; };
		_m set ["z", _z];
		private _p = getPosASL _s;
		if (_p distance (_m get "pos") > 0.3 * (diag_deltaTime max 0.001)) then { _m set ["moveT", time]; };
		_m set ["pos", _p];
		private _q = _m get "sup";
		_q pushBack [time, getSuppression _s];
		while { ((_q select 0) select 0) < time - 1 } do { _q deleteAt 0 };
		private _n = _m get "near";
		_n pushBack [time, _z, _s weaponDirection primaryWeapon _s];
		while { ((_n select 0) select 0) < time - 1 } do { _n deleteAt 0 };
	} forEach FE_lanes;
};

FES_clear = { params ["_from", "_to", "_s", "_e"]; (lineIntersectsSurfaces [_from, _to, _s, _e, true, 1, "FIRE", "GEOM"]) isEqualTo [] };

FES_shot = {
	params ["_u", "_weapon", "", "_mode", "_ammo", "", "_b"];
	if (isNil "FE_t0" || { isNull _b } || { _weapon != primaryWeapon _u }) exitWith {};
	private _lane = _u getVariable ["FE_lane", createHashMap];
	private _m = _lane getOrDefault ["fes", createHashMap];
	if (_m isEqualTo createHashMap) exitWith {};
	private _e = (_lane get "enemies") select 0;
	private _v = velocity _b;
	private _from = getPosASL _b;
	private _d = (aimPos _e) vectorDiff _from;
	private _dh = vectorMagnitude [_d select 0, _d select 1, 0];
	private _hx = ((_v select 0) atan2 (_v select 1)) - ((_d select 0) atan2 (_d select 1));
	if (_hx > 180) then { _hx = _hx - 360 };
	if (_hx < -180) then { _hx = _hx + 360 };
	private _k = -(getNumber (configFile >> "CfgAmmo" >> _ammo >> "airFriction"));
	private _tf = ((exp (_k * _dh)) - 1) / (_k * (vectorMagnitude _v));
	private _hz = ((_v select 2) atan2 (vectorMagnitude [_v select 0, _v select 1, 0])) - (((_d select 2) + 0.5 * 9.81 * _tf * _tf) atan2 _dh);
	private _eye = eyePos _u;
	private _near = _m get "near";
	private _heights = _near apply { _x select 1 };
	private _then = _near select 0;
	{ if ((_x select 0) <= time - 0.25) then { _then = _x }; } forEach _near;
	private _slew = acos (((vectorNormalized (_then select 2)) vectorDotProduct (vectorNormalized (_u weaponDirection _weapon))) min 1);
	// result: 0 nothing recorded, 1 the target first, 2 his barrier, 3 another object, 4 the target after something else, 5 ground
	private _rec = [time - FE_t0, [_u] call FE_level, getSuppression _u, selectMax ((_m get "sup") apply { _x select 1 }), _u skill "aimingAccuracy",
		["PRONE", "CROUCH", "STAND"] find (stance _u), ["AUTO", "UP", "MIDDLE", "DOWN"] find (toUpper (unitPos _u)), animationState _u,
		time - (_m get "stanceT"), time - (_m get "zT"), time - (_m get "moveT"), _m get "z", time - (_m get "last"), time - (_m get "pass"),
		[0, 1] select ([_eye, eyePos _e, _u, _e] call FES_clear), [0, 1] select ([_eye, aimPos _e, _u, _e] call FES_clear),
		[0, 1] select ([_from, _from vectorAdd ((vectorNormalized _v) vectorMultiply 6), _u, _b] call FES_clear),
		_hx * 17.4533, _hz * 17.4533, 0, -1, (_mode select [0, 3]) + str count _mode,
		[0, 1] select (!isNil { _u getVariable "bcombat_suppress_burst" }), [_u] call FE_task, currentCommand _u,
		["", "T"] select (assignedTarget _u isEqualTo _e), (_from select 2) - ((getPosASL _u) select 2),
		(selectMax _heights) - (selectMin _heights), _slew * 17.4533, count _near];
	_m set ["last", time];
	(_m get "shots") pushBack _rec;
	_b setVariable ["FES", [_rec, _e, _lane get "barrier", _from]];
	_b addEventHandler ["HitPart", {
		params ["_b", "_hit", "", "_pos"];
		(_b getVariable ["FES", []]) params [["_rec", []], ["_e", objNull], ["_bar", objNull], ["_from", [0, 0, 0]]];
		if (_rec isEqualTo []) exitWith {};
		private _now = _rec select 19;
		if (_hit isEqualTo _e) exitWith { if (_now in [0, 2, 3, 5]) then { _rec set [19, [4, 1] select (_now == 0)] } };
		if (_now == 0) then {
			_rec set [19, if (isNull _hit) then { 5 } else { [3, 2] select (_hit isEqualTo _bar) }];
			if (_pos isEqualType [] && { count _pos == 3 }) then { _rec set [20, _pos distance _from] };
		};
	}];
};

FES_makeLane = FE_makeLane;
FE_makeLane = {
	private _lane = _this call FES_makeLane;
	private _s = _lane get "subject";
	_s addEventHandler ["FiredMan", { call FES_shot }];
	_s addEventHandler ["Suppressed", {
		private _m = ((_this select 0) getVariable ["FE_lane", createHashMap]) getOrDefault ["fes", createHashMap];
		if (_m isNotEqualTo createHashMap) then { _m set ["pass", time] };
	}];
	_lane
};

FES_frame = FE_frame;
FE_frame = { call FES_frame; call FES_track; };

FES_emit = FE_emit;
FE_emit = {
	private _lane = _this select 0;
	private _shots = (_lane getOrDefault ["fes", createHashMap]) getOrDefault ["shots", []];
	{
		private _r = _x apply { if (_x isEqualType 0) then { (_x min 9999) toFixed 3 } else { [_x, "-"] select (_x isEqualTo "") } };
		(format ["[FES] shot lane=%1 cell=%2 v=%3", _lane get "id", _lane get "cell", _r joinString ","]) call FES_say;
	} forEach _shots;
	_this call FES_emit;
};
