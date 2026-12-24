
// ---- Appended to tests\helpers.sqf by docs/research/probes/overlay_paths/run.py --tests. Reads the overlay's samples of every
// soldier while ordinary tests run, and counts by kind of move how often a path was known and how near he kept to it.
if (isServer && { isNil "OP_seen" }) then {
	OP_seen = createHashMap;
	OP_cost = [0, 0];
	[] spawn {
		waitUntil { sleep 0.5; missionNamespace getVariable ["bcombat_init_done", false] };
		private _next = 0;
		private _shown = 0;
		while { true } do {
			isNil {
				private _t = diag_tickTime;
				private _n = 0;
				{
					if (local _x && { alive _x } && { _x getVariable ["bcombat_init_done", false] } && { !(_x isKindOf "VirtualMan_F") }) then {
						_n = _n + 1;
						[_x] call bcombat_fnc_debug_watch;
						([_x] call bcombat_fnc_debug_unit_sample) params ["", "", "_move", "_onward", "_path"];
						if (_move isEqualTo []) then { continue };
						private _now = getPosATL _x;
						private _last = _x getVariable ["OP_last", _now];
						_x setVariable ["OP_last", _now];
						private _key = format ["%1 | %2 %3/%4", BCT_currentTest, _move select 1, currentCommand _x, (expectedDestination _x) param [1, ""]];
						// samples, moving, moving with a path, within 1.5 m, over 3 m, onward, most points
						private _rec = OP_seen getOrDefault [_key, [0, 0, 0, 0, 0, 0, 0], true];
						_rec set [0, (_rec select 0) + 1];
						if (_onward isNotEqualTo []) then { _rec set [5, (_rec select 5) + 1] };
						if (_now distance2D _last > 0.3) then {
							_rec set [1, (_rec select 1) + 1];
							if (_path isEqualTo []) exitWith {};
							private _off = ([_path select 1, _now] call bcombat_fnc_debug_path_left) select 0;
							_rec set [2, (_rec select 2) + 1];
							if (_off < 1.5) then { _rec set [3, (_rec select 3) + 1] };
							if (_off > 3) then { _rec set [4, (_rec select 4) + 1] };
							_rec set [6, (_rec select 6) max count (_path select 1)];
							if (_shown < 60 && { (_path select 1) isNotEqualTo (_x getVariable ["OP_path", []]) }) then {
								_shown = _shown + 1;
								_x setVariable ["OP_path", _path select 1];
								private _p = _path select 1;
								diag_log text format ["[OP] %1", ["path", _key, _path select 0, "metres", (_move select 2) toFixed 1, "straight", ((_p select 0) distance2D (_p select -1)) toFixed 1, (_p select [0, 8]) apply { [((_x select 0) - (_p select 0 select 0)) toFixed 1, ((_x select 1) - (_p select 0 select 1)) toFixed 1, (_x select 2) toFixed 1] }]];
							};
						};
					};
				} forEach allUnits;
				OP_cost set [0, (OP_cost select 0) + diag_tickTime - _t];
				OP_cost set [1, (OP_cost select 1) + _n];
			};
			if (time > _next) then {
				_next = time + 5;
				{ diag_log text format ["[OP] %1", ["seen", _x, _y]] } forEach OP_seen;
				diag_log text format ["[OP] %1", ["cost ms a soldier and sample", 1000 * (OP_cost select 0) / ((OP_cost select 1) max 1), OP_cost select 1]];
			};
			sleep 0.25;
		};
	};
};
