// A soldier and the corner of a building, from the first round to the end of the hold. He chooses his cover, runs there and
// fights by the mod's decisions alone. Nothing seats him and nothing tells him about the corner.
//   corner_house   7 m or so from the outer corner of a block, in view of an enemy 60 m off along its far face who fires at him
//   corner_wall    the same at the end of a free wall
//   corner_fence   the block with a wire fence standing where he would come out. He can see and fire through it, not step through
//   corner_low     a sandbag row in place of the wall. He can fire over it, so what is done at corners should change little here
//   corner_red     corner_house in RED
//   round_known    a MOVE leads him round the corner toward that enemy, whom he has been told of
//   round_new      the same, and he knows of nobody
// Half the lanes are mirrored, and the start varies from lane to lane. Nobody can be hurt, hits are counted. Nobody carries
// grenades, since one thrown at the wall in front decides the rest of a lane. In the corner scenes he belongs to a leader who
// stands behind the cover and stays there: a soldier alone has no place to go back to, and lets every cover go on arrival. The
// group may not give attack orders: such an order sends him off to the enemy, and the lane is then about something else.
//
// The lane's frame: the foot of the corner is the origin. The block fills x < 0, y > 0, the enemy stands at y = 60, and the open
// side is x > 0. In a mirrored lane the open side is on the soldier's left.
//
// corner_*: "held" he held cover at some time, "tHold" seconds until then, "inside" and "behind" where: metres of cover beside the
// edge (below 0 he stands past it) and metres behind the face. Everything after that is counted from the first hold on: "holdShare"
// of the time under a hold, "shots" his rounds, "wallShots" those that struck within 3 m of the muzzle, "hits", "tShot" and "tHit"
// seconds to the first, "taken" hits on him, "shown" the mean share of his body the enemy can hit, "hidden" the share of the time
// that nothing of him shows, "strayed" his farthest from where he first held, "endDist" at the end. "openHits" and "openTaken" are
// the hits before he held.
// round_*: "seen" the enemy could hit some of him before the end, "tSeen" when, "past" how far past the edge he was then (his x),
// "tShot" seconds from there to his first round, "tEnemy" to the enemy's, "first" 1 if his came first, "taken" and "hits" in the
// ten seconds after, "arrived" he came within 5 m of the waypoint.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
private _scenarios = [
	["corner_house", 60, 8, "house", "YELLOW"],
	["corner_wall", 60, 8, "wall", "YELLOW"],
	["corner_fence", 60, 8, "fence", "YELLOW"],
	["corner_low", 60, 8, "low", "YELLOW"],
	["corner_red", 60, 8, "house", "RED"],
	["round_known", 60, 8, "house", "YELLOW", true],
	["round_new", 60, 8, "house", "YELLOW", false]
];
private _range = 60;

// The share of three points of his body that the enemy can hit from where his eyes are.
BCB_cornerShown = {
	params ["_u", "_e"];
	private _eye = eyePos _e;
	({ (lineIntersectsSurfaces [_eye, _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]), _u, _e, true, 1, "FIRE", "GEOM"]) isEqualTo [] } count ["pelvis", "spine3", "head"]) / 3
};

{
	_x params ["_name", "_window", "_trials", "_kind", "_mode", ["_told", false]];
	if !([_name] call BCB_runScenario) then { continue };
	private _round = _name find "round" == 0;
	call BCB_beginIsolationCheck;
	private _all = [];
	private _lanes = [];
	for "_trial" from 0 to (_trials - 1) do {
		private _o = [1150 + 3050 * (_trial mod 3), 1150 + 3050 * floor (_trial / 3), 0];
		private _m = [1, -1] select (_trial mod 2);
		private _step = floor (_trial / 2);
		private _at = { params ["_x", "_y"]; _o vectorAdd [_m * _x, _y, 0] };
		private _put = {
			params ["_class", "_x", "_y", ["_dir", 0]];
			private _p = [_x, _y] call _at;
			private _t = createVehicle [_class, _p, [], 0, "CAN_COLLIDE"];
			_t setDir _dir;
			_t setPosATL _p;
			_all pushBack _t;
		};
		switch (_kind) do {
			case "wall": { ["Land_Wall_IndCnc_4_F", -3, 0.13] call _put };
			case "low": { ["Land_BagFence_Long_F", -1.5, 0.3] call _put; ["Land_BagFence_Long_F", -4.4, 0.3] call _put };
			default { ["Land_VR_Block_05_F", -2.5, 5] call _put };
		};
		if (_kind == "fence") then { ["Land_Net_Fence_4m_F", 0.6, -1.9, 90] call _put };
		private _spawn = {
			params ["_side", "_p", "_dir", ["_group", grpNull]];
			private _u = if (isNull _group) then { [_side, _p] call BCT_spawnUnit } else { _group createUnit ["B_Soldier_F", _p, [], 0, "CAN_COLLIDE"] };
			_u setPosATL _p;
			_u setDir _dir;
			_u allowDamage false;
			_u allowFleeing 0;
			{ if (_x call BIS_fnc_isThrowable) then { _u removeMagazines _x } } forEach (magazines _u arrayIntersect magazines _u);
			[_u, _trial] call BCB_watchTrialUnit;
			_all pushBack _u;
			_u
		};
		private _start = [[4 + 0.5 * _step, -4 - 0.5 * _step], [-2 - _step, -8]] select _round;
		private _u = [west, _start call _at, 0] call _spawn;
		private _e = [east, [2, _range] call _at, 180] call _spawn;
		_e disableAI "PATH";
		_e setUnitPos "UP";
		(group _e) setBehaviour "COMBAT";
		(group _e) setCombatMode "BLUE";
		if (!_round) then {
			private _l = [west, [-3, -14] call _at, 0, group _u] call _spawn;
			(group _u) selectLeader _l;
			_l disableAI "PATH";
			(group _u) enableAttack false;
		};
		(group _u) setBehaviour (["COMBAT", "AWARE"] select _round);
		(group _u) setCombatMode "BLUE";
		private _s = createHashMapFromArray [["u", _u], ["e", _e], ["o", _o], ["m", _m], ["shots", []], ["hits", []], ["wall", []], ["taken", []], ["enemy", []],
			["samples", []], ["hold", -1], ["heldFor", 0], ["seen", -1], ["arrived", false], ["goal", [5, 32] call _at], ["far", 0]];
		_u setVariable ["BCB_corner", _s];
		_e setVariable ["BCB_corner", _s];
		_u addEventHandler ["FiredMan", {
			params ["_u", "", "", "", "", "", "_bullet"];
			private _s = _u getVariable "BCB_corner";
			private _t = time;
			(_s get "shots") pushBack _t;
			_bullet setVariable ["BCB_corner", [_u, _t, getPosASL _bullet]];
			_bullet addEventHandler ["HitPart", {
				params ["_bullet", "_what", "", "_pos"];
				(_bullet getVariable ["BCB_corner", []]) params [["_u", objNull], "_t", "_from"];
				if (isNull _u) exitWith {};
				_bullet setVariable ["BCB_corner", nil];
				private _s = _u getVariable "BCB_corner";
				if (_what == (_s get "e")) exitWith { (_s get "hits") pushBack _t };
				if (_from distance _pos < 3) then { (_s get "wall") pushBack _t };
			}];
		}];
		_e addEventHandler ["FiredMan", {
			params ["_e", "", "", "", "", "", "_bullet"];
			private _s = _e getVariable "BCB_corner";
			(_s get "enemy") pushBack time;
			_bullet setVariable ["BCB_corner", _s];
			_bullet addEventHandler ["HitPart", {
				params ["_bullet", "_what"];
				private _s = _bullet getVariable ["BCB_corner", createHashMap];
				if (_what == (_s getOrDefault ["u", objNull])) then { (_s get "taken") pushBack time };
				_bullet setVariable ["BCB_corner", createHashMap];
			}];
		}];
		_lanes pushBack _s;
	};
	[(_all select { _x isKindOf "CAManBase" }) findIf { !([_x] call BCT_waitUnitInit) } < 0, _name + ": all soldiers initialized"] call BCT_assertTrue;
	sleep 2;
	{
		private _open = [_x get "u", _x get "e"] call BCB_cornerShown;
		[if (_round) then { _open == 0 } else { _open > 0.6 }, format ["%1 lane %2: he starts %3 (%4 of him shows)", _name, _forEachIndex, ["in view", "out of view"] select _round, _open]] call BCT_assertTrue;
	} forEach _lanes;
	private _zero = time;
	isNil {
		{
			private _u = _x get "u";
			private _e = _x get "e";
			(group _u) setCombatMode _mode;
			(group _e) setCombatMode "RED";
			_e reveal [_u, 4];
			if (!_round || { _told }) then { (group _u) reveal [_e, 4] };
			if (_round) then {
				private _wp = (group _u) addWaypoint [_x get "goal", 0];
				_wp setWaypointType "MOVE";
			};
			_x set ["last", time];
		} forEach _lanes;
	};
	while { time < _zero + _window } do {
		sleep 0.1;
		{
			private _u = _x get "u";
			private _e = _x get "e";
			private _shown = [_u, _e] call BCB_cornerShown;
			private _dt = time - (_x get "last");
			_x set ["last", time];
			[_u, _e] call BCB_sampleTrialTargets;
			if (_round) then {
				if ((_x get "seen") < 0 && { _shown > 0 }) then {
					_x set ["seen", time];
					_x set ["past", ((getPosATL _u select 0) - ((_x get "o") select 0)) * (_x get "m")];
				};
				if (_u distance2D (_x get "goal") < 5) then { _x set ["arrived", true] };
			} else {
				private _holding = [_u] call bcombat_fnc_cover_at_hold;
				if (_holding && { (_x get "hold") < 0 }) then {
					_x set ["hold", time];
					_x set ["spot", getPosATL _u];
				};
				if ((_x get "hold") >= 0) then {
					(_x get "samples") pushBack _shown;
					if (_holding) then { _x set ["heldFor", (_x get "heldFor") + _dt] };
					_x set ["far", (_x get "far") max (_u distance2D (_x get "spot"))];
				};
			};
		} forEach _lanes;
	};
	private _end = time;
	{
		private _s = _x;
		private _u = _s get "u";
		private _na = { params ["_list", "_from"]; if (_list isEqualTo []) then { "na" } else { ((_list select 0) - _from) toFixed 2 } };
		if (_round) then {
			private _seen = _s get "seen";
			private _was = _seen >= 0;
			private _soon = { params ["_key"]; (_s get _key) select { _was && { _x >= _seen - 0.1 } && { _x <= _seen + 10 } } };
			private _own = "shots" call _soon;
			private _his = "enemy" call _soon;
			[_name, _forEachIndex, [
				["seen", parseNumber _was], ["tSeen", if (_was) then { (_seen - _zero) toFixed 1 } else { "na" }], ["past", if (_was) then { (_s get "past") toFixed 2 } else { "na" }],
				["tShot", [_own, _seen] call _na], ["tEnemy", [_his, _seen] call _na],
				["first", if (_own isEqualTo [] && { _his isEqualTo [] }) then { "na" } else { parseNumber ((_own param [0, 1e9]) < (_his param [0, 1e9])) }],
				["hits", count ("hits" call _soon)], ["taken", count ("taken" call _soon)], ["arrived", parseNumber (_s get "arrived")]
			]] call BCB_emit;
		} else {
			private _hold = _s get "hold";
			private _held = _hold >= 0;
			private _after = { params ["_key"]; (_s get _key) select { _held && { _x >= _hold } } };
			private _samples = _s get "samples";
			private _n = (count _samples) max 1;
			private _sum = 0;
			{ _sum = _sum + _x } forEach _samples;
			private _spot = _s getOrDefault ["spot", [0, 0, 0]];
			private _of = { params ["_value", "_digits"]; if (_held) then { _value toFixed _digits } else { "na" } };
			[_name, _forEachIndex, [
				["held", parseNumber _held], ["tHold", [_hold - _zero, 1] call _of],
				["inside", [((_s get "o" select 0) - (_spot select 0)) * (_s get "m"), 2] call _of], ["behind", [(_s get "o" select 1) - (_spot select 1), 2] call _of],
				["holdShare", [(_s get "heldFor") / ((_end - _hold) max 0.1), 2] call _of],
				["shots", count ("shots" call _after)], ["wallShots", count ("wall" call _after)], ["hits", count ("hits" call _after)],
				["tShot", ["shots" call _after, _hold] call _na], ["tHit", ["hits" call _after, _hold] call _na], ["taken", count ("taken" call _after)],
				["shown", [_sum / _n, 3] call _of], ["hidden", [({ _x == 0 } count _samples) / _n, 3] call _of],
				["strayed", [_s get "far", 1] call _of], ["endDist", [_u distance2D _spot, 1] call _of],
				["openHits", count (_s get "hits") - count ("hits" call _after)], ["openTaken", count (_s get "taken") - count ("taken" call _after)]
			]] call BCB_emit;
		};
	} forEach _lanes;
	[_name] call BCB_endIsolationCheck;
	[_all select { _x isKindOf "CAManBase" }] call BCT_cleanup;
	{ if (!isNull _x) then { deleteVehicle _x } } forEach _all;
	sleep 0.5;
} forEach _scenarios;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
