// Eight independent lanes, adapted from the position study. One mission is
// one repeat. Compare matching trial IDs. The starts are deliberately different.
// 0 working, 1 blind, 2 exposed BLUE, 3 opposed, 4 changing bearing,
// 5 ordinary rise, 6 partial torso, 7 opposed AUTO. Nothing supplies knowledge.
call BCB_beginIsolationCheck;
// Keep early admissions even if a later incoming reaction starts several moves.
private _savedLogSize = bcombat_owner_log_size;
bcombat_owner_log_size = 128;
private _roles = ["edge", "blind", "blue", "opposed", "turn", "rise", "partial", "auto"];
private _lanes = [];
private _men = [];
private _walls = [];
private _makeWall = {
	params ["_role", "_base"];
	private _model = switch (_role) do {
		case "rise": { "Land_HBarrier_3_F" };
		case "blue": { "Land_Stone_8m_F" };
		default { "Land_CncWall4_F" };
	};
	private _wall = createVehicle [_model, _base, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd [0, 0, [0, -0.23] select (_role == "rise")]);
	_walls pushBack _wall;
	_wall
};

// Observer truth only. Count the named wall as the first hit at each point.
BCB_haltScreen = {
	params ["_actor", "_enemy", "_wall", "_bones", "_lod"];
	private _from = eyePos _enemy;
	{
		private _to = _actor modelToWorldWorld (_actor selectionPosition [_x, _lod]);
		_wall in ((lineIntersectsSurfaces [_from, _to, _actor, _enemy, true, 1, "FIRE", "GEOM"]) param [0, []])
	} count _bones
};

{
	private _id = _forEachIndex;
	private _base = [1150 + 3050 * (_id mod 3), 1150 + 3050 * floor (_id / 3), 0];
	private _start = _base vectorAdd (switch (_x) do {
		case "rise": { [0, -6.8, 0] };
		case "blue": { [6, -2.65, 0] };
		case "blind": { [1.8, -6.35, 0] };
		case "partial": { [2.91, -6.35, 0] };
		default { [2.83, -6.35, 0] };
	});
	private _wall = if (_x in ["blind", "rise"]) then { objNull } else { [_x, _base] call _makeWall };
	private _actor = [west, _start] call BCT_spawnUnit;
	private _enemy = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	{
		[_x] call BCB_prepPassive;
		_x disableAI "PATH";
		[_x, _id] call BCB_watchTrialUnit;
		_men pushBack _x;
	} forEach [_actor, _enemy];
	_actor setPosATL _start;
	_actor setDir 0;
	_actor setUnitPos (["MIDDLE", "AUTO"] select (_x in ["auto", "rise"]));
	_enemy setPosATL (_base vectorAdd [0, 75, 0]);
	_enemy setDir 180;
	_enemy setUnitPos "UP";
	_lanes pushBack [_actor, _enemy, _wall, _base, _x, createHashMap];
} forEach _roles;
{ [[_x, 8] call BCT_waitUnitInit, "halt opening fixture should initialise"] call BCT_assertTrue } forEach _men;
sleep 8;
private _zero = time;
{
	_x params ["_actor", "_enemy", "_wall", "_base", "_role", "_stats"];
	if (isNull _wall) then {
		_wall = [_role, _base] call _makeWall;
		_x set [2, _wall];
	};
	_actor setVariable ["BCB_haltLane", [_enemy, _wall, _stats]];
	_actor addEventHandler ["FiredMan", {
		params ["_actor", "_weapon", "", "", "", "", "_bullet"];
		if (_weapon != primaryWeapon _actor) exitWith {};
		(_actor getVariable "BCB_haltLane") params ["_enemy", "_wall", "_stats"];
		if (isNull _enemy) exitWith {};
		private _count = [_actor, _enemy, _wall, ["pelvis", "spine2", "spine3"], "HitPoints"] call BCB_haltScreen;
		_stats set ["shots", (_stats getOrDefault ["shots", 0]) + 1];
		_bullet setVariable ["BCB_haltIssue", [_actor, _count]];
	}];
	_enemy addEventHandler ["HitPart", {
		(_this select 0) params ["", "_from", "_bullet"];
		(_bullet getVariable ["BCB_haltIssue", [objNull, 0]]) params ["_actor", "_count"];
		if (isNull _actor || { _actor != _from }) exitWith {};
		_bullet setVariable ["BCB_haltIssue", nil];
		private _stats = (_actor getVariable "BCB_haltLane") select 2;
		private _key = ["otherHits", "screenHits"] select (_count == 3);
		_stats set [_key, (_stats getOrDefault [_key, 0]) + 1];
	}];
	if (_role != "blue") then {
		(group _actor) setCombatMode "YELLOW";
		_actor setUnitCombatMode "YELLOW";
	};
	_actor enableAI "PATH";
} forEach _lanes;

// Observe from the actual hostile eyes, independently of destination or claim.
// Joint observation requires a current personal fix within 2 m horizontally.
// earlyJoint is the same condition in the fixed six seconds from 4 to 10 s.
private _opposed = false;
private _removed = false;
private _ordered = false;
while { time - _zero < _window } do {
	private _t = time - _zero;
	if (!_removed) then { _men call BCB_sampleTrialTargets; };
	{
		_x params ["_actor", "_enemy", "_wall", "_base", "_role", "_stats"];
		if (!_opposed && { _t >= 12 }) then {
			if (_role in ["opposed", "auto"]) then {
				(group _enemy) setCombatMode "YELLOW";
				_enemy setUnitCombatMode "YELLOW";
			};
			if (_role == "turn") then { _enemy setPosATL (_base vectorAdd [-18, 70, 0]); };
		};
		if (_t >= 30) then {
			if (!_removed) then { deleteVehicle _enemy; };
			if (!_ordered && { _t >= 35 }) then {
				private _goal = _base vectorAdd [0, -20, 0];
				_stats set ["gap", _actor distance2D _goal];
				_actor doMove _goal;
			};
			continue;
		};
		private _body = [_actor, _enemy, _wall, ["pelvis", "spine2", "spine3"], "HitPoints"] call BCB_haltScreen;
		private _both = ([_actor, _enemy, _wall, ["leftshoulder", "rightshoulder"], "Memory"] call BCB_haltScreen) == 2;
		private _raw = _actor targetKnowledge _enemy;
		private _view = [_actor, "VIEW", _enemy];
		private _joint = _body == 3 && { ([_actor, _raw, time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
			&& { (_raw select 6) distance2D _enemy < 2 }
			&& { _view checkVisibility [eyePos _actor, eyePos _enemy] > 0.5 || { _view checkVisibility [eyePos _actor, aimPos _enemy] > 0.5 } };
		private _early = _t >= 4 && { _t < 10 };
		if (_body == 3) then {
			private _since = _stats getOrDefault ["since", _t];
			_stats set ["since", _since];
			if (_t - _since >= 1 && { !("first" in _stats) }) then { _stats set ["first", _since]; };
		} else { _stats deleteAt "since"; };
		{
			if (_x select 1) then {
				private _key = _x select 0;
				_stats set [_key, (_stats getOrDefault [_key, 0]) + 1];
			};
		} forEach [
			["samples", true], ["early", _early], ["earlyJoint", _early && _joint], ["joint", _joint],
			["screen", _body == 3], ["partial", _body in [1, 2]], ["shoulders", _both && _body == 3],
			["exposed", [_actor, _enemy] call BCB_isExposed], ["stationaryOpen", _body < 3 && vectorMagnitude velocity _actor < 0.5],
			["rise", stance _actor == "STAND" && { (_actor getVariable ["bcombat_peek_stance", ""]) != "" }]
		];
	} forEach _lanes;
	_opposed = _t >= 12;
	_removed = _t >= 30;
	_ordered = _t >= 35;
	sleep 0.1;
};

{
	_x params ["_actor", "", "", "_base", "_role", "_stats"];
	private _samples = _stats getOrDefault ["samples", 0];
	private _early = _stats getOrDefault ["early", 0];
	[_samples > 0 && _early > 0 && "gap" in _stats, "halt opening fixture should measure all windows"] call BCT_assertTrue;
	[count ([_actor] call BCT_ownerEntries) < bcombat_owner_log_size, "halt opening journal should span the encounter"] call BCT_assertTrue;
	private _entries = ([_actor] call BCT_ownerEntries) select { (_x select 0) >= _zero && { (_x select 1) == "cover" } };
	private _pairs = [
		["role", _role], ["samples", _samples], ["earlyJoint", (_stats getOrDefault ["earlyJoint", 0]) / (_early max 1)],
		["firstScreen", _stats getOrDefault ["first", "na"]],
		["haltRequests", { (_x select [2, 2]) isEqualTo ["requested", "halt"] } count _entries],
		["haltHolds", { (_x select [2, 2]) isEqualTo ["holding", "halt"] } count _entries],
		["reactive", { (_x select 2) == "requested" && { (_x select 3) in ["incoming fire", "hit"] } } count _entries],
		["claimsEnd", [0, 1] select ([_actor, "move"] call bcombat_fnc_owner_holds)],
		["progress", (_stats getOrDefault ["gap", 0]) - (_actor distance2D (_base vectorAdd [0, -20, 0]))]
	];
	{ _pairs pushBack [_x, _stats getOrDefault [_x, 0]]; } forEach ["shots", "screenHits", "otherHits"];
	{ _pairs pushBack [_x, (_stats getOrDefault [_x, 0]) / (_samples max 1)]; } forEach ["joint", "screen", "partial", "shoulders", "exposed", "stationaryOpen", "rise"];
	[_name, _forEachIndex, _pairs] call BCB_emit;
} forEach _lanes;
[_men + _walls] call BCT_cleanup;
BCB_haltScreen = nil;
bcombat_owner_log_size = _savedLogSize;
[_name] call BCB_endIsolationCheck;
