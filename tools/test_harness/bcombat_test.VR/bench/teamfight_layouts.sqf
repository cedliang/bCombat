// Shared squad spawner, cover geometry builders and scenario definitions
// for multi-squad teamfight benchmarks (VR and Altis).
// No scripted reveal calls; normal perception, live opposition, damage ON,
// and standard bCombat gameplay defaults.

BTF_westSquadClasses = [
	"B_Soldier_SL_F",
	"B_Soldier_TL_F",
	"B_Soldier_AR_F",
	"B_Soldier_GL_F",
	"B_soldier_M_F",
	"B_medic_F",
	"B_Soldier_F",
	"B_Soldier_F"
];

BTF_eastSquadClasses = [
	"O_Soldier_SL_F",
	"O_Soldier_TL_F",
	"O_Soldier_AR_F",
	"O_Soldier_GL_F",
	"O_soldier_M_F",
	"O_medic_F",
	"O_Soldier_F",
	"O_Soldier_F"
];

// Spawn a balanced 8-soldier (or N-soldier) squad with standard gear and damage enabled.
// Returns [group, units].
BTF_spawnSquad = {
	params ["_side", "_centerPos", "_dir", "_combatMode", "_formation", ["_size", 8], ["_behaviour", "AWARE"], ["_findSafe", false]];
	private _classes = if (_side == west) then { BTF_westSquadClasses } else { BTF_eastSquadClasses };
	private _grp = createGroup [_side, true];
	private _units = [];
	private _fwd = [sin _dir, cos _dir, 0];
	private _right = [cos _dir, -(sin _dir), 0];
	for "_i" from 0 to (_size - 1) do {
		private _row = floor (_i / 2);
		private _col = ([-1, 1] select (_i mod 2)) * (1.8 + 0.6 * _row);
		private _back = -2.6 * _row;
		private _pos = (_centerPos vectorAdd (_right vectorMultiply _col)) vectorAdd (_fwd vectorMultiply _back);
		_pos set [2, 0];
		if (_findSafe) then {
			private _safe = _pos findEmptyPosition [0, 12, "B_Soldier_F"];
			if (_safe isNotEqualTo [] && { !(surfaceIsWater _safe) }) then {
				_pos = [_safe select 0, _safe select 1, 0];
			};
		};
		private _cls = _classes select (_i mod (count _classes));
		private _u = _grp createUnit [_cls, _pos, [], 0, "NONE"];
		_u setPosATL _pos;
		_u setDir _dir;
		_u allowDamage true;
		_u allowFleeing 0;
		_units pushBack _u;
	};
	_grp setBehaviour _behaviour;
	_grp setCombatMode _combatMode;
	_grp setFormation _formation;
	_grp setSpeedMode "NORMAL";
	[_grp, _units]
};

// Place a cover obstacle on VR and record its geometry metadata for replay rendering.
// Returns [object, metaTuple].
// Two houses are set 10 cm over the ground. Set exactly on level ground, or up to 10 cm into it, Arma finds hardly any way
// through their doors: a soldier told to go in or out stays where he is. From 3 cm up it does (probes/real_ground, houses).
BTF_raisedHouses = ["Land_i_House_Small_01_V1_F", "Land_i_House_Big_01_V1_F"];
BTF_placeProp = {
	params ["_class", "_pos", "_dir", "_kind"];
	if (_class in BTF_raisedHouses) then { _pos = _pos vectorAdd [0, 0, 0.1] };
	private _obj = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
	_obj setDir _dir;
	_obj setPosATL _pos;
	private _bb = boundingBoxReal _obj;
	private _w = abs (((_bb select 1) select 0) - ((_bb select 0) select 0));
	private _l = abs (((_bb select 1) select 1) - ((_bb select 0) select 1));
	private _h = abs (((_bb select 1) select 2) - ((_bb select 0) select 2));
	[_obj, [_class, _pos, _dir, _w, _l, _h, _kind]]
};

// Build broken-ground VR terrain around _origin (~340 m wide, ~310 m deep along +Y).
// Mixes usable low barriers (sandbags, H-barriers, low concrete) with tall blind fences/walls
// and scattered stone sheds/containers so both productive cover and blind-fence traps occur naturally.
// Returns [objectsToDelete, objectMetaList].
BTF_buildBrokenGround = {
	params ["_origin", ["_wide", false]];
	private _specs = [
		// Attacker approach belt (y = 35..65) - scattered low cover & stone walls
		["Land_BagFence_Long_F", [-82, 42, 0], 5, "low"],
		["Land_HBarrier_3_F", [-58, 48, 0], -8, "low"],
		["Land_Stone_4m_F", [-26, 44, 0], 10, "low"],
		["Land_BagFence_Long_F", [2, 46, 0], 0, "low"],
		["Land_HBarrier_3_F", [30, 44, 0], 6, "low"],
		["Land_CncWall4_F", [64, 48, 0], -5, "tall"],
		["Land_BagFence_Long_F", [86, 42, 0], 12, "low"],

		// Overwatch / mid-south belt (y = 85..112) - central low firing line + flank blind fences & low walls
		["Land_Stone_8m_F", [-92, 94, 0], 12, "low"],
		["Land_CncWall4_F", [-66, 98, 0], 0, "tall"],
		["Land_HBarrier_3_F", [-48, 102, 0], 8, "low"],
		["Land_HBarrier_5_F", [-16, 92, 0], 0, "low"],
		["Land_BagFence_Long_F", [0, 90, 0], 0, "low"],
		["Land_HBarrier_5_F", [16, 92, 0], 0, "low"],
		["Land_CncWall4_F", [48, 98, 0], 0, "tall"],
		["Land_HBarrier_3_F", [60, 96, 0], -6, "low"],
		["Land_Wall_IndCnc_4_F", [80, 104, 0], 4, "tall"],
		["Land_i_Stone_Shed_V1_F", [-108, 108, 0], 0, "building"],
		["Land_Cargo20_military_green_F", [104, 106, 0], 15, "tall"],

		// Contested middle broken belt (y = 138..178) - forward screen & fence-vs-low pairs
		["Land_HBarrier_3_F", [-86, 146, 0], -6, "low"],
		["Land_Wall_IndCnc_4_F", [-64, 152, 0], 0, "tall"],
		["Land_BagFence_Long_F", [-44, 148, 0], 12, "low"],
		["Land_i_Stone_Shed_V1_F", [-22, 158, 0], 90, "building"],
		["Land_CncBarrier_F", [-4, 146, 0], 0, "low"],
		["Land_HBarrier_3_F", [14, 150, 0], -5, "low"],
		["Land_CncWall4_F", [42, 152, 0], 0, "tall"],
		["Land_HBarrier_3_F", [54, 150, 0], 6, "low"],
		["Land_Wall_IndCnc_4_F", [74, 148, 0], -8, "tall"],
		["Land_Stone_8m_F", [96, 154, 0], 10, "low"],
		["Land_CncBarrierMedium4_F", [-34, 174, 0], 0, "low"],
		["Land_CncWall4_F", [24, 176, 0], 0, "tall"],

		// Main defensive ridge belt (y = 205..238) - mixed low firing positions & tall walls
		["Land_Stone_8m_F", [-92, 214, 0], 5, "low"],
		["Land_HBarrier_5_F", [-66, 218, 0], 0, "low"],
		["Land_CncWall4_F", [-42, 222, 0], 0, "tall"],
		["Land_HBarrier_3_F", [-18, 216, 0], -4, "low"],
		["Land_BagFence_Long_F", [2, 218, 0], 0, "low"],
		["Land_HBarrier_5_F", [26, 218, 0], 4, "low"],
		["Land_Wall_IndCnc_4_F", [54, 222, 0], 0, "tall"],
		["Land_HBarrier_3_F", [76, 216, 0], -8, "low"],
		["Land_i_Stone_Shed_V1_F", [98, 220, 0], 0, "building"],
		["Land_Cargo20_military_green_F", [-8, 238, 0], 90, "tall"],

		// Eastern route-edit flank cover (x = 135..235, y = 80..215)
		["Land_HBarrier_3_F", [144, 118, 0], 90, "low"],
		["Land_CncWall4_F", [158, 154, 0], 85, "tall"],
		["Land_BagFence_Long_F", [178, 128, 0], 90, "low"],
		["Land_Stone_8m_F", [194, 168, 0], 95, "low"],
		["Land_HBarrier_5_F", [214, 146, 0], 90, "low"],
		["Land_i_Stone_Shed_V1_F", [228, 184, 0], 0, "building"]
	];

	if (_wide) then {
		// Extra outer flanks for 48v48 stress pass (x = -190..-125 and +130..+200).
		_specs append [
			["Land_HBarrier_5_F", [-164, 52, 0], 0, "low"],
			["Land_CncWall4_F", [-148, 108, 0], 0, "tall"],
			["Land_HBarrier_3_F", [-174, 152, 0], 6, "low"],
			["Land_Stone_8m_F", [-154, 216, 0], -5, "low"],
			["Land_HBarrier_5_F", [152, 52, 0], 0, "low"],
			["Land_CncWall4_F", [164, 106, 0], 0, "tall"],
			["Land_HBarrier_3_F", [156, 214, 0], 4, "low"],
			["Land_Stone_8m_F", [186, 216, 0], -4, "low"]
		];
	};

	private _objs = [];
	private _meta = [];
	{
		_x params ["_cls", "_off", "_dir", "_kind"];
		private _res = [_cls, _origin vectorAdd _off, _dir, _kind] call BTF_placeProp;
		_objs pushBack (_res select 0);
		_meta pushBack (_res select 1);
	} forEach _specs;
	[_objs, _meta]
};

// Build a VR defended village with 3 parallel north-south streets, cross-alleys,
// houses, compound walls and low perimeter barriers.
BTF_buildVrVillage = {
	params ["_origin"];
	private _specs = [
		// Approach cover south of village (y = 35..58)
		["Land_Stone_8m_F", [-64, 44, 0], 0, "low"],
		["Land_BagFence_Long_F", [-34, 48, 0], 5, "low"],
		["Land_HBarrier_3_F", [0, 44, 0], 0, "low"],
		["Land_BagFence_Long_F", [36, 48, 0], -5, "low"],
		["Land_Stone_8m_F", [66, 44, 0], 0, "low"],

		// Row 1 village perimeter (y = 85..105) - 3 parallel street corridors at x = -48, 0, +48
		["Land_i_Stone_HouseSmall_V1_F", [-74, 92, 0], 0, "building"],
		["Land_Wall_IndCnc_4_F", [-56, 86, 0], 0, "tall"],
		["Land_HBarrier_3_F", [-38, 94, 0], 0, "low"],
		["Land_i_House_Small_01_V1_F", [-24, 96, 0], 0, "building"],
		["Land_BagFence_Long_F", [-2, 88, 0], 0, "low"],
		["Land_i_House_Small_01_V1_F", [24, 96, 0], 180, "building"],
		["Land_CncWall4_F", [40, 88, 0], 0, "tall"],
		["Land_HBarrier_3_F", [58, 94, 0], 0, "low"],
		["Land_i_Stone_HouseSmall_V1_F", [76, 92, 0], 180, "building"],

		// Row 2 town center & cross-alley (y = 135..160)
		["Land_i_House_Big_01_V1_F", [-76, 146, 0], 90, "building"],
		["Land_Stone_8m_F", [-54, 142, 0], 90, "low"],
		["Land_CncWall4_F", [-36, 148, 0], 0, "tall"],
		["Land_i_Stone_Shed_V1_F", [-22, 148, 0], 0, "building"],
		["Land_HBarrier_5_F", [0, 144, 0], 0, "low"],
		["Land_i_Stone_Shed_V1_F", [22, 148, 0], 180, "building"],
		["Land_Wall_IndCnc_4_F", [36, 148, 0], 0, "tall"],
		["Land_Stone_8m_F", [56, 142, 0], 90, "low"],
		["Land_i_House_Big_01_V1_F", [76, 146, 0], 270, "building"],

		// Row 3 northern town blocks & defensive compound (y = 192..218)
		["Land_i_House_Small_01_V1_F", [-72, 202, 0], 0, "building"],
		["Land_HBarrier_3_F", [-48, 196, 0], 0, "low"],
		["Land_i_House_Big_01_V1_F", [-22, 204, 0], 0, "building"],
		["Land_CncWall4_F", [-4, 194, 0], 0, "tall"],
		["Land_BagFence_Long_F", [8, 196, 0], 0, "low"],
		["Land_i_House_Big_01_V1_F", [24, 204, 0], 180, "building"],
		["Land_HBarrier_3_F", [48, 196, 0], 0, "low"],
		["Land_i_House_Small_01_V1_F", [74, 202, 0], 180, "building"]
	];
	private _objs = [];
	private _meta = [];
	{
		_x params ["_cls", "_off", "_dir", "_kind"];
		private _res = [_cls, _origin vectorAdd _off, _dir, _kind] call BTF_placeProp;
		_objs pushBack (_res select 0);
		_meta pushBack (_res select 1);
	} forEach _specs;
	[_objs, _meta]
};

// Helper to issue or edit a group MOVE waypoint and update squad observer axis/goal.
BTF_setSquadGoal = {
	params ["_sq", "_goalPos", ["_isEdit", false], ["_elapsed", 0]];
	private _grp = _sq get "group";
	private _curIdx = currentWaypoint _grp;
	if (_isEdit) then {
		private _esMap = _sq get "editStartPos";
		{
			if (alive _x) then { _esMap set [_x getVariable "BTF_uid", getPosATL _x]; };
		} forEach (_sq get "units");
		private _ldr = leader _grp;
		private _refPos = if (!isNull _ldr && { alive _ldr }) then { getPosATL _ldr } else { _sq get "initPos" };
		private _newAxis = _refPos getDir _goalPos;
		if (_curIdx < count waypoints _grp) then {
			[_grp, _curIdx] setWaypointPosition [_goalPos, 0];
		} else {
			private _wp = _grp addWaypoint [_goalPos, 0];
			_wp setWaypointType "MOVE";
			_grp setCurrentWaypoint _wp;
		};
		_sq set ["edited", true];
		_sq set ["editAt", time];
		_sq set ["curGoalPos", _goalPos];
		_sq set ["curAxisDir", _newAxis];
	} else {
		private _wp = _grp addWaypoint [_goalPos, 0];
		_wp setWaypointType "MOVE";
		_wp setWaypointCompletionRadius 12;
		_sq set ["curGoalPos", _goalPos];
	};
};

// Wait for bcombat_init_done on all units in the scenario. A build with bCombat switched off initialises nobody.
BTF_waitAllInit = {
	params ["_units", "_label"];
	if !(missionNamespace getVariable ["bcombat_enable", true]) exitWith {
		diag_log text format ["[BCOMBAT_TEST] INFO %1: bCombat is switched off, plain Arma soldiers", _label];
		sleep 0.5;
	};
	private _ready = [{
		(_units findIf { !(_x getVariable ["bcombat_init_done", false]) }) < 0
	}, 12, 0.1] call BCT_waitUntil;
	[_ready, format ["%1: all %2 fixture units should initialize", _label, count _units]] call BCT_assertTrue;
};

// Cleanup all units, groups and placed obstacles.
BTF_cleanupFight = {
	params ["_squads", "_objs"];
	private _units = [];
	private _groups = [];
	{
		_units append (_x get "units");
		_groups pushBack (_x get "group");
	} forEach _squads;
	[_units] call BCT_cleanup;
	{ if (!isNull _x) then { deleteGroup _x; }; } forEach _groups;
	{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _objs;
};
