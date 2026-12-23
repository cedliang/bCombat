// One lane of the firing range, seen from the machine that owns the shooter. Compiled on the server and, for lanes
// handed over, on the Headless Client. It observes only: nothing measured here feeds a soldier's decision.
SHC_mine = [];          // lanes whose shooter is local to this machine
SHC_t0 = -1;            // start of the firing window on this machine's clock
SHC_open = false;       // window running
SHC_frames = 0; SHC_maxDt = 0; SHC_real0 = 0; SHC_sim0 = 0;
SHC_subs = ["aimingAccuracy", "aimingShake", "aimingSpeed", "spotDistance", "spotTime", "general", "courage", "reloadSpeed", "commanding", "endurance"];

// Take over a lane: write the sub-skill, start the per-frame check and the shot log.
// _desc: [id, shooter, target, wall, sub-skill, value, aimingAccuracy set besides it or -1]
SHC_watch = {
	params ["_desc"];
	_desc params ["_id", "_s", "_t", "_wall", "_sub", "_value", ["_aim", -1]];
	if (_aim >= 0) then { _s setSkill ["aimingAccuracy", _aim]; };
	// "armaSuppression" is no skill: the engine's own suppression, held at the value every frame.
	if (_sub != "armaSuppression") then { _s setSkill [_sub, _value]; };
	private _lane = createHashMapFromArray [
		["id", _id], ["s", _s], ["t", _t], ["wall", _wall], ["sub", _sub], ["value", _value], ["from", diag_frameNo + 30],
		["lo", 9], ["hi", -9], ["checks", 0], ["supMax", 0], ["supEv", 0], ["shots", []], ["pos", getPosASL _s], ["disp", 0],
		["tSeen", -1], ["tUnit", -1], ["tList", -1], ["kaFirst", -1], ["gazeFirst", -1]
	];
	_s setVariable ["SHC_lane", _lane];
	_s addEventHandler ["FiredMan", {
		params ["_u", "_weapon", "", "_mode", "_ammo", "", "_b"];
		if (!SHC_open || { _weapon != primaryWeapon _u } || { isNull _b }) exitWith {};
		private _lane = _u getVariable "SHC_lane";
		private _tgt = _lane get "t";
		private _v = velocity _b;
		private _d = (aimPos _tgt) vectorDiff (getPosASL _b);
		private _dh = vectorMagnitude [_d select 0, _d select 1, 0];
		// Angle between the round as it leaves and the line to the middle of the target, right and up positive.
		private _hx = ((_v select 0) atan2 (_v select 1)) - ((_d select 0) atan2 (_d select 1));
		if (_hx > 180) then { _hx = _hx - 360 };
		if (_hx < -180) then { _hx = _hx + 360 };
		private _vh = vectorMagnitude [_v select 0, _v select 1, 0];
		// Fall of the round over the distance, from its own speed and friction.
		private _k = -(getNumber (configFile >> "CfgAmmo" >> _ammo >> "airFriction"));
		private _tf = ((exp (_k * _dh)) - 1) / (_k * (vectorMagnitude _v));
		private _need = ((_d select 2) + 0.5 * 9.81 * _tf * _tf) atan2 _dh;
		private _hz = ((_v select 2) atan2 _vh) - _need;
		private _rec = [time - SHC_t0, _hx * 17.4533, _hz * 17.4533, 0, -1, ["PRONE", "CROUCH", "STAND"] find (stance _u), _mode];
		(_lane get "shots") pushBack _rec;
		_b setVariable ["SHC_rec", _rec];
		_b setVariable ["SHC_who", [_tgt, _lane get "wall"]];
		_b addEventHandler ["HitPart", {
			params ["_b", "_hit"];
			private _rec = _b getVariable ["SHC_rec", []];
			if (_rec isEqualTo []) exitWith {};
			(_b getVariable "SHC_who") params ["_tgt", "_wall"];
			// 0 nothing recorded, 1 target first, 2 the wall, 3 another object, 4 target after something else, 5 ground
			private _now = _rec select 3;
			if (_hit isEqualTo _tgt) exitWith {
				if (_now in [0, 2, 3, 5]) then { _rec set [3, [4, 1] select (_now == 0)]; _rec set [4, time - SHC_t0]; };
			};
			if (_now == 0) then { _rec set [3, if (isNull _hit) then { 5 } else { [3, 2] select (_hit isEqualTo _wall) }]; };
		}];
	}];
	_s addEventHandler ["Suppressed", {
		params ["_u"];
		private _lane = _u getVariable "SHC_lane";
		if (SHC_open) then { _lane set ["supEv", (_lane get "supEv") + 1]; };
	}];
	SHC_mine pushBack _lane;
};

SHC_frame = {
	if (SHC_mine isEqualTo []) exitWith {};
	if (SHC_open) then { SHC_frames = SHC_frames + 1; SHC_maxDt = SHC_maxDt max diag_deltaTime; };
	{
		private _s = _x get "s";
		if ((_x get "sub") == "armaSuppression") then { _s setSuppression (_x get "value"); };
		// The skill as the engine holds it, every frame from one second after the write.
		if (diag_frameNo >= (_x get "from") && { !isNull _s }) then {
			private _v = if ((_x get "sub") != "armaSuppression") then { _s skill (_x get "sub") } else { getSuppression _s };
			_x set ["lo", (_x get "lo") min _v];
			_x set ["hi", (_x get "hi") max _v];
			_x set ["checks", (_x get "checks") + 1];
		};
		if (SHC_open) then {
			_x set ["supMax", (_x get "supMax") max (getSuppression _s)];
			_x set ["disp", (_x get "disp") max ((getPosASL _s) distance2D (_x get "pos"))];
			if (_x get "spot" && { (_x get "tUnit") < 0 || { (_x get "tSeen") < 0 } }) then {
				// What he knows, never where the target is: known to him, when he last saw it himself, the side he believes it has.
				private _t = _x get "t";
				(_s targetKnowledge _t) params ["", "_byUnit", "_seen", "", "_side"];
				if (_seen > 0 && { (_x get "tSeen") < 0 }) then { _x set ["tSeen", time - SHC_t0]; };
				if (_byUnit && { (_x get "tUnit") < 0 }) then {
					_x set ["tUnit", time - SHC_t0];
					_x set ["kaFirst", _s knowsAbout _t];
					private _e = eyeDirection _s;
					_x set ["gazeFirst", (_e select 0) atan2 (_e select 1)];
				};
				if (_side isEqualTo (side group _t) && { (_x get "tList") < 0 }) then { _x set ["tList", time - SHC_t0]; };
			};
		};
	} forEach SHC_mine;
};
if (isNil "SHC_efh") then { SHC_efh = addMissionEventHandler ["EachFrame", { call SHC_frame }]; };

// _spot: these lanes measure when he knows of the target, so nobody is told and nobody may fire.
SHC_go = {
	params ["_spot"];
	SHC_t0 = time; SHC_real0 = diag_tickTime; SHC_frames = 0; SHC_maxDt = 0;
	{
		private _s = _x get "s";
		_x set ["spot", _spot];
		_x set ["pos", getPosASL _s];
		_x set ["ka0", _s knowsAbout (_x get "t")];
		if (!_spot) then {
			_s reveal [_x get "t", 4];
			(group _s) setCombatMode "YELLOW";
		};
	} forEach SHC_mine;
	SHC_open = true;
};

SHC_stop = {
	SHC_open = false;
	SHC_took = [time - SHC_t0, diag_tickTime - SHC_real0];
	{ (group (_x get "s")) setCombatMode "BLUE"; } forEach SHC_mine;
};

SHC_drop = { { if (local _x && { units _x isEqualTo [] }) then { deleteGroup _x } } forEach allGroups; };

// Rows go to the server's log. The RPT cuts a line near 1 kB, so shots are split.
SHC_say = { if (isServer) then { diag_log text _this } else { _this remoteExecCall ["SHC_log", 2] } };
SHC_finish = {
	params ["_wave"];
	{
		private _l = _x;
		private _s = _l get "s";
		private _t = _l get "t";
		private _shots = _l get "shots";
		private _hits = _shots select { (_x select 3) in [1, 4] };
		private _first = if (_hits isEqualTo []) then { -1 } else { selectMin (_hits apply { _x select 4 }) };
		(format ["[SHC] lane id=%1 wave=%2 set=%3 lo=%4 hi=%5 checks=%6 final=%7 shots=%8 hits=%9 firstShot=%10 firstHit=%11", _l get "id", _wave, _l get "value",
			(_l get "lo") toFixed 4, (_l get "hi") toFixed 4, _l get "checks", (if ((_l get "sub") != "armaSuppression") then { _s skillFinal (_l get "sub") } else { -1 }) toFixed 4, count _shots, count _hits,
			if (_shots isEqualTo []) then { -1 } else { ((_shots select 0) select 0) toFixed 2 }, _first toFixed 2]
		+ format [" aimSet=%17 supMax=%1 supEv=%2 disp=%3 stance=%4 tgt=%5 beh=%6 local=%7 ammo=%8 ka0=%9 ka=%10 tSeen=%11 tUnit=%12 tList=%13 kaFirst=%14 gaze=%15 bc=%16",
			(_l get "supMax") toFixed 3, _l get "supEv", (_l get "disp") toFixed 2, stance _s, stance _t, behaviour _s, local _s, _s ammo primaryWeapon _s,
			(_l get "ka0") toFixed 2, (_s knowsAbout _t) toFixed 2, (_l get "tSeen") toFixed 2, (_l get "tUnit") toFixed 2, (_l get "tList") toFixed 2,
			(_l get "kaFirst") toFixed 2, (_l get "gazeFirst") toFixed 0, _s getVariable ["bcombat_suppression_level", -1], (_s skill "aimingAccuracy") toFixed 3]) call SHC_say;
		for "_i" from 0 to (count _shots - 1) step 20 do {
			(format ["[SHC] shots id=%1 v=%2", _l get "id", ((_shots select [_i, 20]) apply {
				format ["%1:%2:%3:%4:%5:%6", (_x select 0) toFixed 2, (_x select 1) toFixed 1, (_x select 2) toFixed 1, _x select 3, _x select 5, ((_x select 6) select [0, 3]) + str count (_x select 6)]
			}) joinString ","]) call SHC_say;
		};
	} forEach SHC_mine;
	(format ["[SHC] machine wave=%1 server=%2 lanes=%3 frames=%4 sim=%5 real=%6 maxdt=%7", _wave, isServer, count SHC_mine, SHC_frames,
		(SHC_took select 0) toFixed 2, (SHC_took select 1) toFixed 2, SHC_maxDt toFixed 3]) call SHC_say;
	SHC_mine = [];
};
