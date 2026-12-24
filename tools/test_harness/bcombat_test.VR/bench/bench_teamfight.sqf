// Multi-squad 24v24 VR benchmark panel (opt-in via `run_tests.py ab -k bench_teamfight`).
// Normal perception (no reveal), live opposition, damage enabled, standard bCombat defaults.
// Every scenario provides mirrored _w (West attacks / East defends) and _e (East attacks / West defends)
// orientations on identical terrain geometry and squad roles.

call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_observer.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";

private _savedDetail = bcombat_degradation_distance;
// Who was asked about a renewed formation order, who got one and what he did next (docs/plans/alarm_renewal.md).
private _savedLevels = +bcombat_debug_levels;
bcombat_debug_levels pushBackUnique 80;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west, east];

private _scenarios = [
	["broken_ground_24v24_w", 150, 1, "broken_ground", "w"],
	["broken_ground_24v24_e", 150, 1, "broken_ground", "e"],
	["village_24v24_w", 150, 1, "village", "w"],
	["village_24v24_e", 150, 1, "village", "e"],
	["waypointless_shift_24v24_w", 150, 1, "waypointless", "w"],
	["waypointless_shift_24v24_e", 150, 1, "waypointless", "e"],
	["route_edit_24v24_w", 150, 1, "route_edit", "w"],
	["route_edit_24v24_e", 150, 1, "route_edit", "e"]
];

{
	_x params ["_name", "_window", "_trials", "_layout", "_orient"];
	if !([_name] call BCB_runScenario) then { continue; };

	private _origin = [3000, 3000, 0];
	private _atkSide = if (_orient == "w") then { west } else { east };
	private _defSide = if (_orient == "w") then { east } else { west };

	private _built = if (_layout == "village") then {
		[_origin] call BTF_buildVrVillage
	} else {
		[_origin, false] call BTF_buildBrokenGround
	};
	_built params ["_objs", "_objMeta"];

	private _squads = [];
	private _events = [];

	switch (_layout) do {
		case "broken_ground": {
			private _a1p = _origin vectorAdd [-68, 12, 0];
			private _a2p = _origin vectorAdd [56, 12, 0];
			private _a3p = _origin vectorAdd [0, 8, 0];
			// Defenders spawn just north (behind) the y=146..152 and y=214..222 cover belts.
			private _d1p = _origin vectorAdd [-6, 158, 0];
			private _d2p = _origin vectorAdd [0, 226, 0];
			private _d3p = _origin vectorAdd [78, 248, 0];

			private _a1g = _origin vectorAdd [-68, 178, 0];
			private _a2g = _origin vectorAdd [56, 178, 0];
			private _a3g1 = _origin vectorAdd [0, 86, 0];
			private _a3g2 = _origin vectorAdd [0, 174, 0];

			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s2 = [_atkSide, _a2p, 0, "RED", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s3 = [_atkSide, _a3p, 0, "YELLOW", "LINE", 8, "AWARE"] call BTF_spawnSquad;
			private _s4 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s5 = [_defSide, _d2p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s6 = [_defSide, _d3p, 180, "RED", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;

			_squads = [
				createHashMapFromArray [["name","A1_AssaultL"],["role","assault_yellow"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"]],
				createHashMapFromArray [["name","A2_AssaultR"],["role","assault_red"],["isAtk",true],["side",_atkSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_a2p],["goalPos",_a2g],["axisDir",0],["combatMode","RED"],["formation","WEDGE"]],
				createHashMapFromArray [["name","A3_Support"],["role","support_push"],["isAtk",true],["side",_atkSide],["group",_s3 select 0],["units",_s3 select 1],["initPos",_a3p],["goalPos",_a3g1],["axisDir",0],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D1_Screen"],["role","screen_shift"],["isAtk",false],["side",_defSide],["group",_s4 select 0],["units",_s4 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D2_Anchor"],["role","anchor_def"],["isAtk",false],["side",_defSide],["group",_s5 select 0],["units",_s5 select 1],["initPos",_d2p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D3_Counter"],["role","counter_red"],["isAtk",false],["side",_defSide],["group",_s6 select 0],["units",_s6 select 1],["initPos",_d3p],["goalPos",[]],["axisDir",180],["combatMode","RED"],["formation","WEDGE"]]
			];

			[_squads select 0, _a1g, false] call BTF_setSquadGoal;
			[_squads select 1, _a2g, false] call BTF_setSquadGoal;
			[_squads select 2, _a3g1, false] call BTF_setSquadGoal;

			_events = [
				[40, {
					params ["_sqs"];
					private _cGoal = BTF_origin vectorAdd [-28, 168, 0];
					[_sqs select 5, _cGoal, false] call BTF_setSquadGoal;
				}, "D3_Counter_advance"],
				[60, {
					params ["_sqs"];
					private _sGoal = BTF_origin vectorAdd [-64, 198, 0];
					[_sqs select 3, _sGoal, false] call BTF_setSquadGoal;
				}, "D1_Screen_shift_west"],
				[70, {
					params ["_sqs"];
					private _pGoal = BTF_origin vectorAdd [0, 174, 0];
					[_sqs select 2, _pGoal, false] call BTF_setSquadGoal;
				}, "A3_Support_push_north"]
			];
		};

		case "village": {
			private _a1p = _origin vectorAdd [-48, 14, 0];
			private _a2p = _origin vectorAdd [48, 14, 0];
			private _a3p = _origin vectorAdd [0, 12, 0];
			private _d1p = _origin vectorAdd [0, 114, 0];
			private _d2p = _origin vectorAdd [-44, 166, 0];
			private _d3p = _origin vectorAdd [48, 212, 0];

			private _a1g = _origin vectorAdd [-48, 168, 0];
			private _a2g = _origin vectorAdd [48, 168, 0];
			private _a3g = _origin vectorAdd [0, 164, 0];

			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "COLUMN", 8, "AWARE"] call BTF_spawnSquad;
			private _s2 = [_atkSide, _a2p, 0, "RED", "COLUMN", 8, "AWARE"] call BTF_spawnSquad;
			private _s3 = [_atkSide, _a3p, 0, "YELLOW", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s4 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s5 = [_defSide, _d2p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s6 = [_defSide, _d3p, 180, "RED", "COLUMN", 8, "AWARE"] call BTF_spawnSquad;

			_squads = [
				createHashMapFromArray [["name","A1_StreetW"],["role","street_yellow"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",0],["combatMode","YELLOW"],["formation","COLUMN"]],
				createHashMapFromArray [["name","A2_StreetE"],["role","street_red"],["isAtk",true],["side",_atkSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_a2p],["goalPos",_a2g],["axisDir",0],["combatMode","RED"],["formation","COLUMN"]],
				createHashMapFromArray [["name","A3_Center"],["role","center_yellow"],["isAtk",true],["side",_atkSide],["group",_s3 select 0],["units",_s3 select 1],["initPos",_a3p],["goalPos",_a3g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"]],
				createHashMapFromArray [["name","D1_Perimeter"],["role","perimeter_def"],["isAtk",false],["side",_defSide],["group",_s4 select 0],["units",_s4 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D2_Square"],["role","square_def"],["isAtk",false],["side",_defSide],["group",_s5 select 0],["units",_s5 select 1],["initPos",_d2p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D3_Reserve"],["role","reserve_shift"],["isAtk",false],["side",_defSide],["group",_s6 select 0],["units",_s6 select 1],["initPos",_d3p],["goalPos",[]],["axisDir",180],["combatMode","RED"],["formation","COLUMN"]]
			];

			[_squads select 0, _a1g, false] call BTF_setSquadGoal;
			[_squads select 1, _a2g, false] call BTF_setSquadGoal;
			[_squads select 2, _a3g, false] call BTF_setSquadGoal;

			_events = [
				[50, {
					params ["_sqs"];
					private _rGoal = BTF_origin vectorAdd [0, 148, 0];
					[_sqs select 5, _rGoal, false] call BTF_setSquadGoal;
				}, "D3_Reserve_shift_center"]
			];
		};

		case "waypointless": {
			// Focal side starts in COMBAT with NO waypoints behind the south/mid cover belt.
			// Opponent starts within natural engagement range (~105 m) and shifts position at 45 s and 95 s.
			private _a1p = _origin vectorAdd [-62, 86, 0];
			private _a2p = _origin vectorAdd [56, 86, 0];
			private _a3p = _origin vectorAdd [0, 82, 0];
			private _d1p = _origin vectorAdd [-52, 188, 0];
			private _d2p = _origin vectorAdd [4, 194, 0];
			private _d3p = _origin vectorAdd [62, 188, 0];

			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s2 = [_atkSide, _a2p, 0, "RED", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s3 = [_atkSide, _a3p, 0, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s4 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s5 = [_defSide, _d2p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s6 = [_defSide, _d3p, 180, "RED", "WEDGE", 8, "COMBAT"] call BTF_spawnSquad;

			_squads = [
				createHashMapFromArray [["name","A1_FreeL"],["role","waypointless_yellow"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",[]],["axisDir",0],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","A2_FreeR"],["role","waypointless_red"],["isAtk",true],["side",_atkSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_a2p],["goalPos",[]],["axisDir",0],["combatMode","RED"],["formation","LINE"]],
				createHashMapFromArray [["name","A3_FreeC"],["role","waypointless_yellow"],["isAtk",true],["side",_atkSide],["group",_s3 select 0],["units",_s3 select 1],["initPos",_a3p],["goalPos",[]],["axisDir",0],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D1_ShiftE"],["role","opp_shift1"],["isAtk",false],["side",_defSide],["group",_s4 select 0],["units",_s4 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D2_ShiftN"],["role","opp_shift2"],["isAtk",false],["side",_defSide],["group",_s5 select 0],["units",_s5 select 1],["initPos",_d2p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D3_ShiftW"],["role","opp_shift3"],["isAtk",false],["side",_defSide],["group",_s6 select 0],["units",_s6 select 1],["initPos",_d3p],["goalPos",[]],["axisDir",180],["combatMode","RED"],["formation","WEDGE"]]
			];

			_events = [
				[45, {
					params ["_sqs"];
					[_sqs select 3, BTF_origin vectorAdd [38, 198, 0], false] call BTF_setSquadGoal;
					[_sqs select 4, BTF_origin vectorAdd [0, 242, 0], false] call BTF_setSquadGoal;
					[_sqs select 5, BTF_origin vectorAdd [-48, 168, 0], false] call BTF_setSquadGoal;
				}, "opponent_shift_1"],
				[95, {
					params ["_sqs"];
					[_sqs select 3, BTF_origin vectorAdd [88, 152, 0], false] call BTF_setSquadGoal;
					[_sqs select 4, BTF_origin vectorAdd [-64, 212, 0], false] call BTF_setSquadGoal;
				}, "opponent_shift_2"]
			];
		};

		case "route_edit": {
			private _a1p = _origin vectorAdd [-64, 14, 0];
			private _a2p = _origin vectorAdd [48, 14, 0];
			private _a3p = _origin vectorAdd [-6, 10, 0];
			private _d1p = _origin vectorAdd [-6, 158, 0];
			private _d2p = _origin vectorAdd [0, 226, 0];
			private _d3p = _origin vectorAdd [168, 168, 0];

			private _a1g = _origin vectorAdd [-64, 184, 0];
			private _a2g = _origin vectorAdd [48, 184, 0];
			private _a3g = _origin vectorAdd [-6, 184, 0];

			private _a1e = _origin vectorAdd [195, 118, 0];
			private _a2e = _origin vectorAdd [215, 156, 0];
			private _a3e = _origin vectorAdd [198, 138, 0];

			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s2 = [_atkSide, _a2p, 0, "RED", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s3 = [_atkSide, _a3p, 0, "YELLOW", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s4 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s5 = [_defSide, _d2p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s6 = [_defSide, _d3p, 270, "RED", "LINE", 8, "COMBAT"] call BTF_spawnSquad;

			_squads = [
				createHashMapFromArray [["name","A1_EditL"],["role","edit_yellow"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"],["editTime",55],["editGoalPos",_a1e]],
				createHashMapFromArray [["name","A2_EditR"],["role","edit_red"],["isAtk",true],["side",_atkSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_a2p],["goalPos",_a2g],["axisDir",0],["combatMode","RED"],["formation","WEDGE"],["editTime",55],["editGoalPos",_a2e]],
				createHashMapFromArray [["name","A3_EditC"],["role","edit_yellow"],["isAtk",true],["side",_atkSide],["group",_s3 select 0],["units",_s3 select 1],["initPos",_a3p],["goalPos",_a3g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"],["editTime",55],["editGoalPos",_a3e]],
				createHashMapFromArray [["name","D1_Screen"],["role","screen_def"],["isAtk",false],["side",_defSide],["group",_s4 select 0],["units",_s4 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D2_Anchor"],["role","anchor_def"],["isAtk",false],["side",_defSide],["group",_s5 select 0],["units",_s5 select 1],["initPos",_d2p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D3_EastFlank"],["role","flank_def"],["isAtk",false],["side",_defSide],["group",_s6 select 0],["units",_s6 select 1],["initPos",_d3p],["goalPos",[]],["axisDir",270],["combatMode","RED"],["formation","LINE"]]
			];

			[_squads select 0, _a1g, false] call BTF_setSquadGoal;
			[_squads select 1, _a2g, false] call BTF_setSquadGoal;
			[_squads select 2, _a3g, false] call BTF_setSquadGoal;

			_events = [
				[55, {
					params ["_sqs", "", "_el"];
					[_sqs select 0, BTF_origin vectorAdd [195, 118, 0], true, _el] call BTF_setSquadGoal;
					[_sqs select 1, BTF_origin vectorAdd [215, 156, 0], true, _el] call BTF_setSquadGoal;
					[_sqs select 2, BTF_origin vectorAdd [198, 138, 0], true, _el] call BTF_setSquadGoal;
				}, "route_edit_east"]
			];
		};
	};

	private _allUnits = [];
	{ _allUnits append (_x get "units"); } forEach _squads;
	[_allUnits, _name] call BTF_waitAllInit;

	[createHashMapFromArray [
		["scenario", _name],
		["world", worldName],
		["orientation", _orient],
		["origin", _origin],
		["window", _window],
		["mode", "full"],
		["squads", _squads],
		["objects", _objMeta],
		["events", _events]
	]] call BTF_runObservedFight;

	[_squads, _objs] call BTF_cleanupFight;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_debug_levels = _savedLevels;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_player_positions_until = -1;
