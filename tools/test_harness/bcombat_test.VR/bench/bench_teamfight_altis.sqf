// Real-terrain Altis 24v24 defended village benchmark (`--world Altis -k bench_teamfight_altis`).
// Uses Sofia (verified dry plateau with parallel streets, stone compound walls and fences).
// Exports real nearby Altis terrain houses and walls for offline replay rendering.

call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_observer.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";

[toLower worldName == "altis", format ["bench_teamfight_altis requires --world Altis (got %1)", worldName]] call BCT_assertTrue;

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west, east];

private _scenarios = [
	["altis_village_24v24_w", 150, 1, "w"],
	["altis_village_24v24_e", 150, 1, "e"],
	// The same village with attackers who have no waypoint and no command, two of the three squads in RED. Each squad knows of
	// the one it faces.
	["altis_free_24v24_w", 150, 1, "w"],
	["altis_free_24v24_e", 150, 1, "e"]
];

{
	_x params ["_name", "_window", "_trials", "_orient"];
	if !([_name] call BCB_runScenario) then { continue; };

	// Sofia town southwest-to-northeast corridor (axis ~45 deg, verified dry ground ~20 m ASL).
	private _origin = [25690, 21270, 0];
	private _atkSide = if (_orient == "w") then { west } else { east };
	private _defSide = if (_orient == "w") then { east } else { west };

	// Three parallel southwest approaches into Sofia against perimeter, town-square and reserve defenders.
	private _a1p = [25596, 21244, 0];
	private _a2p = [25668, 21172, 0];
	private _a3p = [25626, 21202, 0];
	private _d1p = [25714, 21276, 0];
	private _d2p = [25748, 21346, 0];
	private _d3p = [25812, 21338, 0];

	private _a1g = [25736, 21384, 0];
	private _a2g = [25808, 21312, 0];
	private _a3g = [25768, 21348, 0];

	// Verify dry land at every anchor point before spawning.
	{
		[!(surfaceIsWater _x), format ["Altis anchor in water: %1", _x]] call BCT_assertTrue;
	} forEach [_a1p, _a2p, _a3p, _d1p, _d2p, _d3p, _a1g, _a2g, _a3g];

	private _free = "altis_free" in _name;
	private _alarm = ["AWARE", "COMBAT"] select _free;
	private _s1 = [_atkSide, _a1p, 45, "YELLOW", "COLUMN", 8, _alarm, true] call BTF_spawnSquad;
	private _s2 = [_atkSide, _a2p, 45, "RED", "COLUMN", 8, _alarm, true] call BTF_spawnSquad;
	private _s3 = [_atkSide, _a3p, 45, ["YELLOW", "RED"] select _free, "WEDGE", 8, _alarm, true] call BTF_spawnSquad;
	private _s4 = [_defSide, _d1p, 225, "YELLOW", "LINE", 8, "COMBAT", true] call BTF_spawnSquad;
	private _s5 = [_defSide, _d2p, 225, "YELLOW", "LINE", 8, "COMBAT", true] call BTF_spawnSquad;
	private _s6 = [_defSide, _d3p, 225, "RED", "COLUMN", 8, "AWARE", true] call BTF_spawnSquad;

	private _squads = [
		createHashMapFromArray [["name","A1_SofiaN"],["role","street_yellow"],["isAtk",true],["side",_atkSide],["group",_s1 select 0],["units",_s1 select 1],["initPos",_a1p],["goalPos",_a1g],["axisDir",45],["combatMode","YELLOW"],["formation","COLUMN"]],
		createHashMapFromArray [["name","A2_SofiaS"],["role","street_red"],["isAtk",true],["side",_atkSide],["group",_s2 select 0],["units",_s2 select 1],["initPos",_a2p],["goalPos",_a2g],["axisDir",45],["combatMode","RED"],["formation","COLUMN"]],
		createHashMapFromArray [["name","A3_SofiaC"],["role","center_yellow"],["isAtk",true],["side",_atkSide],["group",_s3 select 0],["units",_s3 select 1],["initPos",_a3p],["goalPos",_a3g],["axisDir",45],["combatMode","YELLOW"],["formation","WEDGE"]],
		createHashMapFromArray [["name","D1_SofiaOuter"],["role","perimeter_def"],["isAtk",false],["side",_defSide],["group",_s4 select 0],["units",_s4 select 1],["initPos",_d1p],["goalPos",[]],["axisDir",225],["combatMode","YELLOW"],["formation","LINE"]],
		createHashMapFromArray [["name","D2_SofiaCore"],["role","square_def"],["isAtk",false],["side",_defSide],["group",_s5 select 0],["units",_s5 select 1],["initPos",_d2p],["goalPos",[]],["axisDir",225],["combatMode","YELLOW"],["formation","LINE"]],
		createHashMapFromArray [["name","D3_SofiaRes"],["role","reserve_shift"],["isAtk",false],["side",_defSide],["group",_s6 select 0],["units",_s6 select 1],["initPos",_d3p],["goalPos",[]],["axisDir",225],["combatMode","RED"],["formation","COLUMN"]]
	];

	if (_free) then {
		{ _x set ["goalPos", []]; } forEach (_squads select [0, 3]);
		(_squads select 2) set ["combatMode", "RED"];
	} else {
		[_squads select 0, _a1g, false] call BTF_setSquadGoal;
		[_squads select 1, _a2g, false] call BTF_setSquadGoal;
		[_squads select 2, _a3g, false] call BTF_setSquadGoal;
	};

	private _events = [
		[50, {
			params ["_sqs"];
			[_sqs select 5, [25710, 21310, 0], false] call BTF_setSquadGoal;
		}, "D3_SofiaRes_shift_core"]
	];

	// Export real Altis town houses, walls and fences within 210 m of arena center for replay rendering.
	private _terrainObjs = nearestTerrainObjects [_origin, ["HOUSE", "BUILDING", "WALL", "FENCE"], 210, false, true];
	private _objMeta = [];
	{
		if (count _objMeta >= 140) exitWith {};
		private _bb = boundingBoxReal _x;
		private _w = abs (((_bb select 1) select 0) - ((_bb select 0) select 0));
		private _l = abs (((_bb select 1) select 1) - ((_bb select 0) select 1));
		private _h = abs (((_bb select 1) select 2) - ((_bb select 0) select 2));
		if (_w max _l >= 2.0) then {
			private _kind = if (_h >= 3.2 && { (_w min _l) >= 3.0 }) then {
				"building"
			} else {
				if (_h >= 1.55) then { "tall" } else { "low" }
			};
			private _cls = typeOf _x;
			if (_cls == "") then { _cls = _kind; };
			_objMeta pushBack [_cls, getPosATL _x, getDir _x, _w, _l, _h, _kind];
		};
	} forEach _terrainObjs;

	private _allUnits = [];
	{ _allUnits append (_x get "units"); } forEach _squads;
	[_allUnits, _name] call BTF_waitAllInit;
	if (_free) then {
		{
			private _pair = _x apply { _squads select _x };
			{
				_x params ["_who", "_whom"];
				{ (_who get "group") reveal [_x, 1.5] } forEach (_whom get "units");
			} forEach [_pair, [_pair select 1, _pair select 0]];
		} forEach [[0, 4], [1, 3], [2, 3]];
	};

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

	[_squads, []] call BTF_cleanupFight;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_player_positions_until = -1;
