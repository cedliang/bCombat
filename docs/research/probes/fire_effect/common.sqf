// Lane machinery shared by the fire-effect probes. Everything here observes, except the scripted rounds,
// which are the stimulus. No measurement feeds a soldier's decision.
//
// A lane: one west subject behind a low concrete barrier (Land_CncBarrier_F 1.3 m in front, as in
// bench_covering_fire), facing north, COMBAT/YELLOW, no damage. One or more east soldiers at the lane's range
// north of him, standing in the open, no damage, PATH locked. FE_t0 is the wave clock; bins are FE_binLen s.

FE_binLen = 5;
FE_bAirK = 0.0009;      // B_65x39_Caseless airFriction (CfgAmmo), for the drop allowance
FE_bSpeed = 800;
FE_lanes = [];
FE_rounds = [];         // [bullet, rec] still in flight
FE_isBCombat = isClass (configFile >> "CfgPatches" >> "bcombat");
// Only the west subjects are bCombat soldiers. The east foes are the stimulus and must behave alike in both arms.
if (FE_isBCombat) then { bcombat_allowed_sides = [west] };

// bCombat arm: count the danger-queue causes that feed the level besides Suppressed, per lane and bin: an
// explosion (cause 4) within 30 m, and a hit (cause 2).
if (FE_isBCombat && { isNil "FE_origQueueAll" }) then {
	FE_origQueueAll = bcombat_fnc_process_danger_queue;
	bcombat_fnc_process_danger_queue = {
		params ["_unit", "_queue"];
		private _lane = _unit getVariable ["FE_lane", createHashMap];
		if (!isNil "FE_t0" && { (_lane getOrDefault ["subject", objNull]) isEqualTo _unit }) then {
			{
				private _c = _x param [0, -1];
				if (_c == 4 && { _unit distance (_x param [1, [0, 0, 0]]) <= 30 }) then { [_lane, 18] call FE_addBin };
				if (_c == 2) then { [_lane, 19] call FE_addBin };
			} forEach _queue;
		};
		_this call FE_origQueueAll
	};
};

FE_row = {
	params ["_kind", "_pairs"];
	diag_log text format ["[FE] %1 %2", _kind, (_pairs apply { format ["%1=%2", _x select 0, _x select 1] }) joinString " "];
};

FE_level = {
	params ["_u"];
	if (FE_isBCombat) then { _u getVariable ["bcombat_suppression_level", 0] } else { -1 }
};

FE_task = {
	params ["_u"];
	if (FE_isBCombat) then { ((_u getVariable ["bcombat_task", []]) param [1, ""]) select [12] } else { "" }
};

FE_newBins = {
	params ["_n"];
	private _bins = [];
	// shots hits near nearSum samples levelSum supSum prone crouch stand expHead expChest sent hitsSubj burst
	// ownCover elsewhere foreign explosionNear hitDanger
	for "_i" from 1 to _n do { _bins pushBack [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] };
	_bins
};

FE_binOf = {
	params ["_lane"];
	(floor ((time - FE_t0) / FE_binLen)) max 0 min ((count (_lane get "bins")) - 1)
};

FE_addBin = {
	params ["_lane", "_field", ["_value", 1]];
	private _bin = (_lane get "bins") select ([_lane] call FE_binOf);
	_bin set [_field, (_bin select _field) + _value];
};

// One lane. _origin [x, y]; _foes [[dx, class, role], ...] at _range north, role "target" (never fires),
// "shooter" (engages the subject on its own) or "forced" (fires only when the probe forces it). Every foe has
// Arma's suppression off, so the stimulus does not depend on the subject's fire. Returns the lane HashMap.
FE_makeLane = {
	params ["_id", "_origin", "_range", "_foes", "_cell", "_nBins", ["_subjectClass", "B_Soldier_F"], ["_withBarrier", true]];
	private _o = [_origin select 0, _origin select 1, 0];
	private _g = createGroup [west, true];
	private _s = _g createUnit [_subjectClass, _o, [], 0, "CAN_COLLIDE"];
	_s setPosATL _o;
	_s setDir 0;
	_s allowDamage false;
	_s allowFleeing 0;
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	private _bar = objNull;
	if (_withBarrier) then {
		_bar = createVehicle ["Land_CncBarrier_F", _o vectorAdd [0, 1.3, 0], [], 0, "CAN_COLLIDE"];
		_bar setDir 0;
	};
	private _eg = createGroup [east, true];
	private _enemies = [];
	{
		_x params ["_dx", "_class", "_role"];
		private _e = _eg createUnit [_class, _o vectorAdd [_dx, _range, 0], [], 0, "CAN_COLLIDE"];
		_e setPosATL (_o vectorAdd [_dx, _range, 0]);
		_e setDir 180;
		_e allowDamage false;
		_e allowFleeing 0;
		_e disableAI "PATH";
		_e setUnitPos "UP";
		_e disableAI "SUPPRESSION";
		_e setVariable ["FE_role", _role];
		_enemies pushBack _e;
	} forEach _foes;
	_eg setBehaviour "COMBAT";
	_eg setCombatMode (["BLUE", "YELLOW"] select ((_foes findIf { (_x select 2) == "shooter" }) >= 0));
	private _lane = createHashMapFromArray [
		["id", _id], ["cell", _cell], ["range", _range], ["subject", _s], ["enemies", _enemies], ["barrier", _bar],
		["origin", _o], ["bins", [_nBins] call FE_newBins], ["queue", []], ["rounds", []], ["start", getPosASL _s],
		["maxDisp", 0], ["firstShot", -1], ["shotTimes", []]
	];
	_s setVariable ["FE_lane", _lane];
	{ _x setVariable ["FE_lane", _lane] } forEach _enemies;

	_s addEventHandler ["FiredMan", {
		params ["_u", "_weapon", "", "", "", "", "_bullet"];
		private _lane = _u getVariable ["FE_lane", createHashMap];
		if (isNil "FE_t0") exitWith {};
		if (_weapon == "Throw") exitWith { _lane set ["throws", (_lane getOrDefault ["throws", 0]) + 1] };
		if (_weapon != primaryWeapon _u) exitWith {};
		[_lane, 0] call FE_addBin;
		if ((_lane get "firstShot") < 0) then { _lane set ["firstShot", time - FE_t0] };
		(_lane get "shotTimes") pushBack (round ((time - FE_t0) * 10));
		if (!isNull _bullet) then {
			// Where his round first strikes: an east soldier (a hit), his own barrier, or anything else.
			_bullet setVariable ["FE_sid", _lane get "id"];
			_bullet addEventHandler ["HitPart", {
				params ["_b", "_hit", "_owner", "_pos"];
				if (_b getVariable ["FE_struck", false]) exitWith {};
				_b setVariable ["FE_struck", true];
				private _lid = _b getVariable ["FE_sid", ""];
				private _lane = (FE_lanes select { (_x get "id") == _lid }) param [0, createHashMap];
				if (_lane isEqualTo createHashMap || { isNil "FE_t0" }) exitWith {};
				private _field = switch (true) do {
					case (_owner isNotEqualTo (_lane get "subject")): { 17 };
					case (_hit isKindOf "CAManBase" && { side group _hit == east }): { 1 };
					case (!isNull _hit && { _hit == (_lane get "barrier") }): { 15 };
					default { 16 };
				};
				[_lane, _field] call FE_addBin;
				private _dumps = _lane getOrDefault ["dumps" + str _field, 0];
				if (_dumps < 2) then {
					_lane set ["dumps" + str _field, _dumps + 1];
					private _at = [-1, -1];
					if (_pos isEqualType [] && { count _pos == 3 }) then {
						_at = [_pos distance (getPosASL ((_lane get "enemies") select 0)), _pos distance (eyePos (_lane get "subject"))];
					};
					["sstrike", [["lane", _lane get "id"], ["t", (time - FE_t0) toFixed 2], ["field", _field], ["hit", typeOf _hit],
						["owner", if (_owner isEqualType objNull) then { typeOf _owner } else { "?" }], ["fromEnemy", (_at select 0) toFixed 1], ["fromSubject", (_at select 1) toFixed 1]]] call FE_row;
				};
			}];
		};
	}];
	_s addEventHandler ["Suppressed", {
		params ["_u", "_distance", "_shooter", "_instigator", "_ammo"];
		private _lane = _u getVariable ["FE_lane", createHashMap];
		if (isNil "FE_t0") exitWith {};
		[_lane, 2] call FE_addBin;
		[_lane, 3, _distance] call FE_addBin;
		if (!isNull _ammo) then {
			private _rec = _ammo getVariable ["FE_rec", []];
			if (_rec isNotEqualTo []) then { _rec set [5, _distance]; _rec set [6, time] };
		};
	}];
	_s addEventHandler ["Hit", {
		params ["_u"];
		private _lane = _u getVariable ["FE_lane", createHashMap];
		_lane set ["hitEH", (_lane getOrDefault ["hitEH", 0]) + 1];
	}];
	// Rounds the shooters fire themselves (real-shooter lanes): count them and track their pass.
	{
		_x addEventHandler ["FiredMan", {
			params ["_e", "_weapon", "", "", "", "", "_bullet"];
			private _lane = _e getVariable ["FE_lane", createHashMap];
			if (isNil "FE_t0" || { isNull _bullet } || { _weapon == "Throw" }) exitWith {};
			[_lane, 12] call FE_addBin;
			[_lane, _bullet, "real"] call FE_track;
		}];
	} forEach _enemies;
	FE_lanes pushBack _lane;
	_lane
};

FE_reveal = {
	params ["_lane"];
	private _s = _lane get "subject";
	{ _s reveal [_x, 4]; _x reveal [_s, 4] } forEach (_lane get "enemies");
};

// Track a round in flight: closest approach to the subject's eyes (point to frame segment), impact point.
// rec: [lane id, sent t, mode, min distance, impact distance, Suppressed distance, Suppressed t, aim offset,
//       sup before, level before, sup 0.6 s after, level 0.6 s after, bCombat penalty of the window]
FE_track = {
	params ["_lane", "_b", "_mode", ["_offset", -1]];
	private _s = _lane get "subject";
	private _rec = [_lane get "id", time - FE_t0, _mode, 9999, -1, -1, -1, _offset, getSuppression _s, [_s] call FE_level, -1, -1, -1];
	[_rec, _s] spawn {
		params ["_rec", "_s"];
		private _t = time + 0.6;
		waitUntil { time >= _t };
		_rec set [10, getSuppression _s];
		_rec set [11, [_s] call FE_level];
		if (FE_isBCombat) then {
			private _w = _s getVariable ["bcombat_bullet_last_window", []];
			if (count _w >= 6 && { (_w select 0) >= time - 0.7 }) then { _rec set [12, _w select 5] };
		};
	};
	_b setVariable ["FE_rec", _rec];
	_b setVariable ["FE_last", getPosASL _b];
	_b addEventHandler ["HitPart", {
		params ["_b", "_hit", "", "_pos"];
		private _rec = _b getVariable ["FE_rec", []];
		if (_rec isEqualTo [] || { (_rec select 4) >= 0 }) exitWith {};
		private _lane = (FE_lanes select { (_x get "id") == (_rec select 0) }) param [0, createHashMap];
		private _s = _lane getOrDefault ["subject", objNull];
		if (!isNull _s) then { _rec set [4, _pos distance (eyePos _s)] };
		if (_hit == _s) then { [_lane, 13] call FE_addBin };
	}];
	FE_rounds pushBack [_b, _rec, _s];
	(_lane get "rounds") pushBack _rec;
};

FE_segDist = {
	params ["_a", "_b", "_q"];
	private _ab = _b vectorDiff _a;
	private _t = (((_q vectorDiff _a) vectorDotProduct _ab) / ((_ab vectorDotProduct _ab) max 1e-6)) max 0 min 1;
	_q distance (_a vectorAdd (_ab vectorMultiply _t))
};

// A scripted 6.5 mm round from the lane's first enemy towards the subject. _miss: metres from his eyes,
// perpendicular to the line of fire at a random angle from his right, over his head, to his left; or "cover":
// the barrier's face, 0.75 m up.
FE_fire = {
	params ["_lane", "_miss", ["_theta", -1]];
	private _s = _lane get "subject";
	private _e = (_lane get "enemies") select 0;
	isNil {
		private _eye = eyePos _s;
		private _src = eyePos _e;
		private _aim = if (_miss isEqualType "") then {
			private _bar = _lane get "barrier";
			if (isNull _bar) then {
				// No barrier: the ground 1.3 m in front of him.
				(AGLToASL ((_lane get "origin") vectorAdd [0, 1.3, 0])) vectorAdd [0, 0, 0.05]
			} else {
				// Half way up the barrier's face.
				private _p = getPosASL _bar;
				private _ground = getTerrainHeightASL _p;
				private _top = (_bar modelToWorldWorld [0, 0, ((boundingBoxReal _bar) select 1) select 2]) select 2;
				[_p select 0, _p select 1, _ground + 0.5 * (_top - _ground)]
			}
		} else {
			private _d = vectorNormalized (_eye vectorDiff _src);
			private _r = vectorNormalized (_d vectorCrossProduct [0, 0, 1]);
			private _up = _r vectorCrossProduct _d;
			private _th = [random 180, _theta] select (_theta >= 0);
			_eye vectorAdd (((_r vectorMultiply (cos _th)) vectorAdd (_up vectorMultiply (sin _th))) vectorMultiply _miss)
		};
		private _dir = vectorNormalized (_aim vectorDiff _src);
		private _from = _src vectorAdd (_dir vectorMultiply 1.2);
		private _hd = _from distance2D _aim;
		private _t = ((exp (FE_bAirK * _hd)) - 1) / (FE_bAirK * FE_bSpeed);
		_aim = _aim vectorAdd [0, 0, 0.5 * 9.81 * _t * _t];
		_dir = vectorNormalized (_aim vectorDiff _from);
		private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
		_b setPosASL _from;
		_b setShotParents [_e, _e];
		_b setVectorDirAndUp [_dir, [0, 0, 1]];
		_b setVelocity (_dir vectorMultiply FE_bSpeed);
		[_lane, 12] call FE_addBin;
		[_lane, _b, "script", [_miss, -2] select (_miss isEqualType "")] call FE_track;
	};
};

// Every frame: due scripted rounds, and the closest approach of rounds in flight.
FE_frame = {
	if (isNil "FE_t0") exitWith {};
	private _now = time - FE_t0;
	{
		private _q = _x get "queue";
		while { _q isNotEqualTo [] && { ((_q select 0) select 0) <= _now } } do {
			private _r = _q deleteAt 0;
			[_x, _r select 1, _r param [2, -1]] call FE_fire;
		};
	} forEach FE_lanes;
	private _keep = [];
	{
		_x params ["_b", "_rec", "_s"];
		if (!isNull _b) then {
			private _p = getPosASL _b;
			private _last = _b getVariable ["FE_last", _p];
			private _ahead = _p vectorAdd ((velocity _b) vectorMultiply 0.04);
			private _d = ([_last, _ahead, eyePos _s] call FE_segDist);
			if (_d < (_rec select 3)) then { _rec set [3, _d] };
			_b setVariable ["FE_last", _p];
			_keep pushBack _x;
		};
	} forEach FE_rounds;
	FE_rounds = _keep;
};

// Every 0.5 s: posture, exposure, suppression, movement, per bin.
FE_sample = {
	{
		private _lane = _x;
		private _s = _lane get "subject";
		if (isNull _s) then { continue };
		private _bin = (_lane get "bins") select ([_lane] call FE_binOf);
		_bin set [4, (_bin select 4) + 1];
		_bin set [5, (_bin select 5) + ([_s] call FE_level)];
		_bin set [6, (_bin select 6) + getSuppression _s];
		private _st = stance _s;
		private _k = ["PRONE", "CROUCH", "STAND"] find _st;
		if (_k >= 0) then { _bin set [7 + _k, (_bin select (7 + _k)) + 1] };
		private _e = (_lane get "enemies") select 0;
		private _eye = eyePos _e;
		if ((lineIntersectsSurfaces [_eye, eyePos _s, _s, _e, true, 1, "FIRE", "GEOM"]) isEqualTo []) then { _bin set [10, (_bin select 10) + 1] };
		private _chest = (getPosASL _s) vectorAdd [0, 0, [1.0, 0.35] select (_st == "PRONE")];
		if ((lineIntersectsSurfaces [_eye, _chest, _s, _e, true, 1, "FIRE", "GEOM"]) isEqualTo []) then { _bin set [11, (_bin select 11) + 1] };
		if (FE_isBCombat && { !isNil { _s getVariable "bcombat_suppress_burst" } }) then { _bin set [14, (_bin select 14) + 1] };
		_lane set ["maxDisp", (_lane get "maxDisp") max ((getPosASL _s) distance2D (_lane get "start"))];
	} forEach FE_lanes;
};

// One line per lane and bin, one per round, one summary per lane.
FE_emit = {
	params ["_lane", ["_extra", []]];
	private _s = _lane get "subject";
	private _id = _lane get "id";
	{
		_x params ["_shots", "_hits", "_near", "_nearSum", "_n", "_lv", "_sup", "_pr", "_cr", "_stn", "_eh", "_ec", "_sent", "_struckHim", "_burst",
			"_own", "_else", "_foreign", "_d4", "_d2"];
		["bin", [["lane", _id], ["cell", _lane get "cell"], ["bin", _forEachIndex], ["shots", _shots], ["hits", _hits],
			["near", _near], ["nearD", [-1, (_nearSum / (_near max 1)) toFixed 2] select (_near > 0)], ["sent", _sent], ["hitS", _struckHim],
			["n", _n], ["level", (_lv / (_n max 1)) toFixed 1], ["sup", (_sup / (_n max 1)) toFixed 3],
			["prone", _pr], ["crouch", _cr], ["stand", _stn], ["expHead", _eh], ["expChest", _ec], ["burst", _burst],
			["ownCover", _own], ["elsewhere", _else], ["foreign", _foreign], ["d4", _d4], ["d2", _d2]]] call FE_row;
	} forEach (_lane get "bins");
	{
		_x params ["", "_t", "_mode", "_min", "_imp", "_supD", "_supT", "_off", "_sup0", "_lv0", "_sup1", "_lv1", "_pen"];
		["round", [["lane", _id], ["cell", _lane get "cell"], ["t", _t toFixed 2], ["mode", _mode], ["aim", _off],
			["pass", _min toFixed 2], ["impact", _imp toFixed 2], ["supD", _supD toFixed 2], ["sup0", _sup0 toFixed 3],
			["sup1", _sup1 toFixed 3], ["lv0", _lv0], ["lv1", _lv1], ["pen", _pen]]] call FE_row;
	} forEach (_lane get "rounds");
	// The subject's rifle rounds, in tenths of a second, at most 120 to a line.
	private _st = _lane get "shotTimes";
	for "_k" from 0 to (count _st - 1) step 120 do {
		["shots", [["lane", _id], ["cell", _lane get "cell"], ["t", ((_st select [_k, 120]) apply { str _x }) joinString ","]]] call FE_row;
	};
	["lane", [["lane", _id], ["cell", _lane get "cell"], ["range", _lane get "range"], ["disp", (_lane get "maxDisp") toFixed 1],
		["first", (_lane get "firstShot") toFixed 1], ["alive", alive _s], ["ammo", _s ammo primaryWeapon _s],
		["mags", count magazines _s], ["unitPos", unitPos _s], ["cmd", currentCommand _s], ["throws", _lane getOrDefault ["throws", 0]],
		["hitEH", _lane getOrDefault ["hitEH", 0]], ["barrier", !isNull (_lane get "barrier")],
		["skill", (skill _s) toFixed 2], ["aimAcc", (_s skill "aimingAccuracy") toFixed 2],
		["bskill", if (FE_isBCombat) then { _s getVariable ["bcombat_skill", -1] } else { -1 }]] + _extra] call FE_row;
};

FE_clear = {
	{
		private _lane = _x;
		{ if (!isNull _x) then { deleteVehicle _x } } forEach ([_lane get "subject", _lane get "barrier"] + (_lane get "enemies"));
	} forEach FE_lanes;
	FE_lanes = [];
	FE_rounds = [];
};
