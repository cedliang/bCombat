// Direct hops (checkpoint roadmap C3): short straight moves driven by animation instead of the engine's movement
// planner. Under close fire the planner can hold a soldier in place whatever it is told (the Layer-2 hold, roadmap
// C3); an animation is not subject to it. An animation also sees nothing: it runs through walls, poles and
// squadmates (VR probes, December 2026). So a hop runs only over ground bcombat_fnc_hop_probe cleared, watches the
// path ahead while running, and brakes and hands back to the engine on anything unexpected.
//
// Use: bcombat_fnc_hop_probe (a dry run, no side effects) -> bcombat_fnc_hop_start -> poll the record's "result"
// ("" while running) -> on anything but "arrived", the caller decides what the engine does next. A caller may pass
// its own arrival test to bcombat_fnc_hop_start; the hop then ends "arrived" as soon as that test holds (the cover
// task passes the test its doMove would end on), and otherwise on the spot.

// Straight-line length a hop may cover, in metres.
bcombat_hop_min_dist = 1.5;
bcombat_hop_max_dist = 8.0;
// The run must begin within this many seconds of the start. Leaving an AI idle animation takes ~1.8 s (probe).
bcombat_hop_start_time = 3.0;
// Once running, a hop that gains less than 0.35 m in this many seconds has stalled.
bcombat_hop_stall_time = 1.2;
// Orders, eligibility, the path ahead and stalls are checked at this interval; arrival and steering every frame.
bcombat_hop_check_interval = 0.08;

// Gaits: [stance, [[rifle run, rifle stop], [pistol run, pistol stop]], run speed m/s, stop slide m, capsule heights].
// Speeds and slides measured in VR (December 2026): the stop animation carries the soldier this far past the brake.
bcombat_hop_gaits = createHashMapFromArray [
	["crouch", ["Middle", [["AmovPknlMrunSrasWrflDf", "AmovPknlMstpSrasWrflDnon"], ["AmovPknlMrunSrasWpstDf", "AmovPknlMstpSrasWpstDnon"]], 2.9, 0.6, [0.3, 0.8, 1.3]]],
	["upright", ["Up", [["AmovPercMrunSrasWrflDf", "AmovPercMstpSrasWrflDnon"], ["AmovPercMrunSrasWpstDf", "AmovPercMstpSrasWpstDnon"]], 3.9, 0.85, [0.3, 0.8, 1.3, 1.7]]]
];
// [moves class, animation] -> whether that skeleton has the state, so a modded soldier without it never hops.
bcombat_hop_anim_cache = createHashMap;

bcombat_fnc_hop_active = {
	params [["_unit", objNull, [objNull]]];
	!isNull _unit && { !isNil { _unit getVariable "bcombat_hop" } }
};

// The stance the running hop holds, else "".
bcombat_fnc_hop_stance = {
	params [["_unit", objNull, [objNull]]];
	private _hop = _unit getVariable "bcombat_hop";
	if (isNil "_hop") exitWith { "" };
	_hop get "stance"
};

// True when a man other than _unit stands in the lane from _fromASL to _toASL (and _halfWidth past its end), _halfWidth
// either side of the line. Rays are not enough: a man who has gone prone lies under them (C3-3 missed one in 4 of 10
// runs), and an animation runs straight through a man.
bcombat_fnc_hop_man_in_lane = {
	params ["_unit", "_fromASL", "_toASL", ["_halfWidth", 0.6]];

	private _len = _fromASL distance2D _toASL;
	if (_len < 0.01) exitWith { false };
	private _fwd = [((_toASL select 0) - (_fromASL select 0)) / _len, ((_toASL select 1) - (_fromASL select 1)) / _len, 0];
	private _mid = [((_fromASL select 0) + (_toASL select 0)) / 2, ((_fromASL select 1) + (_toASL select 1)) / 2];
	private _men = _mid nearEntities [["CAManBase"], _len / 2 + _halfWidth * 2];
	(_men findIf {
		if (_x == _unit || { !alive _x }) then { false } else {
			private _rel = (getPosASL _x) vectorDiff _fromASL;
			private _along = (_rel select 0) * (_fwd select 0) + (_rel select 1) * (_fwd select 1);
			private _lat = (_rel select 0) * (_fwd select 1) - (_rel select 1) * (_fwd select 0);
			_along > 0 && { _along < _len + _halfWidth } && { abs _lat < _halfWidth }
		}
	}) >= 0
};

// Fail-closed geometry for a straight hop from where _unit stands to _toASL. Returns "" when clear, else what blocks
// it. _heights are the capsule's ray heights above the ground.
bcombat_fnc_hop_path_clear = {
	params ["_unit", "_toASL", "_heights"];

	private _fromASL = getPosASL _unit;
	private _dist2D = _fromASL distance2D _toASL;
	if (_dist2D < bcombat_hop_min_dist) exitWith { "too short" };
	if (_dist2D > bcombat_hop_max_dist) exitWith { "too far" };
	if (abs ((_toASL select 2) - (_fromASL select 2)) > 1.2) exitWith { "height" };
	if (surfaceIsWater _fromASL || { surfaceIsWater _toASL }) exitWith { "water" };

	// Both ends on the terrain itself: a floor, bridge, pier or rock under either end needs the engine's pathing.
	private _fromTZ = getTerrainHeightASL _fromASL;
	private _toTZ = getTerrainHeightASL _toASL;
	if (abs ((_fromASL select 2) - _fromTZ) > 0.35 || { abs ((_toASL select 2) - _toTZ) > 0.35 }) exitWith { "off terrain" };

	private _underRoof = false;
	{
		private _hits = lineIntersectsSurfaces [
			[_x select 0, _x select 1, (_x select 2) + 0.5], [_x select 0, _x select 1, (_x select 2) + 12],
			_unit, objNull, true, 2, "GEOM", "FIRE"
		];
		if ((_hits findIf { ((_x select 2) isKindOf "Building") || { (_x select 3) isKindOf "Building" } }) >= 0) exitWith {
			_underRoof = true;
		};
	} forEach [_fromASL, _toASL];
	if (_underRoof) exitWith { "under roof" };

	// Every metre: no water, no step or ledge.
	private _steps = (ceil _dist2D) max 2;
	private _dx = (_toASL select 0) - (_fromASL select 0);
	private _dy = (_toASL select 1) - (_fromASL select 1);
	private _samples = [];
	private _prevZ = _fromTZ;
	private _groundWhy = "";
	for "_i" from 1 to _steps do {
		private _sx = (_fromASL select 0) + _dx * _i / _steps;
		private _sy = (_fromASL select 1) + _dy * _i / _steps;
		if (surfaceIsWater [_sx, _sy]) exitWith { _groundWhy = "water"; };
		private _tz = getTerrainHeightASL [_sx, _sy];
		if (abs (_tz - _prevZ) > 0.45) exitWith { _groundWhy = "slope"; };
		_prevZ = _tz;
		_samples pushBack [_sx, _sy, _tz];
	};
	if (_groundWhy != "") exitWith { _groundWhy };

	// The stop slides on a little, and an animation passes through a man standing there.
	if (((nearestObjects [ASLToAGL _toASL, ["CAManBase"], 0.8]) findIf { _x != _unit && { alive _x } }) >= 0) exitWith { "destination occupied" };
	if ([_unit, _fromASL, _toASL] call bcombat_fnc_hop_man_in_lane) exitWith { "man in the way" };

	// A capsule of rays 0.1 m apart across the shoulders: a pole or trunk thinner than the gap between the
	// prototype's three lanes (0.42 m) passed it, and an animation runs straight through one (probe).
	private _fwd = [_dx / _dist2D, _dy / _dist2D, 0];
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _blocked = false;
	{
		private _lat = _right vectorMultiply _x;
		private _sXY = [_fromASL select 0, _fromASL select 1, 0] vectorAdd _lat;
		private _eXY = [_toASL select 0, _toASL select 1, 0] vectorAdd _lat;
		private _sZ = getTerrainHeightASL _sXY;
		private _eZ = getTerrainHeightASL _eXY;
		{
			if ((lineIntersectsSurfaces [
				[_sXY select 0, _sXY select 1, _sZ + _x], [_eXY select 0, _eXY select 1, _eZ + _x], _unit, objNull, true, 1, "GEOM", "NONE"
			]) isNotEqualTo []) exitWith { _blocked = true; };
		} forEach _heights;
		if (_blocked) exitWith {};
	} forEach [0, -0.1, 0.1, -0.2, 0.2, -0.3, 0.3];
	if (_blocked) exitWith { "obstacle" };

	// Looking down at each sample: a thin rail or tabletop can lie between the capsule's heights.
	if ((_samples findIf {
		private _hits = lineIntersectsSurfaces [_x vectorAdd [0, 0, 1.5], _x vectorAdd [0, 0, -0.3], _unit, objNull, true, 1, "GEOM", "FIRE"];
		_hits isNotEqualTo [] && { ((_hits select 0 select 0) select 2) > (_x select 2) + 0.35 }
	}) >= 0) exitWith { "low obstacle" };

	if !([_toASL, _unit] call bcombat_fnc_cover_pos_clear) exitWith { "destination" };
	""
};

// Dry run: may _unit hop to _destAGL now? Changes nothing. Returns a plan whose "why" is "" when the hop may start
// and names the obstacle otherwise. _gait "" picks one from the mission's stance order.
bcombat_fnc_hop_probe = {
	params [["_unit", objNull, [objNull]], ["_destAGL", [], [[]]], ["_gait", "", [""]]];

	private _plan = createHashMapFromArray [["why", ""]];
	private _why = call {
		if (!bcombat_allow_direct_hop) exitWith { "disabled" };
		if (isNull _unit || { _destAGL isEqualTo [] }) exitWith { "no position" };
		if (!local _unit) exitWith { "remote" };
		if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { "not eligible" };
		if (!isNull objectParent _unit) exitWith { "vehicle" };
		if ([_unit] call bcombat_fnc_hop_active) exitWith { "already hopping" };
		// A hop switches off MOVE and PATH for its duration, so the soldier must be free to move at all.
		if !([_unit] call bcombat_fnc_can_reposition) exitWith { "cannot reposition" };
		if !(_unit checkAIFeature "ANIM") exitWith { "animation locked" };
		if (damage _unit >= 0.5 || { (_unit getHitPointDamage "hitLegs") >= 0.5 }) exitWith { "wounded" };

		// The mission's stance order: bCombat's own weak stance does not count.
		private _missionStance = toUpper (unitPos _unit);
		if (_missionStance == toUpper (_unit getVariable ["bcombat_stance", ""])) then { _missionStance = "AUTO"; };
		if (_missionStance == "DOWN") exitWith { "mission stance" };
		if (_gait == "") then { _gait = ["crouch", "upright"] select (_missionStance == "UP"); };
		private _spec = bcombat_hop_gaits getOrDefault [_gait, []];
		if (_spec isEqualTo []) exitWith { "no gait" };
		_spec params ["_stance", "_anims", "_speed", "_slide", "_heights"];

		// A mission speed cap below the gait's speed stays the mission's.
		private _cap = getForcedSpeed _unit;
		if (_cap >= 0 && { _cap < _speed }) exitWith { "speed cap" };

		private _weapon = currentWeapon _unit;
		private _pair = switch (true) do {
			case (_weapon != "" && { _weapon == primaryWeapon _unit }): { _anims select 0 };
			case (_weapon != "" && { _weapon == handgunWeapon _unit }): { _anims select 1 };
			default { [] };
		};
		if (_pair isEqualTo []) exitWith { "weapon" };

		// Only from a plain movement or idle state: an action (healing, a ladder, a mission animation) owns the body.
		private _state = toLowerANSI (animationState _unit);
		if !((_state select [0, 4]) in ["amov", "aidl"]) exitWith { "busy animation" };
		private _moves = getText (configOf _unit >> "moves");
		if ((_pair findIf {
			private _key = _moves + "/" + _x;
			private _ok = bcombat_hop_anim_cache get _key;
			if (isNil "_ok") then {
				_ok = isClass (configFile >> _moves >> "States" >> _x);
				bcombat_hop_anim_cache set [_key, _ok];
			};
			!_ok
		}) >= 0) exitWith { "no animation" };

		private _toASL = AGLToASL _destAGL;
		private _geo = [_unit, _toASL, _heights] call bcombat_fnc_hop_path_clear;
		if (_geo != "") exitWith { _geo };

		_plan set ["dest", _toASL];
		_plan set ["from", getPosASL _unit];
		_plan set ["at", time];
		_plan set ["gait", _gait];
		_plan set ["stance", _stance];
		_plan set ["move", _pair select 0];
		_plan set ["stop", _pair select 1];
		_plan set ["weapon", _weapon];
		_plan set ["speed", _speed];
		_plan set ["slide", _slide];
		_plan set ["dist", (getPosASL _unit) distance2D _toASL];
		""
	};
	_plan set ["why", _why];
	_plan
};

// Starts a hop from a plan bcombat_fnc_hop_probe passed. A plan older than half a second, or one the soldier has
// moved away from, is probed again first. Returns the hop record: the caller polls its "result", "" while the hop
// runs. A hop that could not start comes back with the reason already in "result".
// _arrive, [code, args], is the caller's own arrival test, run as ([unit] + args) call code with each throttled
// check: true ends the hop as "arrived" before the spot (a cover move stops once in cover, as its doMove would).
bcombat_fnc_hop_start = {
	if (canSuspend) exitWith { [bcombat_fnc_hop_start, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_plan", createHashMap, [createHashMap]], ["_arrive", [], [[]]]];

	if (
		(_plan getOrDefault ["why", "no plan"]) == ""
		&& { time - (_plan get "at") > 0.5 || { (getPosASL _unit) distance2D (_plan get "from") > 0.3 } }
	) then {
		_plan = [_unit, ASLToAGL (_plan get "dest"), _plan get "gait"] call bcombat_fnc_hop_probe;
	};
	private _why = _plan getOrDefault ["why", "no plan"];
	if (_why == "") then {
		_why = switch (true) do {
			case (!local _unit): { "remote" };
			case (!alive _unit): { "dead" };
			case ([_unit] call bcombat_fnc_hop_active): { "already hopping" };
			default { "" };
		};
	};
	if (_why != "") exitWith { createHashMapFromArray [["result", _why]] };

	private _speedCap = getForcedSpeed _unit;
	// MOVE and PATH off is what frees the soldier from the planner. Speed 20 keeps the vanilla danger fallback's
	// Stop_to_fire (which acts only on an uncapped soldier) from pinning him, as it does for the cover doMove.
	[_unit, "bcombat_hop_ai_state", ["MOVE", "PATH"], _speedCap < 0, 20] call bcombat_fnc_save_ai_state;
	if (_speedCap < 0) then { _unit forceSpeed 20; };
	_unit setUnitPosWeak (_plan get "stance");
	_unit setVariable ["bcombat_stance", _plan get "stance"];

	private _now = time;
	private _dist = _plan get "dist";
	private _hop = createHashMapFromArray [
		["unit", _unit],
		["dest", _plan get "dest"],
		["dist", _dist],
		["move", _plan get "move"],
		["stop", _plan get "stop"],
		["weapon", _plan get "weapon"],
		["stance", _plan get "stance"],
		["slide", _plan get "slide"],
		["start", _now],
		["deadline", _now + bcombat_hop_start_time + 1.5 * _dist / (_plan get "speed") + 0.5],
		["animAt", -1],
		["runAt", -1],
		["progPos", getPosASL _unit],
		["progT", _now],
		["minDist", _dist],
		["aligned", false],
		["nextCheck", 0],
		["lastPlay", -1],
		// What the soldier was doing, so that a new order given during the hop shows.
		["preCmd", currentCommand _unit],
		["preDest", (expectedDestination _unit) param [0, []]],
		["arrive", _arrive],
		["result", ""],
		["eh", -1],
		["pfh", -1]
	];
	_unit setVariable ["bcombat_hop", _hop];
	// Chain the run cycle, but only once it has begun: an idle ending during the turn must not start it early.
	_hop set ["eh", _unit addEventHandler ["AnimDone", {
		params ["_u"];
		private _h = _u getVariable "bcombat_hop";
		if (!isNil "_h" && { local _u } && { (_h get "animAt") >= 0 }) then {
			_h set ["lastPlay", time];
			_u playMove (_h get "move");
		};
	}]];
	// Per frame and unscheduled: arrival and steering must not wait on a busy script scheduler, where the
	// prototype's 0.04 s loop overran the spot and lagged its look-ahead.
	_hop set ["pfh", [bcombat_fnc_hop_tick, 0, _hop] call CBA_fnc_addPerFrameHandler];
	_unit setVariable ["bcombat_debug_last_move", ["direct hop", _now]];
	[{ format ["bcombat_fnc_hop_start() - unit=%1 dist=%2 gait=%3", _hop get "unit", (_hop get "dist") toFixed 1, _hop get "stance"] }, 30] call bcombat_fnc_debug;
	_hop
};

bcombat_fnc_hop_tick = {
	params ["_hop", "_handle"];

	private _unit = _hop get "unit";
	if ((_hop get "result") != "") exitWith { [_handle] call CBA_fnc_removePerFrameHandler; };
	if (isNull _unit || { !local _unit }) exitWith { [_unit, _hop, "remote", false] call bcombat_fnc_hop_end; };
	if (!alive _unit) exitWith { [_unit, _hop, "dead", false] call bcombat_fnc_hop_end; };

	private _now = time;
	private _dest = _hop get "dest";
	private _dist = _unit distance2D _dest;
	private _minDist = (_hop get "minDist") min _dist;
	_hop set ["minDist", _minDist];

	// Brake one slide short so the stop animation ends on the spot; brake too once he has passed it close by. A caller's
	// arrival test (bcombat_fnc_hop_check) usually ends the hop before either.
	if (_dist <= (_hop get "slide") || { _dist < 1.2 && { _dist > _minDist + 0.1 } }) exitWith {
		[_unit, _hop, "arrived"] call bcombat_fnc_hop_end;
	};

	// Steer with a dead band, and not at all in the last 1.2 m, where a small offset would swing him round.
	private _diff = (((_unit getDir _dest) - (getDir _unit) + 540) mod 360) - 180;
	if (_dist > 1.2) then {
		if (_hop get "aligned") then {
			if (abs _diff > 8) then { _hop set ["aligned", false]; };
		} else {
			if (abs _diff <= 2) then {
				_hop set ["aligned", true];
			} else {
				private _maxStep = (420 * (diag_deltaTime min 0.05)) max 1;
				_unit setDir ((getDir _unit) + ((_diff min _maxStep) max -_maxStep));
			};
		};
	};
	if ((_hop get "animAt") < 0 && { abs _diff <= 35 }) then {
		_hop set ["animAt", _now];
		_hop set ["lastPlay", _now];
		_unit playMoveNow (_hop get "move");
	};

	if (_now < (_hop get "nextCheck")) exitWith {};
	_hop set ["nextCheck", _now + bcombat_hop_check_interval];
	private _why = [_unit, _hop, _dist] call bcombat_fnc_hop_check;
	if (_why != "") then { [_unit, _hop, _why] call bcombat_fnc_hop_end; };
};

// The throttled checks of a running hop. Returns "" to go on, else why it must end.
bcombat_fnc_hop_check = {
	params ["_unit", "_hop", "_dist"];

	private _now = time;
	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { "not eligible" };
	if (!isNull objectParent _unit) exitWith { "vehicle" };
	// A hit to the legs mid-run hands the limp back to the engine instead of running on at full speed.
	if (!canMove _unit || { damage _unit >= 0.5 } || { (_unit getHitPointDamage "hitLegs") >= 0.5 }) exitWith { "wounded" };
	if (currentWeapon _unit != (_hop get "weapon")) exitWith { "weapon" };

	// A new order: a STOP, a move elsewhere, a hand-back to the formation, or a busy command (get in, heal...).
	private _cmd = currentCommand _unit;
	(expectedDestination _unit) params [["_extPos", []], ["_extMode", ""]];
	private _preCmd = _hop get "preCmd";
	private _preDest = _hop get "preDest";
	if (
		[_unit] call bcombat_fnc_is_command_busy
		|| { _preCmd != "STOP" && { _cmd == "STOP" } }
		|| { _preCmd == "STOP" && { _extMode == "FORMATION PLANNED" } }
		|| { _cmd == "MOVE" && { _preCmd != "MOVE" || { _preDest isNotEqualTo [] && { _extPos isNotEqualTo [] } && { _extPos distance2D _preDest > 2 } } } }
	) exitWith { "order" };
	if (_now >= (_hop get "deadline")) exitWith { "timeout" };
	private _arrive = _hop get "arrive";
	if (_arrive isNotEqualTo [] && { (_hop get "animAt") >= 0 } && {
		_arrive params ["_arriveCode", ["_arriveArgs", []]];
		(([_unit] + _arriveArgs) call _arriveCode) isEqualTo true
	}) exitWith { "arrived" };

	private _state = toLowerANSI (animationState _unit);
	private _animAt = _hop get "animAt";
	if ((_hop get "runAt") < 0 && { _animAt >= 0 } && { _state find "mrun" >= 0 || { vectorMagnitude (velocity _unit) >= 0.6 } }) then {
		_hop set ["runAt", _now];
		_hop set ["progPos", getPosASL _unit];
		_hop set ["progT", _now];
	};
	private _runAt = _hop get "runAt";
	// An animation the body cannot take (an action, a modded skeleton) would otherwise hold him here, MOVE off.
	if (_runAt < 0 && { _now - (_hop get "start") >= bcombat_hop_start_time }) exitWith { "no start" };
	if (_runAt >= 0) then {
		if (_unit distance2D (_hop get "progPos") >= 0.35) then {
			_hop set ["progPos", getPosASL _unit];
			_hop set ["progT", _now];
		};
	};
	if (_runAt >= 0 && { _now - (_hop get "progT") >= bcombat_hop_stall_time }) exitWith { "stalled" };
	if (_dist > (_hop get "minDist") + 1.0) exitWith { "overshoot" };

	// The run queue ran dry (a missed AnimDone): re-issue from a settled stop or idle, never from a transition.
	if (
		_animAt >= 0
		&& { _state find "mstp" >= 0 || { (_state select [0, 4]) == "aidl" } }
		&& { _state find "_" < 0 || { (_state select [0, 4]) == "aidl" } }
		&& { _now - (_hop get "lastPlay") >= 0.5 }
	) then {
		_hop set ["lastPlay", _now];
		_unit playMove (_hop get "move");
	};

	// The path ahead, for what moved into it since the probe (a squadmate, a vehicle): far enough to brake short
	// of it, never past the spot.
	if (_animAt < 0) exitWith { "" };
	private _look = (_dist - 0.3) min ((_hop get "slide") + 0.6);
	if (_look <= 0.3) exitWith { "" };
	private _from = getPosASL _unit;
	private _dir = _unit getDir (_hop get "dest");
	private _fwd = [sin _dir, cos _dir, 0];
	private _right = [cos _dir, -(sin _dir), 0];
	private _ahead = _from vectorAdd (_fwd vectorMultiply _look);
	private _curTZ = getTerrainHeightASL _from;
	private _aheadTZ = getTerrainHeightASL _ahead;
	if (surfaceIsWater _ahead || { abs (_aheadTZ - _curTZ) > 0.45 * (_look max 1) }) exitWith { "terrain" };
	if ([_unit, _from, _ahead] call bcombat_fnc_hop_man_in_lane) exitWith { "blocked" };
	private _blocked = false;
	{
		private _s = _from vectorAdd (_right vectorMultiply _x);
		private _e = _ahead vectorAdd (_right vectorMultiply _x);
		{
			if ((lineIntersectsSurfaces [
				[_s select 0, _s select 1, _curTZ + _x], [_e select 0, _e select 1, _aheadTZ + _x], _unit, objNull, true, 1, "GEOM", "NONE"
			]) isNotEqualTo []) exitWith { _blocked = true; };
		} forEach [0.5, 1.1];
		if (_blocked) exitWith {};
	} forEach [0, -0.25, 0.25];
	["", "blocked"] select _blocked
};

// True when a stop animation may be played on _unit: an AI on foot still in its body. Not for a player (Zeus
// remote control included), the incapacitated (the medical animation owns the body), or one in a vehicle.
bcombat_fnc_hop_may_brake = {
	params ["_unit"];
	local _unit
		&& { alive _unit }
		&& { !isPlayer _unit }
		&& { isNull (remoteControlled _unit) }
		&& { isNull objectParent _unit }
		&& { lifeState _unit in ["HEALTHY", "INJURED"] }
};

// Ends _hop once: removes its handlers, brakes when allowed and asked, and gives MOVE, PATH and speed back. Every
// ending brakes unless it cannot: a soldier handed back mid-run keeps running with no order (and runs on the spot
// for over a second under a fresh doMove), probe December 2026.
bcombat_fnc_hop_end = {
	params ["_unit", "_hop", "_result", ["_brake", true]];

	if ((_hop get "result") != "") exitWith {};
	_hop set ["result", _result];
	_hop set ["endedAt", time];
	if (!isNull _unit) then { _hop set ["endPos", getPosASL _unit]; };
	if (!isNull _unit) then { _unit setVariable ["bcombat_hop", nil]; };
	private _ehId = _hop get "eh";
	if (_ehId >= 0 && { !isNull _unit }) then { _unit removeEventHandler ["AnimDone", _ehId]; };
	private _pfh = _hop get "pfh";
	if (_pfh >= 0) then { [_pfh] call CBA_fnc_removePerFrameHandler; };
	if (_brake && { [_unit] call bcombat_fnc_hop_may_brake }) then {
		_unit playMoveNow (_hop get "stop");
	};
	// A machine that lost the soldier keeps the snapshot, as for every machine-local override (unit.sqf).
	[_unit, "bcombat_hop_ai_state"] call bcombat_fnc_restore_ai_state;
	[{ format ["bcombat_fnc_hop_end() - unit=%1 result=%2 dist=%3", _unit, _result, if (isNull _unit) then { -1 } else { _unit distance2D (_hop get "dest") }] }, 30] call bcombat_fnc_debug;
};

// Ends the soldier's running hop, if any, with _why as its result. Unscheduled, so it cannot interleave with a frame
// of the hop.
bcombat_fnc_hop_stop = {
	if (canSuspend) exitWith { [bcombat_fnc_hop_stop, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_why", "stopped", [""]], ["_brake", true, [true]]];

	private _hop = _unit getVariable "bcombat_hop";
	if (isNil "_hop") exitWith {};
	[_unit, _hop, _why, _brake] call bcombat_fnc_hop_end;
};
