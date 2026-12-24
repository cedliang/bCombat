// One soldier and the door of a house: two shut doors to pass and one open door to fight from.
//   door_in     he stands 8 m outside in front of the door when an enemy behind him is noticed, and is given a cover inside the house.
//               The cover task is submitted directly, so both builds go to the same place
//   door_out    he stands at that place and a MOVE leads to a point 20 m outside. The enemy, whom he has not been told of, looks at the door
//   door_hold   he stands 2.5 m behind the open door and sees an enemy 60 m off who fires at him. What he does is his own. His leader
//               stands behind the house and gives no attack orders
// Three houses, each twice, the second time turned by a quarter: a stone shed, a small house and a stone house. Nobody can be hurt.
// Take only houses that a plain doMove can enter and leave here. Land_i_House_Small_01_V1_F and Land_i_House_Big_01_V1_F, set up
// on this map, mostly cannot be passed in either direction, though the ones that stand on Altis can.
//
// door_in, door_out: "first" seconds until he is 0.4 m away, "through" until he is past the door, "doorStop" his longest stop within
// 1.5 m of it, "arrived" past it and within 2.5 m of the cover (the mod counts 2.2 m as there) or 3 m of the waypoint, "took" when,
// "still" seconds below 0.5 m/s until then, "seen" the share of that time with a clear line from the enemy, "wall" frames in which a
// line at chest height from his last place to this one meets the house, "left" metres from the goal at the end.
// door_hold: "held" he held cover at some time, "indoors" the share of the time under a roof, "shots", "hits" and "taken" rounds he fired
// and hits on the enemy and on him, "tShot" seconds to his first round, "shown" the mean share of his body the enemy can hit, "hidden"
// the share of the time that nothing of him shows, "strayed" his farthest from the start.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_smoke_grenades];
bcombat_degradation_distance = -1;
bcombat_allow_smoke_grenades = false;
bcombat_player_positions_until = -1;
private _scenarios = [
	["door_in", 35, 6, "in"],
	["door_out", 40, 6, "out"],
	["door_hold", 60, 6, "hold"]
];
// Class, number of the door, the door and the direction out of the house in the frame of the model, the place inside.
private _houses = [
	["Land_i_Stone_Shed_V1_F", 1, [2.33, -0.76], [0, -1], 0],
	["Land_i_House_Small_02_V1_F", 1, [-3.8, -2.12], [-1, 0], 1],
	["Land_i_Stone_HouseSmall_V1_F", 1, [6.85, -1.21], [0, -1], 0]
];
BCB_doorShown = {
	params ["_u", "_e"];
	private _eye = eyePos _e;
	({ (lineIntersectsSurfaces [_eye, _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]), _u, _e, true, 1, "FIRE", "GEOM"]) isEqualTo [] } count ["pelvis", "spine3", "head"]) / 3
};
{
	_x params ["_name", "_window", "_trials", "_what"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _all = [];
	private _lanes = [];
	private _hold = _what == "hold";
	private _in = _what == "in";
	for "_trial" from 0 to (_trials - 1) do {
		(_houses select (_trial mod 3)) params ["_class", "_number", "_doorAt", "_out", "_place"];
		private _o = [1500 + 3050 * (_trial mod 3), 1500 + 3050 * floor (_trial / 3), 0];
		private _h = createVehicle [_class, _o, [], 0, "CAN_COLLIDE"];
		_h setDir (90 * floor (_trial / 3));
		_h setPosATL _o;
		private _inside = (_h buildingPos _place);
		private _floor = (_h worldToModel _inside) select 2;
		// Metres out of the door and to its side, on the ground (AGL).
		private _door = _h modelToWorld [_doorAt select 0, _doorAt select 1, _floor];
		private _way = (_h vectorModelToWorld [_out select 0, _out select 1, 0]);
		private _at = { params ["_far", "_side"]; private _p = _door vectorAdd (_way vectorMultiply _far) vectorAdd ([_way select 1, -(_way select 0), 0] vectorMultiply _side); _p set [2, 0]; _p };
		private _behind = _door vectorAdd (_way vectorMultiply -2.5);
		private _start = switch (_what) do { case "in": { [8, 0] call _at }; case "out": { _inside }; default { _behind } };
		private _goal = if (_in) then { _inside } else { [20, 4] call _at };
		private _outDir = (_way select 0) atan2 (_way select 1);
		private _put = {
			params ["_side", "_p", "_dir", ["_group", grpNull]];
			private _u = if (isNull _group) then { [_side, _p] call BCT_spawnUnit } else { _group createUnit ["B_Soldier_F", _p, [], 0, "CAN_COLLIDE"] };
			_u setPosASL (AGLToASL _p);
			_u setDir _dir;
			_u allowDamage false;
			_u allowFleeing 0;
			{ if (_x call BIS_fnc_isThrowable) then { _u removeMagazines _x } } forEach (magazines _u arrayIntersect magazines _u);
			[_u, _trial] call BCB_watchTrialUnit;
			_all pushBack _u;
			_u
		};
		private _u = [west, _start, [_outDir, _outDir + 180] select _in] call _put;
		private _e = [east, [60, [10, 1] select _hold] call _at, _outDir + 180] call _put;
		if (_hold) then {
			_h animate [format ["Door_%1_rot", _number], 1, true];
			private _l = [west, [-16, 0] call _at, _outDir + 180, group _u] call _put;
			(group _u) selectLeader _l;
			(group _u) enableAttack false;
			_l disableAI "PATH";
			_e disableAI "PATH";
			_e setUnitPos "UP";
			(group _u) setCombatMode "BLUE";
			(group _e) setCombatMode "BLUE";
		} else {
			{ _e disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
			if (!_in) then { (group _u) setCombatMode "BLUE" };
		};
		_u forceSpeed 0;
		(group _e) setBehaviour "COMBAT";
		(group _u) setBehaviour (["COMBAT", "AWARE"] select (_what == "out"));
		private _s = createHashMapFromArray [["u", _u], ["e", _e], ["h", _h], ["door", _door], ["way", _way], ["goal", _goal], ["start", _start], ["shots", []], ["hits", 0], ["taken", 0],
			["still", 0], ["stop", 0], ["doorStop", 0], ["seen", 0], ["total", 0], ["wall", 0], ["first", -1], ["through", -1], ["took", -1], ["shown", 0], ["hidden", 0], ["indoors", 0], ["n", 0], ["held", 0], ["far", 0]];
		_u setVariable ["BCB_door", _s];
		_e setVariable ["BCB_door", _s];
		{
			_x addEventHandler ["FiredMan", {
				params ["_who", "", "", "", "", "", "_bullet"];
				private _s = _who getVariable "BCB_door";
				if (_who == (_s get "u")) then { (_s get "shots") pushBack time };
				_bullet setVariable ["BCB_door", _s];
				_bullet addEventHandler ["HitPart", {
					params ["_bullet", "_what"];
					private _s = _bullet getVariable ["BCB_door", createHashMap];
					_bullet setVariable ["BCB_door", createHashMap];
					if (_s isEqualTo createHashMap) exitWith {};
					if (_what == (_s get "e")) then { _s set ["hits", (_s get "hits") + 1] };
					if (_what == (_s get "u")) then { _s set ["taken", (_s get "taken") + 1] };
				}];
			}];
		} forEach [_u, _e];
		_lanes pushBack _s;
	};
	[!(missionNamespace getVariable ["bcombat_enable", true]) || { (_all findIf { !([_x] call BCT_waitUnitInit) }) < 0 }, _name + ": all soldiers initialized"] call BCT_assertTrue;
	sleep 3;
	{
		private _u = _x get "u";
		private _roof = (lineIntersectsSurfaces [eyePos _u, eyePos _u vectorAdd [0, 0, 12], _u, objNull, true, 1, "GEOM", "FIRE"]) isNotEqualTo [];
		private _shows = [_u, _x get "e"] call BCB_doorShown;
		[_roof isEqualTo !_in && { !_hold || { _shows > 0.6 } } && { _u distance2D (_x get "start") < 1 }, format ["%1 lane %2 starts where it should (roof %3, shows %4, %5 m off)", _name, _forEachIndex, _roof, _shows,
			(_u distance2D (_x get "start")) toFixed 1]] call BCT_assertTrue;
	} forEach _lanes;
	private _zero = time;
	isNil {
		{
			private _u = _x get "u";
			private _e = _x get "e";
			_x set ["last", time];
			_x set ["at", getPosASL _u];
			_u forceSpeed -1;
			if (_hold) then {
				(group _u) setCombatMode "YELLOW";
				(group _e) setCombatMode "RED";
				_e reveal [_u, 4];
				(group _u) reveal [_e, 4];
			};
			if (_in) then {
				(group _u) reveal [_e, 4];
				private _meta = createHashMapFromArray [["threatASL", (getPosASL _e) vectorAdd [0, 0, 1.4]]];
				private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_x get "goal", _x get "h", 1, _meta], _e, "incoming fire"]] call bcombat_fnc_task_set;
				[_ok, _name + " cover task accepted"] call BCT_assertTrue;
			};
			if (_what == "out") then { ((group _u) addWaypoint [_x get "goal", 0]) setWaypointType "MOVE" };
		} forEach _lanes;
	};
	BCB_doorLanes = _lanes;
	BCB_doorHold = _hold;
	BCB_doorIn = _in;
	private _eh = addMissionEventHandler ["EachFrame", {
		{
			private _u = _x get "u";
			private _now = time - (_thisArgs select 0);
			private _dt = time - (_x get "last");
			_x set ["last", time];
			private _p = getPosASL _u;
			if (BCB_doorHold) then { _x set ["far", (_x get "far") max (_u distance2D (_x get "start"))]; continue };
			if ((_x get "took") >= 0) then { continue };
			private _step = _x get "at";
			_x set ["at", _p];
			if (_step distance _p > 0.01 && { (lineIntersectsSurfaces [_step vectorAdd [0, 0, 1.1], _p vectorAdd [0, 0, 1.1], _u, objNull, true, 1, "GEOM", "NONE"]) findIf { (_x select 2) isKindOf "House" } >= 0 }) then { _x set ["wall", (_x get "wall") + 1] };
			private _off = (ASLToAGL _p) vectorDiff (_x get "door");
			_off set [2, 0];
			private _depth = _off vectorDotProduct (_x get "way");
			if ((_x get "first") < 0 && { _u distance2D (_x get "start") > 0.4 }) then { _x set ["first", _now] };
			if ((_x get "through") < 0 && { [_depth > 0.5, _depth < -0.5] select BCB_doorIn }) then { _x set ["through", _now] };
			_x set ["total", (_x get "total") + _dt];
			if ([_u, _x get "e"] call BCB_isExposed) then { _x set ["seen", (_x get "seen") + _dt] };
			if (vectorMagnitude velocity _u < 0.5) then {
				_x set ["still", (_x get "still") + _dt];
				_x set ["stop", (_x get "stop") + _dt];
				if (vectorMagnitude _off < 1.5) then { _x set ["doorStop", (_x get "doorStop") max (_x get "stop")] };
			} else { _x set ["stop", 0] };
			if ((_x get "through") >= 0 && { _u distance2D (_x get "goal") <= ([3, 2.5] select BCB_doorIn) }) then { _x set ["took", _now] };
		} forEach BCB_doorLanes;
	}, [_zero]];
	while { time < _zero + _window } do {
		sleep 0.1;
		{
			private _u = _x get "u";
			[_u, _x get "e"] call BCB_sampleTrialTargets;
			if (_hold) then {
				private _shown = [_u, _x get "e"] call BCB_doorShown;
				_x set ["n", (_x get "n") + 1];
				_x set ["shown", (_x get "shown") + _shown];
				if (_shown == 0) then { _x set ["hidden", (_x get "hidden") + 1] };
				if ((lineIntersectsSurfaces [eyePos _u, eyePos _u vectorAdd [0, 0, 12], _u, objNull, true, 1, "GEOM", "FIRE"]) isNotEqualTo []) then { _x set ["indoors", (_x get "indoors") + 1] };
				if ([_u] call bcombat_fnc_cover_at_hold) then { _x set ["held", 1] };
			};
		} forEach _lanes;
	};
	removeMissionEventHandler ["EachFrame", _eh];
	{
		private _s = _x;
		private _na = { params ["_v"]; if (_v < 0) then { "na" } else { _v toFixed 2 } };
		if (_hold) then {
			private _n = (_s get "n") max 1;
			private _shots = _s get "shots";
			[_name, _forEachIndex, [
				["held", _s get "held"], ["indoors", ((_s get "indoors") / _n) toFixed 3], ["shots", count _shots], ["hits", _s get "hits"], ["taken", _s get "taken"],
				["tShot", if (_shots isEqualTo []) then { "na" } else { ((_shots select 0) - _zero) toFixed 2 }],
				["shown", ((_s get "shown") / _n) toFixed 3], ["hidden", ((_s get "hidden") / _n) toFixed 3], ["strayed", (_s get "far") toFixed 1]
			]] call BCB_emit;
		} else {
			[_name, _forEachIndex, [
				["arrived", parseNumber ((_s get "took") >= 0)], ["took", [_s get "took"] call _na], ["first", [_s get "first"] call _na], ["through", [_s get "through"] call _na],
				["doorStop", (_s get "doorStop") toFixed 2], ["still", (_s get "still") toFixed 2], ["seen", ((_s get "seen") / ((_s get "total") max 0.01)) toFixed 3],
				["wall", _s get "wall"], ["left", ((_s get "u") distance2D (_s get "goal")) toFixed 1]
			]] call BCB_emit;
		};
	} forEach _lanes;
	[_name] call BCB_endIsolationCheck;
	private _built = _lanes apply { _x get "h" };
	[_all] call BCT_cleanup;
	{ deleteVehicle _x } forEach _built;
	sleep 0.5;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_smoke_grenades = _saved select 1;
bcombat_player_positions_until = -1;
