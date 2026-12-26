// Does a run or a step that bCombat plays on a soldier break a mission's forceWalk? Six soldiers each, 10 m, upright and crouched:
//   order   a plain doMove without bCombat's hands on him
//   run     the run to cover (bcombat_fnc_hop_start)
//   step    a driven step of 2.8 m (bcombat_fnc_step_start), crouched only
// Line: W what|stance|forced to walk|isForcedWalk before|afterwards|top speed over 0.3 s, m/s, mean and most|animation at that speed|m gone and how it ended, each
bcombat_degradation_distance = -1; bcombat_player_positions_until = -1; bcombat_allow_smoke_grenades = false; bcombat_allow_driven_movement = true;
private _all = []; private _threads = []; HP_got = createHashMap;
private _arms = [];
{ private _what = _x; { private _stance = _x; { _arms pushBack [_what, _stance, _x]; } forEach [false, true]; } forEach (["UP", "MIDDLE"] select [parseNumber (_what == "step"), 2]); } forEach ["order", "run", "step"];
{
	private _arm = _x;
	private _row = _forEachIndex;
	for "_k" from 0 to 5 do {
		private _p = [600 + 60 * _k, 600 + 40 * _row, 0];
		private _u = [west, _p] call BCT_spawnUnit;
		_u allowDamage false; _u allowFleeing 0; _u setDir 90; (group _u) setBehaviour "AWARE"; (group _u) setCombatMode "BLUE"; _all pushBack _u;
		_threads pushBack ([_u, _p, _arm] spawn {
			params ["_u", "_p", "_arm"];
			_arm params ["_what", "_stance", "_forced"];
			[_u, 8] call BCT_waitUnitInit;
			_u setUnitPos _stance;
			if (_what == "step") then { (group _u) setBehaviour "COMBAT"; _u setUnitPos "AUTO"; _u setUnitPosWeak "Middle"; _u setVariable ["bcombat_stance", "Middle"]; doStop _u; [_u, _u, getPosATL _u, [], time + 300, time + 300] call BCT_fakeCoverHold; };
			sleep (4 + random 2);
			_u forceWalk _forced;
			sleep 0.5;
			private _before = isForcedWalk _u;
			private _said = createHashMap;
			switch (_what) do {
				case "order": { _u doMove (_p vectorAdd [10, 0, 0]); };
				case "run": { _said = [_u, [_u, _p vectorAdd [10, 0, 0]] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start; };
				case "step": { _said = [_u, (getPosASL _u) vectorAdd [2.8, 0, 0], 90] call bcombat_fnc_step_start; };
			};
			private _top = 0; private _anim = ""; private _past = [];
			private _until = time + 9;
			while { time < _until } do {
				_past pushBack [time, getPosASL _u];
				while { time - (_past select 0 select 0) > 0.3 } do { _past deleteAt 0; };
				private _dt = time - (_past select 0 select 0);
				if (_dt > 0.2) then {
					private _v = ((_past select 0 select 1) distance2D (getPosASL _u)) / _dt;
					if (_v > _top) then { _top = _v; _anim = animationState _u; };
				};
				sleep 0.02;
			};
			(HP_got getOrDefault [str _arm, [], true]) pushBack [_top, _anim, _before, isForcedWalk _u, (_u distance2D _p) toFixed 1];
		});
	};
} forEach _arms;
waitUntil { sleep 0.5; _threads findIf { !scriptDone _x } < 0 };
{
	private _g = HP_got get (str _x);
	private _v = _g apply { _x select 0 };
	private _sum = 0; { _sum = _sum + _x; } forEach _v;
	(["W", _x, _g select 0 select 2, _g select 0 select 3, (_sum / count _v) toFixed 2, (selectMax _v) toFixed 2, _g select 0 select 1, _g apply { [_x select 4, _x select 5] }] joinString "|") call HP_log;
} forEach _arms;
[_all] call BCT_cleanup;
true
