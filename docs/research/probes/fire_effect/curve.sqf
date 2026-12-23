// The response curve. Each wave holds one lane per cell (range x incoming fire), so every cell sees the same
// server load. Subject: a rifleman behind the low barrier, engaging a passive east rifleman who stands in the open
// at the lane's range. From FE_fireFrom to FE_fireTo s scripted 6.5 mm rounds come at him from that rifleman.
//   0-5 s acquisition, 5-20 s before, 20-40 s under fire, 40-65 s after (5 s bins, rows "bin").
// Fire per cell: "none" (control), a miss distance in metres from his eyes (random side, right over his head to
// left), "cover" (into the barrier's face), or "mix" (a quarter into the barrier, the rest 0.5-4 m).
// FE_params: [ranges, fires, waves, rounds per second, rounds per burst, first wave number, what-if settings,
// first grid cell (to keep a later call of the same mission on fresh ground), barrier (false: in the open, and "cover"
// rounds strike the ground 1.3 m in front of him)]
FE_params params [
	["_ranges", [50, 100, 200, 300]],
	["_fires", ["none", 0.5, 1.5, 3, 6, "cover"]],
	["_waves", 6],
	["_rateAll", 1],
	["_burstAll", 1],
	["_waveOffset", 0],
	["_settings", []],
	["_cellOffset", 0],
	["_barrier", true]
];
// [[global, value], ...]: bCombat settings for this call only (what-if arms), restored at the end.
private _saved = _settings apply { [_x select 0, missionNamespace getVariable (_x select 0)] };
{ missionNamespace setVariable [_x select 0, _x select 1]; diag_log text format ["[FE] setting %1=%2", _x select 0, _x select 1] } forEach _settings;
// Real shooters (fire "real:<set>"): east soldiers who engage the subject on their own, YELLOW only in the window.
FE_foeSets = createHashMapFromArray [
	["r1", [[0, "O_Soldier_F", "shooter"]]],
	["r2", [[-3, "O_Soldier_F", "shooter"], [3, "O_Soldier_F", "shooter"]]],
	["r4", [[-9, "O_Soldier_F", "shooter"], [-3, "O_Soldier_F", "shooter"], [3, "O_Soldier_F", "shooter"], [9, "O_Soldier_F", "shooter"]]],
	["ar", [[0, "O_Soldier_AR_F", "shooter"]]],
	["ar2", [[-3, "O_Soldier_AR_F", "shooter"], [3, "O_Soldier_F", "shooter"]]]
];
private _from = 20;
private _to = 40;
private _end = 65;
private _nBins = ceil (_end / FE_binLen);
private _cells = [];
{ private _r = _x; { _cells pushBack [_r, _x] } forEach _fires } forEach _ranges;
if (count _cells + _cellOffset > 25) exitWith { ["too many cells for one wave"] call BCT_fail; false };
private _efh = addMissionEventHandler ["EachFrame", { call FE_frame }];
for "_w" from 0 to (_waves - 1) do {
	private _wave = _w + _waveOffset;
	{
		_x params ["_r", "_spec"];
		// A fire is a miss, or [miss, rounds per second, rounds per burst] to override the call's rate and burst.
		private _f = _spec;
		private _rate = _rateAll;
		private _burst = _burstAll;
		if (_spec isEqualType []) then { _spec params ["_m", ["_rt", _rateAll], ["_bu", _burstAll]]; _f = _m; _rate = _rt; _burst = _bu };
		private _i = _forEachIndex + _cellOffset;
		private _origin = [600 + 1500 * (_i mod 5) + 230 * (_wave mod 6), 600 + 1500 * floor (_i / 5) + 60 * floor (_wave / 6)];
		private _real = _f isEqualType "" && { (_f select [0, 5]) == "real:" };
		private _foes = if (_real) then { FE_foeSets get (_f select [5]) } else { [[0, "O_Soldier_F", "target"]] };
		private _lane = [format ["w%1c%2", _wave, _i], _origin, _r, _foes,
			format ["%1/%2/%3x%4%5%6", _r, _f, _rate, _burst, ["/open", ""] select _barrier,
				["", "/" + ((_settings apply { format ["%1=%2", (_x select 0) select [8], _x select 1] }) joinString ",")] select (_settings isNotEqualTo [])],
			_nBins, "B_Soldier_F", _barrier] call FE_makeLane;
		_lane set ["wave", _wave];
		_lane set ["real", _real];
		if (_real) then { (group ((_lane get "enemies") select 0)) setCombatMode "BLUE" };
		if (!_real && { !(_f isEqualTo "none") }) then {
			private _q = _lane get "queue";
			private _period = _burst / _rate;
			private _t = _from + random 0.5;
			while { _t < _to } do {
				for "_k" from 0 to (_burst - 1) do {
					private _m = _f;
					if (_f isEqualTo "mix") then { _m = if (random 1 < 0.25) then { "cover" } else { 0.5 + random 3.5 } };
					_q pushBack [_t + 0.09 * _k, _m];
				};
				_t = _t + _period * (0.85 + random 0.3);
			};
		};
	} forEach _cells;
	sleep 2;
	FE_t0 = time;
	private _real0 = diag_tickTime;
	{ [_x] call FE_reveal } forEach FE_lanes;
	private _realOn = false;
	// Load check: the lowest frame rate and the lowest ratio of mission to wall time over any 0.5 s step.
	private _fpsMin = 1000;
	private _ratioMin = 10;
	private _stepT = time;
	private _stepReal = diag_tickTime;
	while { time - FE_t0 < _end } do {
		// Real shooters hold fire outside the window, as the scripted stream does.
		private _on = (time - FE_t0) >= _from && { (time - FE_t0) < _to };
		if (_on != _realOn) then {
			_realOn = _on;
			{ if (_x get "real") then { (group ((_x get "enemies") select 0)) setCombatMode (["BLUE", "YELLOW"] select _on) } } forEach FE_lanes;
		};
		call FE_sample;
		private _next = time + 0.5;
		waitUntil { time >= _next };
		_fpsMin = _fpsMin min diag_fps;
		_ratioMin = _ratioMin min ((time - _stepT) / ((diag_tickTime - _stepReal) max 0.001));
		_stepT = time;
		_stepReal = diag_tickTime;
	};
	private _ratio = (time - FE_t0) / ((diag_tickTime - _real0) max 0.001);
	{ [_x, [["wave", _wave], ["simRatio", _ratio toFixed 2], ["fps", round diag_fps], ["fpsmin", round _fpsMin], ["ratiomin", _ratioMin toFixed 2]]] call FE_emit } forEach FE_lanes;
	FE_t0 = nil;
	call FE_clear;
	sleep 1;
};
removeMissionEventHandler ["EachFrame", _efh];
{ missionNamespace setVariable [_x select 0, _x select 1] } forEach _saved;
true
