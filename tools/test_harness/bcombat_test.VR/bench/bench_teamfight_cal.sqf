// Calibration, minimal-observer overhead control, focused micro-controls and
// conditional 48v48 stress pass for multi-squad teamfight benchmarks (VR).

call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_observer.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west, east];

private _scenarios = [
	["cal_broken_8v8_w", 120, 1, "cal8", "w"],
	["cal_broken_8v8_e", 120, 1, "cal8", "e"],
	["broken_ground_24v24_minimal_w", 150, 1, "minimal24", "w"],
	["broken_ground_24v24_searches_w", 150, 1, "searches24", "w"],
	["broken_ground_24v24_norecords_w", 150, 1, "norecords24", "w"],
	["ctrl_quiet_turn", 100, 1, "quiet_turn", "w"],
	["ctrl_useful_vs_blind", 90, 1, "useful_vs_blind", "w"],
	["ctrl_blocked_interrupted", 90, 1, "blocked_int", "w"],
	["stress_broken_48v48_w", 150, 1, "stress48", "w"]
];

{
	_x params ["_name", "_window", "_trials", "_kind", "_orient"];
	if !([_name] call BCB_runScenario) then { continue; };

	private _origin = [3000, 3000, 0];
	private _atkSide = if (_orient == "w") then { west } else { east };
	private _defSide = if (_orient == "w") then { east } else { west };
	private _mode = if (_kind == "minimal24") then { "minimal" } else { "full" };
	private _objs = [];
	private _objMeta = [];
	private _squads = [];
	private _events = [];

	switch (_kind) do {
		case "cal8": {
			private _built = [_origin, false] call BTF_buildBrokenGround;
			_objs = _built select 0;
			_objMeta = _built select 1;
			private _a1p = _origin vectorAdd [0, 14, 0];
			private _d1p = _origin vectorAdd [0, 142, 0];
			private _a1g = _origin vectorAdd [0, 214, 0];
			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s2 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			_squads = [
				createHashMapFromArray [["name","A1_Cal"],["role","cal_assault"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"]],
				createHashMapFromArray [["name","D1_Cal"],["role","cal_def"],["isAtk",false],["side",_defSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]]
			];
			[_squads select 0, _a1g, false] call BTF_setSquadGoal;
		};

		// Exact mirrors of broken_ground_24v24_w: with minimal observation to measure observer cost, with every
		// cover search timed, and with the mod's action records left off to measure what they cost. Only the second
		// wraps a function of the mod.
		case "minimal24";
		case "searches24";
		case "norecords24": {
			private _built = [_origin, false] call BTF_buildBrokenGround;
			_objs = _built select 0;
			_objMeta = _built select 1;
			private _a1p = _origin vectorAdd [-68, 12, 0];
			private _a2p = _origin vectorAdd [56, 12, 0];
			private _a3p = _origin vectorAdd [0, 8, 0];
			private _d1p = _origin vectorAdd [-6, 158, 0];
			private _d2p = _origin vectorAdd [0, 226, 0];
			private _d3p = _origin vectorAdd [78, 248, 0];
			private _a1g = _origin vectorAdd [-68, 178, 0];
			private _a2g = _origin vectorAdd [56, 178, 0];
			private _a3g1 = _origin vectorAdd [0, 86, 0];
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
				[40, { params ["_sqs"]; [_sqs select 5, BTF_origin vectorAdd [-28, 168, 0], false] call BTF_setSquadGoal; }, "D3_Counter_advance"],
				[60, { params ["_sqs"]; [_sqs select 3, BTF_origin vectorAdd [-64, 198, 0], false] call BTF_setSquadGoal; }, "D1_Screen_shift_west"],
				[70, { params ["_sqs"]; [_sqs select 2, BTF_origin vectorAdd [0, 174, 0], false] call BTF_setSquadGoal; }, "A3_Support_push_north"]
			];
		};

		case "quiet_turn": {
			private _a1p = _origin vectorAdd [0, 10, 0];
			private _a1g = _origin vectorAdd [0, 230, 0];
			private _a1e = _origin vectorAdd [170, 110, 0];
			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "WEDGE", 8, "COMBAT"] call BTF_spawnSquad;
			_squads = [
				createHashMapFromArray [["name","A1_QuietTurn"],["role","ctrl_quiet_turn"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"],["editTime",45],["editGoalPos",_a1e]]
			];
			[_squads select 0, _a1g, false] call BTF_setSquadGoal;
			_events = [
				[45, { params ["_sqs", "", "_el"]; [_sqs select 0, BTF_origin vectorAdd [170, 110, 0], true, _el] call BTF_setSquadGoal; }, "quiet_route_edit"]
			];
		};

		case "useful_vs_blind": {
			// Two 8-soldier squads side by side: A1 behind low H-barriers (usable cover),
			// A2 behind tall concrete walls (blind fence). Opponents engage then shift at 30 s.
			{
				_x params ["_cls", "_off", "_dir", "_k"];
				private _r = [_cls, _origin vectorAdd _off, _dir, _k] call BTF_placeProp;
				_objs pushBack (_r select 0);
				_objMeta pushBack (_r select 1);
			} forEach [
				["Land_HBarrier_5_F", [-48, 28, 0], 0, "low"],
				["Land_HBarrier_5_F", [-38, 28, 0], 0, "low"],
				["Land_HBarrier_5_F", [-28, 28, 0], 0, "low"],
				["Land_CncWall4_F", [28, 28, 0], 0, "tall"],
				["Land_CncWall4_F", [36, 28, 0], 0, "tall"],
				["Land_CncWall4_F", [44, 28, 0], 0, "tall"],
				["Land_CncWall4_F", [52, 28, 0], 0, "tall"],
				["Land_HBarrier_5_F", [-38, 128, 0], 0, "low"],
				["Land_HBarrier_5_F", [40, 128, 0], 0, "low"]
			];
			private _a1p = _origin vectorAdd [-38, 24, 0];
			private _a2p = _origin vectorAdd [40, 24, 0];
			private _d1p = _origin vectorAdd [-38, 132, 0];
			private _d2p = _origin vectorAdd [40, 132, 0];
			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s2 = [_atkSide, _a2p, 0, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s3 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			private _s4 = [_defSide, _d2p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			_squads = [
				createHashMapFromArray [["name","A1_LowOpening"],["role","ctrl_useful"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",[]],["axisDir",0],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","A2_BlindFence"],["role","ctrl_blind"],["isAtk",true],["side",_atkSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_a2p],["goalPos",[]],["axisDir",0],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D1_OppLow"],["role","ctrl_opp1"],["isAtk",false],["side",_defSide],["group",_s3 select 0],["units",_s3 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]],
				createHashMapFromArray [["name","D2_OppBlind"],["role","ctrl_opp2"],["isAtk",false],["side",_defSide],["group",_s4 select 0],["units",_s4 select 1],["initPos",_d2p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]]
			];
			_events = [
				[30, {
					params ["_sqs"];
					[_sqs select 2, BTF_origin vectorAdd [-10, 146, 0], false] call BTF_setSquadGoal;
					[_sqs select 3, BTF_origin vectorAdd [76, 146, 0], false] call BTF_setSquadGoal;
				}, "ctrl_opp_shift"]
			];
		};

		case "blocked_int": {
			// Blocked cover lane + forced leader pause / command interruption control.
			{
				_x params ["_cls", "_off", "_dir", "_k"];
				private _r = [_cls, _origin vectorAdd _off, _dir, _k] call BTF_placeProp;
				_objs pushBack (_r select 0);
				_objMeta pushBack (_r select 1);
			} forEach [
				["Land_CncWall4_F", [-6, 54, 0], 0, "tall"],
				["Land_CncWall4_F", [2, 54, 0], 0, "tall"],
				["Land_Cargo20_military_green_F", [10, 56, 0], 0, "tall"],
				["Land_HBarrier_3_F", [-18, 92, 0], 0, "low"],
				["Land_HBarrier_3_F", [16, 92, 0], 0, "low"],
				["Land_HBarrier_5_F", [0, 140, 0], 0, "low"]
			];
			private _a1p = _origin vectorAdd [0, 12, 0];
			private _a1g = _origin vectorAdd [0, 190, 0];
			private _d1p = _origin vectorAdd [0, 146, 0];
			private _s1 = [_atkSide, _a1p, 0, "YELLOW", "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
			private _s2 = [_defSide, _d1p, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
			_squads = [
				createHashMapFromArray [["name","A1_BlockedInt"],["role","ctrl_blocked"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",0],["combatMode","YELLOW"],["formation","WEDGE"],["editTime",42],["editGoalPos",_origin vectorAdd [95, 130, 0]]],
				createHashMapFromArray [["name","D1_BlockedOpp"],["role","ctrl_opp"],["isAtk",false],["side",_defSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",180],["combatMode","YELLOW"],["formation","LINE"]]
			];
			[_squads select 0, _a1g, false] call BTF_setSquadGoal;
			_events = [
				[42, { params ["_sqs", "", "_el"]; [_sqs select 0, BTF_origin vectorAdd [95, 130, 0], true, _el] call BTF_setSquadGoal; }, "ctrl_interrupt_edit"]
			];
		};

		case "stress48": {
			// 48v48 stress pass (6x8 vs 6x8 = 96 soldiers) on wide broken ground.
			private _built = [_origin, true] call BTF_buildBrokenGround;
			_objs = _built select 0;
			_objMeta = _built select 1;
			private _atkXs = [-154, -92, -32, 32, 92, 154];
			private _atkModes = ["YELLOW", "RED", "YELLOW", "YELLOW", "RED", "YELLOW"];
			private _defXs = [-144, -84, -26, 26, 84, 144];
			private _defYs = [146, 212, 142, 214, 148, 224];
			{
				private _ap = _origin vectorAdd [_x, 12, 0];
				private _ag = _origin vectorAdd [_x, 224, 0];
				private _cm = _atkModes select _forEachIndex;
				private _s = [_atkSide, _ap, 0, _cm, "WEDGE", 8, "AWARE"] call BTF_spawnSquad;
				private _sq = createHashMapFromArray [
					["name", format ["A%1_Stress", _forEachIndex + 1]], ["role", "stress_atk"],
					["isAtk", true], ["side", _atkSide], ["group", _s select 0], ["units", _s select 1],
					["initPos", _ap], ["goalPos", _ag], ["axisDir", 0], ["combatMode", _cm], ["formation", "WEDGE"]
				];
				[_sq, _ag, false] call BTF_setSquadGoal;
				_squads pushBack _sq;
			} forEach _atkXs;
			{
				private _dp = _origin vectorAdd [_x, _defYs select _forEachIndex, 0];
				private _s = [_defSide, _dp, 180, "YELLOW", "LINE", 8, "COMBAT"] call BTF_spawnSquad;
				_squads pushBack createHashMapFromArray [
					["name", format ["D%1_Stress", _forEachIndex + 1]], ["role", "stress_def"],
					["isAtk", false], ["side", _defSide], ["group", _s select 0], ["units", _s select 1],
					["initPos", _dp], ["goalPos", []], ["axisDir", 180], ["combatMode", "YELLOW"], ["formation", "LINE"]
				];
			} forEach _defXs;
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
		["mode", _mode],
		["timeSearches", _kind == "searches24"],
		["records", _kind != "norecords24"],
		["squads", _squads],
		["objects", _objMeta],
		["events", _events]
	]] call BTF_runObservedFight;

	[_squads, _objs] call BTF_cleanupFight;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_player_positions_until = -1;
