// A soldier behind something, an enemy beyond it, and bCombat's own throw: does the grenade get over, and what did bCombat's check
// (bcombat_fnc_throw_envelope) answer before? He throws whatever it answers, so both kinds of error show. Runs in the place of a
// test of the harness (run.py). TW_stance comes from the runner. One lane for each thing and distance, all at once, a throw a round.
// Nobody can be hurt or leaves his place.
//   TW thing | stance | round | range | m to the face at 0.3 m | top over the ground at that spot | his eye over the ground | the check |
//     leaves the hand: ahead, side, up; velocity ahead, side, up (as the mod's event handler leaves it, one frame later) |
//     burst: ahead, side, up | m from him
private _things = ["Land_BagFence_Long_F", "Land_CncBarrier_F", "Land_HBarrier_5_F", "Land_Stone_8m_F", "Land_City_8m_F", "Land_Wall_IndCnc_4_F",
	"Land_CncWall4_F", "Land_Cargo20_grey_F", "Land_Mil_WallBig_4m_F", "Land_i_House_Small_01_V2_F"];
private _away = [0.5, 0.8, 1.1, 1.4, 1.8, 2.3, 3, 4.5];
private _ranges = [20, 30, 42];
private _tell = { diag_log text ("[TW] " + _this); };
TW_rel = { params ["_lane", "_p"]; private _d = _p vectorDiff (_lane get "at"); format ["%1 %2 %3", (_d select 1) toFixed 2, (_d select 0) toFixed 2, (_d select 2) toFixed 2] };
private _saved = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_grenades_timeout = [0, 0];

private _lanes = [];
{
	private _class = _x;
	private _column = _forEachIndex;
	{
		private _at = [600 + 70 * _forEachIndex, 600 + 130 * _column, 0];
		private _w = createVehicle [_class, _at vectorAdd [0, 20, 0], [], 0, "CAN_COLLIDE"];
		(boundingBoxReal [_w, "Geometry"]) params ["_mn", "_mx"];
		private _across = ((_mx select 0) - (_mn select 0)) >= ((_mx select 1) - (_mn select 1));
		_w setDir ([90, 0] select _across);
		_w allowDamage false;
		private _half = [((_mx select 0) - (_mn select 0)) / 2, ((_mx select 1) - (_mn select 1)) / 2] select _across;
		_w setPosATL (_at vectorAdd [0, _x + _half, 0]);
		private _u = [west, _at] call BCT_spawnUnit;
		private _e = [east, _at vectorAdd [0, 30, 0]] call BCT_spawnUnit;
		{ _x allowDamage false; } forEach [_u, _e];
		_e disableAI "ALL";
		{ _u disableAI _x; } forEach ["TARGET", "AUTOTARGET", "PATH", "FSM"];
		(group _u) setBehaviourStrong "COMBAT";
		(group _u) setCombatMode "YELLOW";
		_u setUnitPos (["UP", "MIDDLE", "DOWN"] select (["stand", "kneel", "prone"] find TW_stance));
		_u setPosATL _at;
		_u setDir 0;
		{ _u removeMagazines _x; } forEach (magazines _u select { isThrowable _x });
		private _lane = createHashMapFromArray [["thing", _class], ["asked", _x], ["wall", _w], ["at", AGLToASL _at], ["u", _u], ["e", _e]];
		_u setVariable ["TW_lane", _lane];
		_u addEventHandler ["FiredMan", {
			params ["_u", "_weapon", "", "", "", "", "_shot"];
			if (_weapon != "Throw") exitWith {};
			private _lane = _u getVariable "TW_lane";
			[{
				params ["_lane", "_shot"];
				_lane set ["leaves", [_lane, getPosASL _shot] call TW_rel];
				private _v = velocity _shot;
				_lane set ["speed", format ["%1 %2 %3", (_v select 1) toFixed 1, (_v select 0) toFixed 1, (_v select 2) toFixed 1]];
			}, [_lane, _shot]] call CBA_fnc_execNextFrame;
			_shot setVariable ["TW_lane", _lane];
			_shot addEventHandler ["Explode", {
				params ["_shot", "_pos"];
				private _lane = _shot getVariable "TW_lane";
				_lane set ["burst", [_lane, _pos] call TW_rel];
				_lane set ["from", _pos distance (_lane get "at")];
			}];
		}];
		_lanes pushBack _lane;
	} forEach _away;
} forEach _things;
sleep 5;

{
	private _range = _x;
	private _round = _forEachIndex;
	{
		private _u = _x get "u";
		private _e = _x get "e";
		private _lane = _x;
		{ _lane deleteAt _x; } forEach ["leaves", "speed", "burst", "from"];
		_u setPosASL (_x get "at");
		_u setDir 0;
		_u doWatch objNull;
		_e setPosASL ((_x get "at") vectorAdd [0, _range, 0]);
		_u addMagazine "HandGrenade";
	} forEach _lanes;
	sleep 4;
	{
		private _u = _x get "u";
		private _e = _x get "e";
		private _at = _x get "at";
		private _top = 0;
		private _face = -1;
		for "_i" from 1 to 60 do {
			private _from = _at vectorAdd [0, 0, _i * 0.1];
			private _hit = lineIntersectsSurfaces [_from, _from vectorAdd [0, 6, 0], _u, _e, true, 1, "GEOM", "FIRE"];
			if (_hit isEqualTo []) exitWith {};
			_top = _i * 0.1;
			if (_i == 3) then { _face = (((_hit select 0) select 0) select 1) - (_at select 1); };
		};
		_x set ["face", _face];
		_x set ["top", _top];
		_x set ["eye", ((eyePos _u) select 2) - (_at select 2)];
		_x set ["check", [_u, _e, [5, 60, 5], 5] call bcombat_fnc_grenade_throwable];
		[_u, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_e, "frag"]] call bcombat_fnc_task_set;
	} forEach _lanes;
	sleep 14;
	{
		private _lane = _x;
		(format ["%1 | %2 | %3 | %4 | %5 | %6 | %7 | %8 | %9 ; %10 | %11 | %12", _lane get "thing", TW_stance, _round, _range, (_lane get "face") toFixed 2, (_lane get "top") toFixed 1,
			(_lane get "eye") toFixed 2, _lane get "check", _lane getOrDefault ["leaves", "-"], _lane getOrDefault ["speed", "-"], _lane getOrDefault ["-"], _lane getOrDefault ["burst", "-"],
			(_lane getOrDefault ["from", -1]) toFixed 1]) call _tell;
		[_lane get "u"] call bcombat_fnc_task_clear;
		(_lane get "u") removeMagazines "HandGrenade";
	} forEach _lanes;
} forEach _ranges;

{ deleteVehicle (_x get "wall"); [[_x get "u", _x get "e"]] call BCT_cleanup; } forEach _lanes;
bcombat_degradation_distance = _saved;
