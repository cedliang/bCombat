// Log-only probe: every setting and environment value a benchmark mission really has, and every change of one. See README.md.
BSD_log = { diag_log text ("[BSD] " + (_this select 0) + " " + str (_this select 1)); };
BSD_def = { (cba_settings_default getVariable [_this, []]) param [0, "<none>"] };
BSD_scalars = { private _o = []; { private _d = _x call BSD_def; private _v = missionNamespace getVariable [_x, "<nil>"]; if !(_v isEqualTo _d) then { _o pushBack [_x, _v, _d]; }; } forEach cba_settings_allSettings; _o };
BSD_arrays = { ["bcombat_debug_levels","bcombat_suppressive_fire_duration","bcombat_suppressive_fire_distance","bcombat_grenades_distance","bcombat_grenades_timeout","bcombat_smoke_grenades_distance","bcombat_smoke_grenades_timeout","bcombat_cover_radius","bcombat_targeting_max_distance","bcombat_overwatch_max_distance","bcombat_allowed_sides","bcombat_allowed_groups","bcombat_allowed_units"] apply { [_x, +(missionNamespace getVariable [_x, "<nil>"])] } };
BSD_now = { [call BSD_scalars, call BSD_arrays] };
["frame0", [time, diag_frameNo, missionNamespace getVariable ["cba_settings_ready", false], BCT_bootSuppressionDuration]] call BSD_log;
["count", [count cba_settings_allSettings, count (cba_settings_allSettings select { _x select [0,8] == "bcombat_" })]] call BSD_log;
["boot_diff", call BSD_scalars] call BSD_log;
{ ["boot_array", _x] call BSD_log; } forEach (call BSD_arrays);
["env", [isDedicated, hasInterface, isMultiplayer, worldName, date, difficulty, difficultyOption "reducedDamage", viewDistance, getObjectViewDistance, getTerrainGrid, overcast, rain, fog, wind, count allPlayers]] call BSD_log;
[] spawn {
	private _last = [];
	private _fn = createHashMap;
	{ if (_x select [0,12] == "bcombat_fnc_") then { _fn set [_x, str (missionNamespace getVariable _x)]; }; } forEach allVariables missionNamespace;
	private _lastFn = [];
	private _seen = createHashMap;
	private _wasReady = false;
	while { true } do {
		isNil {
			private _ready = missionNamespace getVariable ["cba_settings_ready", false];
			if (_ready && !_wasReady) then { _wasReady = true; ["ready", [time, diag_frameNo]] call BSD_log; };
			private _now = call BSD_now;
			if !(_now isEqualTo _last) then {
				private _old = if (_last isEqualTo []) then { [[], []] } else { _last };
				["change", [time toFixed 2, missionNamespace getVariable ["BCT_currentTest", ""], _now select 0, (_now select 1) select { !(_x in (_old select 1)) }]] call BSD_log;
				_last = _now;
			};
			{
				private _k = [missionNamespace getVariable ["BCT_currentTest", ""], "detail", [_x] call bcombat_fnc_is_in_detail_range, "distance", bcombat_degradation_distance];
				if (_x getVariable ["bcombat_init_done", false] && { !(str _k in _seen) }) then { _seen set [str _k, true]; ["detail", _k] call BSD_log; };
			} forEach allUnits;
			private _f = [];
			{ if (str (missionNamespace getVariable [_x, ""]) != _y) then { _f pushBack _x; }; } forEach _fn;
			_f sort true;
			if !(_f isEqualTo _lastFn) then { ["functions", [time toFixed 2, missionNamespace getVariable ["BCT_currentTest", ""], _f]] call BSD_log; _lastFn = _f; };
			{
				private _k = [missionNamespace getVariable ["BCT_currentTest", ""], typeOf _x, skill _x toFixed 2, (_x skill "aimingAccuracy") toFixed 2, (_x skillFinal "aimingAccuracy") toFixed 3, (_x skillFinal "spotDistance") toFixed 3, (_x skillFinal "general") toFixed 3];
				if !(str _k in _seen) then { _seen set [str _k, true]; ["skill", _k] call BSD_log; };
			} forEach allUnits;
		};
		sleep 0.5;
	};
};
