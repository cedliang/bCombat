// 24 against 24 with cover close together: ground of 160 by 190 m where every thing has its nearest neighbour 9 to 18 m away, along
// the axis of the fight as well as across it. For what a soldier does between one cover and the next, and at corners in a fight.
//   close_free_24v24    the focal side has no waypoint and no command and begins in COMBAT, 75 m from the enemy. Each squad
//                       knows of the one it faces. The enemy's squads move at 45 and 95 s
//   close_red_24v24     the same with all three focal squads in RED
//   close_attack_24v24  the focal side has MOVE waypoints through the ground, the enemy defends it and nobody knows of anybody
// _w: the focal side is west. _e: it is east, on the same ground. Squads, observer and readers are those of bench_teamfight. Spacing
// and the share of tall things follow a survey of real ground (docs/research/probes/real_ground). Each scene measures its own ground
// at the start and fails if it is not as said here.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_observer.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";

private _saved = [bcombat_degradation_distance, bcombat_danger_max_distance, +bcombat_allowed_sides];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west, east];

private _scenarios = [
	["close_free_24v24_w", 150, 1, "free", "w"],
	["close_free_24v24_e", 150, 1, "free", "e"],
	["close_red_24v24_w", 150, 1, "red", "w"],
	["close_red_24v24_e", 150, 1, "red", "e"],
	["close_attack_24v24_w", 150, 1, "attack", "w"],
	["close_attack_24v24_e", 150, 1, "attack", "e"]
];

// 16 rows of 10, every other row half a place to the side. The offsets, kinds and turns repeat by fixed rules, so the ground is the
// same in every run. Of ten things one is a house, two are low and seven are tall. Half of them stand along the axis of the fight.
private _build = {
	params ["_origin"];
	private _objs = [];
	private _meta = [];
	for "_r" from 0 to 15 do {
		for "_c" from 0 to 9 do {
			private _at = [
				-76 + 16 * _c + 8 * (_r mod 2) + ([0, 2, -2, 1, -1, 2, 0, -2] select ((3 * _r + 5 * _c) mod 8)),
				36 + 12 * _r + ([0, 1.5, -1.5, 0, 1, -1, 2, -2] select ((5 * _r + 3 * _c) mod 8)),
				0
			];
			private _n = _r + _c;
			([
				["Land_BagFence_Long_F", "low"], [["Land_i_Stone_Shed_V1_F", "Land_i_House_Small_02_V1_F"] select (_r mod 2), "building"], ["Land_Wall_IndCnc_4_F", "tall"],
				["Land_CncWall4_F", "tall"], ["Land_Cargo10_grey_F", "tall"], ["Land_HBarrier_3_F", "low"], ["Land_Wall_IndCnc_4_F", "tall"], ["Land_CncWall4_F", "tall"],
				["Land_Wall_IndCnc_4_F", "tall"], ["Land_Cargo10_grey_F", "tall"]
			] select ((7 * _r + 3 * _c) mod 10)) params ["_class", "_kind"];
			([_class, _origin vectorAdd _at, [0, 90, 10, 80, -10, 90, 0, 100] select ((_r + 3 * _c) mod 8), _kind] call BTF_placeProp) params ["_obj", "_line"];
			_objs pushBack _obj;
			_meta pushBack _line;
		};
	};
	[_objs, _meta]
};

{
	_x params ["_name", "_window", "_trials", "_layout", "_orient"];
	if !([_name] call BCB_runScenario) then { continue };
	private _origin = [3000, 3000, 0];
	private _atkSide = [east, west] select (_orient == "w");
	private _defSide = [west, east] select (_orient == "w");
	([_origin] call _build) params ["_objs", "_objMeta"];

	// The ground as built: each thing's nearest neighbour, and its nearest one that is 5 m or more further along the axis.
	private _places = _objs apply { getPosATL _x };
	private _near = _places apply { private _p = _x; selectMin ((_places select { _x isNotEqualTo _p }) apply { _x distance2D _p }) };
	private _ahead = [];
	{
		private _p = _x;
		private _further = _places select { (_x select 1) - (_p select 1) >= 5 };
		if (_further isNotEqualTo []) then { _ahead pushBack (selectMin (_further apply { _x distance2D _p })) };
	} forEach _places;
	{ _x sort true } forEach [_near, _ahead];
	private _mid = { _this select floor (count _this / 2) };
	diag_log text format ["[BCOMBAT_TEST] INFO %1 ground: %2 things, nearest neighbour %3 m (%4 to %5), nearest further along %6 m (%7 to %8)", _name, count _objs,
		(_near call _mid) toFixed 1, (_near select 0) toFixed 1, (selectMax _near) toFixed 1, (_ahead call _mid) toFixed 1, (_ahead select 0) toFixed 1, (selectMax _ahead) toFixed 1];
	[_objs findIf { isNull _x } < 0 && { (_near select 0) >= 8 } && { selectMax _near <= 20 } && { selectMax _ahead <= 22 }, _name + ": the cover is not as close together as it should be"] call BCT_assertTrue;

	private _squads = [];
	private _squad = {
		params ["_id", "_role", "_focal", "_x", "_y", "_mode", "_formation", "_behaviour", ["_goal", []]];
		private _side = [_defSide, _atkSide] select _focal;
		private _dir = [180, 0] select _focal;
		private _at = _origin vectorAdd [_x, _y, 0];
		([_side, _at, _dir, _mode, _formation, 8, _behaviour, true] call BTF_spawnSquad) params ["_group", "_units"];
		if (_goal isNotEqualTo []) then { _goal = _origin vectorAdd _goal };
		private _sq = createHashMapFromArray [["name", _id], ["role", _role], ["isAtk", _focal], ["side", _side], ["group", _group], ["units", _units], ["initPos", _at],
			["goalPos", _goal], ["axisDir", _dir], ["combatMode", _mode], ["formation", _formation]];
		_squads pushBack _sq;
		if (_goal isNotEqualTo []) then { [_sq, _goal, false] call BTF_setSquadGoal };
	};
	private _events = [];
	private _free = _layout in ["free", "red"];
	(["waypointless_yellow", "YELLOW"] apply { [_x, ["waypointless_red", "RED"] select (_x == "YELLOW")] select (_layout == "red") }) params ["_role", "_mode"];
	if (_free) then {
		["A1_FreeL", _role, true, -48, 88, _mode, "LINE", "COMBAT"] call _squad;
		["A2_FreeR", "waypointless_red", true, 48, 88, "RED", "LINE", "COMBAT"] call _squad;
		["A3_FreeC", _role, true, 0, 88, _mode, "LINE", "COMBAT"] call _squad;
		["D1_ShiftE", "opp_shift1", false, -48, 163, "YELLOW", "LINE", "COMBAT"] call _squad;
		["D2_ShiftN", "opp_shift2", false, 0, 163, "YELLOW", "LINE", "COMBAT"] call _squad;
		["D3_ShiftW", "opp_shift3", false, 48, 163, "RED", "WEDGE", "COMBAT"] call _squad;
		_events = [
			[45, {
				params ["_sqs"];
				[_sqs select 3, BTF_origin vectorAdd [20, 176, 0], false] call BTF_setSquadGoal;
				[_sqs select 4, BTF_origin vectorAdd [0, 206, 0], false] call BTF_setSquadGoal;
				[_sqs select 5, BTF_origin vectorAdd [-40, 148, 0], false] call BTF_setSquadGoal;
			}, "opponent_shift_1"],
			[95, {
				params ["_sqs"];
				[_sqs select 3, BTF_origin vectorAdd [64, 140, 0], false] call BTF_setSquadGoal;
				[_sqs select 4, BTF_origin vectorAdd [-56, 184, 0], false] call BTF_setSquadGoal;
			}, "opponent_shift_2"]
		];
	} else {
		["A1_AssaultL", "assault_yellow", true, -48, 12, "YELLOW", "WEDGE", "AWARE", [-48, 188, 0]] call _squad;
		["A2_AssaultR", "assault_red", true, 48, 12, "RED", "WEDGE", "AWARE", [48, 188, 0]] call _squad;
		["A3_Centre", "assault_yellow", true, 0, 8, "YELLOW", "WEDGE", "AWARE", [0, 188, 0]] call _squad;
		["D1_Screen", "screen_def", false, 0, 118, "YELLOW", "LINE", "COMBAT"] call _squad;
		["D2_AnchorL", "anchor_def", false, -44, 160, "YELLOW", "LINE", "COMBAT"] call _squad;
		["D3_AnchorR", "anchor_def", false, 44, 160, "RED", "LINE", "COMBAT"] call _squad;
	};

	private _all = [];
	{ _all append (_x get "units") } forEach _squads;
	[_all, _name] call BTF_waitAllInit;
	private _focal = [];
	private _other = [];
	{ (if (_x get "isAtk") then { _focal } else { _other }) append (_x get "units") } forEach _squads;
	private _lines = 0;
	{
		private _a = _x;
		{ if ((lineIntersectsSurfaces [eyePos _a, eyePos _x, _a, _x, true, 1, "VIEW", "FIRE"]) isEqualTo []) then { _lines = _lines + 1 } } forEach _other;
	} forEach _focal;
	diag_log text format ["[BCOMBAT_TEST] INFO %1 at the start %2 of %3 pairs have a line, %4 of %5 soldiers stand under a roof", _name, _lines, count _focal * count _other,
		{ (lineIntersectsSurfaces [eyePos _x, eyePos _x vectorAdd [0, 0, 8], _x, objNull, true, 1, "GEOM"]) isNotEqualTo [] } count _all, count _all];
	if (_free) then {
		{
			private _pair = _x apply { _squads select _x };
			{
				_x params ["_who", "_whom"];
				{ (_who get "group") reveal [_x, 1.5] } forEach (_whom get "units");
			} forEach [_pair, [_pair select 1, _pair select 0]];
		} forEach [[0, 3], [1, 5], [2, 4]];
	};

	[createHashMapFromArray [["scenario", _name], ["world", worldName], ["orientation", _orient], ["origin", _origin], ["window", _window], ["mode", "full"],
		["squads", _squads], ["objects", _objMeta], ["events", _events]]] call BTF_runObservedFight;
	[_squads, _objs] call BTF_cleanupFight;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _saved select 0;
bcombat_danger_max_distance = _saved select 1;
bcombat_allowed_sides = _saved select 2;
bcombat_player_positions_until = -1;
