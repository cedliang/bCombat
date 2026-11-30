// -----------------------------------
// bCombat Debug, Telemetry & Diagnostics (MP-Safe)
// -----------------------------------
// DEBUG LEVELS (0-9 reserved):
//  0 = unclassified / startup messages
//  1 = bCombat FSM internal loop
//  2 = Skill related messages
//  3 = Target related messages
//  4 = Cover related messages
//  5 = suppression.fsm event only
//  6 = tasks
//  7 = stance
//  8 = suppression help / open fire / return fire
//  9 = Incoming fire messages
// 10 = Event Handlers
// 20 = Stop / overwatch
// 30 = Move to cover
// 40 = Suppressive fire
// 50 = danger (bcombat_fnc_danger)
// 60 = hearing (bcombat_fnc_soundalert)
// -----------------------------------

if (isNil "bcombat_stats") then {
	bcombat_stats = createHashMap;
};
if (isNil "bcombat_debug_markers") then {
	bcombat_debug_markers = createHashMap;
};
if (isNil "bcombat_debug_show_text") then {
	bcombat_debug_show_text = false;
};
if (isNil "bcombat_stats_handle") then {
	bcombat_stats_handle = scriptNull;
};
if (isNil "bcombat_debug_marker_handle") then {
	bcombat_debug_marker_handle = scriptNull;
};
if (isNil "bcombat_fps_handle") then {
	bcombat_fps_handle = scriptNull;
};

// Emits filtered RPT logs and strictly local systemChat (never globalChat).
// Accepts either a pre-formatted string or a lazy code block evaluated only when enabled.
bcombat_fnc_debug = {
	params [["_msg", "", ["", {}]], ["_level", 0, [0]]];

	if (!bcombat_debug_enable) exitWith {};
	if !(_level in bcombat_debug_levels) exitWith {};

	private _text = if (_msg isEqualType {}) then { call _msg } else { _msg };

	diag_log format ["%1 [%2 v%3] Frame:%4 L%5: %6", time, bcombat_short_name, bcombat_version, diag_frameNo, _level, _text];

	if (bcombat_debug_chat && { hasInterface }) then {
		systemChat format ["%1 - %2", time, _text];
	};
};

// Headless-safe telemetry counter backed by missionNamespace HashMap `bcombat_stats`.
// Guarded by bcombat_dev_mode so production runs incur zero allocation overhead.
bcombat_fnc_increment_player_stat = {
	if (!bcombat_dev_mode) exitWith {};

	private _key = if (_this isEqualType []) then { _this param [0, "", [""]] } else { _this };
	if !(_key isEqualType "" && { _key != "" }) exitWith {};

	bcombat_stats set [_key, (bcombat_stats getOrDefault [_key, 0]) + 1];
};

// Local-only HUD stats readout reading from bcombat_stats (never touches `player`).
bcombat_fnc_stats = {
	if (!hasInterface) exitWith {};

	if (!scriptDone bcombat_stats_handle) exitWith {};

	bcombat_stats_handle = [] spawn {
		while { bcombat_dev_mode } do {
			private _str2 = bcombat_stats getOrDefault ["bcombat_stats_throw_smoke", 0];
			private _str3 = bcombat_stats getOrDefault ["bcombat_stats_move_cover", 0];
			private _str5 = bcombat_stats getOrDefault ["bcombat_stats_fire", 0];
			private _str6 = bcombat_stats getOrDefault ["bcombat_stats_return_fire", 0];
			private _str7 = bcombat_stats getOrDefault ["bcombat_stats_suppress", 0];
			private _str8 = bcombat_stats getOrDefault ["bcombat_stats_watch_six", 0];
			private _str9 = bcombat_stats getOrDefault ["bcombat_stats_hear", 0];
			private _str10 = bcombat_stats getOrDefault ["bcombat_stats_hear_grenade", 0];
			private _str11 = bcombat_stats getOrDefault ["bcombat_stats_hear_raw", 0];
			private _str12 = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets1", 0];
			private _str13 = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0];
			private _str14 = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets3", 0];

			hintSilent format [
				"TIME: %1\n--------\nsmoke: %2\ncover: %3\nfire: %4\nreturn fire: %5\nsuppress: %6\nwatchsix: %7\nhear: %8\nhear grenade: %9\nhear RAW: %10\nBULLETS1: %11\nBULLETS2: %12\nBULLETS3: %13",
				round time, _str2, _str3, _str5, _str6, _str7, _str8, _str9, _str10, _str11, _str12, _str13, _str14
			];
			sleep 1;
		};

		bcombat_stats_handle = scriptNull;
	};
};

// Removes all local Draw3D / marker / stats overlays cleanly.
bcombat_fnc_debug_stop = {
	if (!isNil "bcombat_debug_draw3d_eh") then {
		removeMissionEventHandler ["Draw3D", bcombat_debug_draw3d_eh];
		bcombat_debug_draw3d_eh = nil;
	};

	if (!scriptDone bcombat_debug_marker_handle) then {
		terminate bcombat_debug_marker_handle;
	};
	bcombat_debug_marker_handle = scriptNull;

	{
		deleteMarkerLocal _y;
	} forEach bcombat_debug_markers;
	bcombat_debug_markers = createHashMap;

	if (!scriptDone bcombat_stats_handle) then {
		terminate bcombat_stats_handle;
	};
	bcombat_stats_handle = scriptNull;
};

// Single hasInterface-only Draw3D MissionEH + *Local map marker overlay (zero global objects/markers).
bcombat_fnc_debug_balloons = {
	if (!hasInterface) exitWith {};

	if (isNil "bcombat_debug_draw3d_eh") then {
		bcombat_debug_draw3d_eh = addMissionEventHandler ["Draw3D", {
			if (!bcombat_enable || { !bcombat_dev_mode } || { visibleMap }) exitWith {};

			private _camPos = positionCameraToWorld [0, 0, 0];
			private _maxDistSqr = 150 * 150;

			{
				if (alive _x && { !(_x isKindOf "VirtualMan_F") } && { _x getVariable ["bcombat_initialized", false] }) then {
					private _pos = ASLToAGL (getPosASLVisual _x);
					if ((_camPos distanceSqr _pos) <= _maxDistSqr) then {
						private _level = _x getVariable ["bcombat_suppression_level", 0];
						private _color = switch (true) do {
							case (fleeing _x): { [0.9, 0.0, 0.9, 0.95] };
							case (_level == 0): { [1, 1, 1, 0.9] };
							case (_level <= 25): { [0.1, 0.9, 0.1, 0.95] };
							case (_level <= 50): { [0.2, 0.4, 1.0, 0.95] };
							case (_level <= 75): { [0.95, 0.9, 0.1, 0.95] };
							default { [0.95, 0.15, 0.15, 0.95] };
						};

						private _label = if (bcombat_debug_show_text) then {
							private _taskName = [_x] call bcombat_fnc_task_get_name;
							if (_taskName == "") then { _taskName = "none"; };
							format [
								"%1 lv=%2 ac=%3 %4 %5 tsk=%6%7",
								_x,
								_level,
								(round ((_x skill "aimingAccuracy") * 10)) / 10,
								behaviour _x,
								combatMode _x,
								_taskName,
								["", " [OW]"] select (_x getVariable ["bcombat_stop_overwatch", false])
							]
						} else {
							format [
								"lv=%1%2",
								_level,
								["", " [OW]"] select (_x getVariable ["bcombat_stop_overwatch", false])
							]
						};

						private _iconPos = [_pos select 0, _pos select 1, (_pos select 2) + 2.2];
						drawIcon3D ["\a3\ui_f\data\map\markers\military\dot_ca.paa", _color, _iconPos, 0.6, 0.6, 0, _label, 1, 0.032, "RobotoCondensed"];
					};
				};
			} forEach allUnits;
		}];
	};

	if (scriptDone bcombat_debug_marker_handle) then {
		bcombat_debug_marker_handle = [] spawn {
			while { bcombat_dev_mode } do {
				if (bcombat_enable && { visibleMap }) then {
					private _activeKeys = createHashMap;

					{
						if (alive _x && { !(_x isKindOf "VirtualMan_F") } && { _x getVariable ["bcombat_initialized", false] }) then {
							private _key = str _x;
							_activeKeys set [_key, true];

							private _marker = bcombat_debug_markers get _key;
							if (isNil "_marker") then {
								_marker = createMarkerLocal [format ["bcombat_local_m_%1", _key], getPosATL _x];
								_marker setMarkerShapeLocal "ICON";
								_marker setMarkerTypeLocal "mil_triangle";
								_marker setMarkerColorLocal (["ColorBlue", "ColorRed"] select ((side _x) getFriend west < 0.6));
								bcombat_debug_markers set [_key, _marker];
							};

							_marker setMarkerPosLocal (getPosATL _x);
							if (fleeing _x) then {
								_marker setMarkerTypeLocal "mil_dot";
							} else {
								_marker setMarkerTypeLocal "mil_triangle";
								_marker setMarkerDirLocal (getDir _x);
							};
						};
					} forEach allUnits;

					// Remove local markers for dead or deleted units
					private _staleKeys = [];
					{
						if !(_x in _activeKeys) then {
							deleteMarkerLocal _y;
							_staleKeys pushBack _x;
						};
					} forEach bcombat_debug_markers;

					{
						bcombat_debug_markers deleteAt _x;
					} forEach _staleKeys;
				};

				sleep 0.5;
			};

			{
				deleteMarkerLocal _y;
			} forEach bcombat_debug_markers;
			bcombat_debug_markers = createHashMap;
			bcombat_debug_marker_handle = scriptNull;
		};
	};
};

// Detailed 3D overlay toggle (reuses the single Draw3D MissionEH instead of spawning per-unit threads).
bcombat_fnc_debug_text = {
	if (!hasInterface) exitWith {};
	bcombat_debug_show_text = true;
	call bcombat_fnc_debug_balloons;
};

// Local-only FPS readout (no longer mutates bcombat_fnc_is_active).
bcombat_fnc_fps = {
	if (!hasInterface) exitWith {};
	if (!scriptDone bcombat_fps_handle) exitWith {};

	bcombat_fps_handle = [] spawn {
		sleep 1;

		private _min = -1;
		private _sum = 0;
		private _dt = 0;

		while { bcombat_dev_mode } do {
			private _t0 = diag_tickTime;
			sleep 0.1;
			private _t1 = diag_tickTime;
			private _step = (_t1 - _t0) max 0.001;

			_dt = _dt + _step;
			private _minfps = diag_fpsMin;
			_sum = _sum + (diag_fps * _step);

			if (_min == -1 || { _minfps < _min }) then {
				_min = _minfps;
			};

			private _msg = format ["Time: %1\nFPS: %2\nFPS MIN: %3\nFPS AVG: %4", round time, round diag_fps, round _min, round (_sum / _dt)];
			hintSilent _msg;
		};

		bcombat_fps_handle = scriptNull;
	};
};
