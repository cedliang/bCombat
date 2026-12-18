NB_run = 2;
// Blind fire into the soldier's own cover, the sighting it leaves and whether a lean still fires after it.
// One rifleman per lane kneels 1.9 m behind a Land_CncWall4_F, 2.35 m right of its centre (inside the right lean
// band), facing an opponent 75 m north who stands passive and cannot be hurt. He sees the opponent with no wall
// until 8 s, when the wall appears. Fire permission (YELLOW) comes at a per-arm time:
//   s...  with the wall, in the same frame (as bench_lean)
//   w...  2 s after the wall (as lean_fire.sqf)
//   e...  6 s before the wall: already firing at a visible opponent when the wall cuts the view
//   q...  never
// An optional fast-entry lean (playMoveNow of the entry transition) comes at a per-arm time and is held. bCombat's
// own decisions are off (initiative, Halt cover); the engine alone chooses to fire. NB_arms selects lanes.
//   thin  a penetrable wall instead (the first of NB_thin that exists), the soldier behind its centre: does the
//         engine fire through it, and in which order do the round's HitPart and Penetrated events come?
// Observer only, never an input: shots, where each round first strikes (projectile HitPart), the personal
// last-seen age, VIEW and FIRE from the eye, torso points the wall screens, links. Reader: analysis/blind.py.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
call BCB_beginIsolationCheck;
NB_rows = [];
// arm -> [fire permission time, lean time]; -1 is never.
private _spec = createHashMapFromArray [
	["sNone", [8, -1]], ["sL05", [8, 8.5]], ["sL1", [8, 9]], ["sL2", [8, 10]], ["sL4", [8, 12]], ["sL5", [8, 13]], ["sL6", [8, 14]],
	["sL7", [8, 15]], ["sL8", [8, 16]], ["sL12", [8, 20]], ["thin", [8, -1]],
	["wNone", [10, -1]], ["wL4", [10, 12]], ["wL12", [10, 20]],
	["eNone", [2, -1]], ["eL05", [2, 8.5]], ["eL2", [2, 10]], ["eL4", [2, 12]], ["eL12", [2, 20]],
	["qNone", [-1, -1]]
];
private _arms = missionNamespace getVariable ["NB_arms", ["sNone", "sNone", "sL05", "sL05", "sL1", "sL1", "sL2", "sL2", "sL4", "sL4",
	"sL8", "sL12", "wNone", "wL4", "wL12", "eNone", "eL05", "eL2", "eL4", "eL12", "qNone"]];
// The second recorded run: the freshness boundary and the penetrable wall.
if (missionNamespace getVariable ["NB_run", 1] == 2) then {
	_arms = ["sNone", "sNone", "sNone", "sL4", "sL5", "sL5", "sL6", "sL6", "sL7", "sL7", "sL8", "wL4", "wL12", "eNone", "eL4", "eL12",
		"thin", "thin", "thin", "thin", "qNone"];
};
private _end = missionNamespace getVariable ["NB_end", 34];
private _thin = (missionNamespace getVariable ["NB_thin", ["Land_Wall_Tin_4", "Land_Wall_Tin_4_2", "Land_WoodenWall_02_s_2m_F",
	"Land_Plank_01_4m_F"]]) select { isClass (configFile >> "CfgVehicles" >> _x) };
diag_log format ["[nb] thin candidates %1", _thin];
private _lanes = [];
private _men = [];
private _objects = [];
NB_body = {
	params ["_u", "_e", "_wall"];
	private _from = eyePos _e;
	["pelvis", "spine2", "spine3"] apply {
		private _at = _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]);
		_wall in ((lineIntersectsSurfaces [_from, _at, _u, _e, true, 1, "FIRE", "GEOM"]) param [0, []])
	}
};
{
	private _arm = _x;
	private _base = [1060 + 1725 * (_forEachIndex mod 5), 1050 + 1725 * floor (_forEachIndex / 5), 0];
	private _class = if (_arm == "thin") then { _thin param [0, "Land_CncWall4_F"] } else { "Land_CncWall4_F" };
	private _wall = createVehicle [_class, _base vectorAdd [0, 0, -50], [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd [0, 0, -50]);
	private _start = _base vectorAdd [[2.35, 0] select (_arm == "thin"), -1.9, 0];
	private _u = [west, _start] call BCT_spawnUnit;
	private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	private _id = _forEachIndex;
	{
		[_x] call BCB_prepPassive;
		[_x, _id] call BCB_watchTrialUnit;
		_men pushBack _x;
	} forEach [_u, _e];
	_e disableAI "PATH";
	_u setPosATL _start;
	_u setDir 0;
	_u setUnitPos "MIDDLE";
	_e setPosATL (_base vectorAdd [0, 75, 0]);
	_e setDir 180;
	_e setUnitPos "UP";
	_objects pushBack _wall;
	_lanes pushBack [_forEachIndex, _arm, _u, _e, _wall, _base, _start, _spec get _arm, createHashMap];
	NB_rows pushBack ["lane", _forEachIndex, _arm, _spec get _arm, _class];
} forEach _arms;
{ [[_x, 8] call BCT_waitUnitInit, "init"] call BCT_assertTrue } forEach _men;
{ doStop (_x select 2) } forEach _lanes;
private _zero = time;
NB_zero = _zero;
{
	_x params ["_id", "", "_u", "_e", "_wall"];
	_u setVariable ["NB_lane", [_id, _e, _wall]];
	_u addEventHandler ["FiredMan", {
		params ["_u", "_weapon", "", "", "", "", "_bullet"];
		(_u getVariable "NB_lane") params ["_id", "_e", "_wall"];
		if (_weapon != primaryWeapon _u || { isNull _e } || { isNull _bullet }) exitWith {};
		private _rec = [_id, parseNumber ((time - NB_zero) toFixed 3), animationState _u, [_u, _e, _wall] call NB_body, diag_frameNo];
		_bullet setVariable ["NB_issue", _rec];
		_bullet setVariable ["NB_rec", _rec];
		_bullet setVariable ["NB_from", getPosASL _bullet];
		NB_rows pushBack (["shot"] + _rec);
		_bullet addEventHandler ["HitPart", {
			params ["_bullet", "_hit", "", "_pos", "", "", "", "", "_surface"];
			private _rec = _bullet getVariable ["NB_rec", []];
			if (_rec isEqualTo [] || { _bullet getVariable ["NB_struck", false] }) exitWith {};
			_bullet setVariable ["NB_struck", true];
			private _from = _bullet getVariable ["NB_from", _pos];
			NB_rows pushBack ["impact", _rec select 0, _rec select 1, typeOf _hit, parseNumber ((_from distance2D _pos) toFixed 2), _surface,
				diag_frameNo, _bullet getVariable ["NB_through", -1]];
		}];
		_bullet addEventHandler ["Penetrated", {
			params ["_bullet", "_hit"];
			private _rec = _bullet getVariable ["NB_rec", []];
			if (_rec isEqualTo []) exitWith {};
			if (_bullet getVariable ["NB_through", -1] < 0) then { _bullet setVariable ["NB_through", diag_frameNo]; };
			NB_rows pushBack ["through", _rec select 0, _rec select 1, typeOf _hit, diag_frameNo, _bullet getVariable ["NB_struck", false]];
		}];
	}];
	_e addEventHandler ["HitPart", {
		(_this select 0) params ["", "", "_bullet"];
		private _rec = _bullet getVariable ["NB_issue", []];
		if (_rec isEqualTo []) exitWith {};
		_bullet setVariable ["NB_issue", nil];
		NB_rows pushBack (["link"] + _rec);
	}];
} forEach _lanes;
private _wallUp = false;
while { time - _zero < _end } do {
	private _t = time - _zero;
	if (!_wallUp && { _t >= 8 }) then {
		_wallUp = true;
		{ (_x select 4) setPosATL (_x select 5) } forEach _lanes;
	};
	_men call BCB_sampleTrialTargets;
	{
		_x params ["_id", "_arm", "_u", "_e", "_wall", "_base", "_start", "_times", "_s"];
		_times params ["_fireAt", "_leanAt"];
		if (_fireAt >= 0 && { _t >= _fireAt } && { !("fire" in _s) }) then {
			_s set ["fire", true];
			(group _u) setCombatMode "YELLOW";
			_u setUnitCombatMode "YELLOW";
			NB_rows pushBack ["act", _id, _t, "fire", animationState _u];
		};
		if (_leanAt >= 0 && { _t >= _leanAt } && { !("lean" in _s) }) then {
			_s set ["lean", true];
			private _anim = animationState _u;
			if (_anim == "amovpknlmstpsraswrfldnon") then { _u playMoveNow "AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"; };
			NB_rows pushBack ["act", _id, _t, "lean", _anim];
		};
		if (_t >= 6) then {
			private _raw = _u targetKnowledge _e;
			NB_rows pushBack ["p", _id, parseNumber (_t toFixed 2), animationState _u,
				parseNumber (([_u, "VIEW", _e] checkVisibility [eyePos _u, eyePos _e]) toFixed 2),
				parseNumber (([_u, "FIRE", _e] checkVisibility [eyePos _u, aimPos _e]) toFixed 2),
				[_u, _e, _wall] call NB_body,
				parseNumber ((time - (_raw select 2)) toFixed 2), _raw select 1,
				assignedTarget _u == _e, [_u] call bcombat_fnc_task_get_name, currentCommand _u,
				parseNumber ((_u aimedAtTarget [_e]) toFixed 2)];
		};
	} forEach _lanes;
	sleep 0.1;
};
{ diag_log ("[nb] " + str _x) } forEach NB_rows;
diag_log format ["[nb] done rows=%1", count NB_rows];
[_men + _objects] call BCT_cleanup;
["nb"] call BCB_endIsolationCheck;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
