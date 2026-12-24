// Shared by the scenes of the step-and-corner study: lanes side by side, a soldier in each, and his trace.
// Every line goes to the server's log, also from a scene that runs on a client.
SC_tellServer = { diag_log text ("[SC] " + _this); };
SC_tell = { if (isServer) then { diag_log text ("[SC] " + _this); } else { _this remoteExecCall ["SC_tellServer", 2]; }; };
SC_log = { (format _this) call SC_tell; };

// Long records in lines the RPT does not cut (it cuts at about 1 kB).
SC_rows = {
	params ["_head", "_rows", ["_per", 24]];
	for "_i" from 0 to (count _rows - 1) step _per do { (_head + " " + ((_rows select [_i, _per]) joinString ";")) call SC_tell; };
};

// The first lane's place. A Headless Client's unit stands at (1000, 1000).
if (isNil "SC_origin") then { SC_origin = [1000, 1000, 0]; };

SC_angle = { params ["_a", "_b"]; ((_a - _b + 540) mod 360) - 180 };

// The stop a rifleman stands in, by stance, and what setUnitPos calls the stance.
SC_stops = createHashMapFromArray [
	["stand", ["AmovPercMstpSrasWrflDnon", "UP"]],
	["kneel", ["AmovPknlMstpSrasWrflDnon", "MIDDLE"]],
	["prone", ["AmovPpneMstpSrasWrflDnon", "DOWN"]]
];

// One soldier alone in his squad, facing _dir, in COMBAT with his rifle up, told to stop where he stands: the state of a
// soldier who holds his cover. _mode is his squad's combat mode.
SC_soldier = {
	params ["_at", "_dir", "_stance", ["_mode", "BLUE"], ["_class", "B_Soldier_F"], ["_side", west]];
	private _u = [_side, _at, _class] call BCT_spawnUnit;
	_u setPosATL _at;
	_u setDir _dir;
	private _g = group _u;
	_g setBehaviourStrong "COMBAT";
	_g setCombatMode _mode;
	_u allowFleeing 0;
	_u setUnitPos ((SC_stops get _stance) select 1);
	doStop _u;
	_u
};

// A trace in the soldier's own frame at its start: metres to his right and ahead of where he stood, and his turn from
// where he faced. A row is written on every frame in which he has moved, turned or changed his animation.
SC_names = createHashMap;
SC_traceStart = {
	params ["_u", "_rec"];
	private _dir = getDir _u;
	_rec set ["t0", time];
	_rec set ["at", getPosASL _u];
	_rec set ["dir0", _dir];
	_rec set ["right", [cos _dir, -(sin _dir), 0]];
	_rec set ["ahead", [sin _dir, cos _dir, 0]];
	_rec set ["path", []];
	_rec set ["pos", [0, 0, 0]];
	_rec set ["dir", -999];
	_rec set ["anim", ""];
	_rec set ["frames", 0];
	[_u, _rec] call SC_trace;
};
SC_rel = {
	params ["_u", "_rec"];
	private _d = (getPosASL _u) vectorDiff (_rec get "at");
	[_d vectorDotProduct (_rec get "right"), _d vectorDotProduct (_rec get "ahead"), _d select 2]
};
SC_trace = {
	params ["_u", "_rec"];
	private _pos = getPosASL _u;
	private _dir = getDir _u;
	private _anim = toLowerANSI (animationState _u);
	_rec set ["frames", (_rec get "frames") + 1];
	// The longest frame of the trial, in mission seconds: at 0.1 the engine has cut mission time short.
	private _dt = time - (_rec getOrDefault ["last", time]);
	if (_dt > (_rec getOrDefault ["maxStep", 0])) then { _rec set ["maxStep", _dt]; };
	_rec set ["last", time];
	private _moved = _pos distance (_rec get "pos");
	if (_moved > 0.0005 || { abs ([_dir, _rec get "dir"] call SC_angle) > 0.5 } || { _anim != (_rec get "anim") }) then {
		private _n = SC_names getOrDefaultCall [_anim, { count SC_names }, true];
		private _rel = [_u, _rec] call SC_rel;
		(_rec get "path") pushBack (format ["%1,%2,%3,%4,%5", (time - (_rec get "t0")) toFixed 3, (_rel select 0) toFixed 3, (_rel select 1) toFixed 3,
			([_dir, _rec get "dir0"] call SC_angle) toFixed 1, _n]);
		_rec set ["pos", _pos];
		_rec set ["dir", _dir];
		_rec set ["anim", _anim];
	};
	_moved
};
SC_logNames = {
	private _all = [];
	{ _all pushBack (format ["%1=%2", _y, _x]); } forEach SC_names;
	["ANIM", _all, 10] call SC_rows;
};

// Runs _cells in waves of _perWave lanes, _spacing metres apart in rows of _cols. _make gets [cell, origin, number] and
// returns the lane's record, _tick gets the record on every frame until it holds "done", _report gets it when the wave
// is over. A wave ends when every lane is done or after _limit seconds.
SC_units = [];
SC_things = [];
SC_waves = {
	params ["_cells", "_perWave", "_spacing", "_cols", "_make", "_tick", "_report", ["_limit", 40], ["_origin", [1000, 1000, 0]]];
	SC_tickCode = _tick;
	private _waves = ceil ((count _cells) / _perWave);
	for "_w" from 0 to (_waves - 1) do {
		private _part = _cells select [_w * _perWave, _perWave];
		SC_lanes = [];
		isNil {
			{
				private _at = _origin vectorAdd [_spacing * (_forEachIndex mod _cols), _spacing * floor (_forEachIndex / _cols), 0];
				private _rec = [_x, _at, _w * _perWave + _forEachIndex] call _make;
				_rec set ["done", false];
				SC_lanes pushBack _rec;
			} forEach _part;
		};
		private _t = time;
		private _eh = addMissionEventHandler ["EachFrame", { { if !(_x get "done") then { [_x] call SC_tickCode; }; } forEach SC_lanes; }];
		waitUntil { sleep 0.25; time - _t > _limit || { (SC_lanes findIf { !(_x get "done") }) < 0 } };
		removeMissionEventHandler ["EachFrame", _eh];
		{ [_x] call _report; } forEach SC_lanes;
		["WAVE %1 of %2 lanes=%3 unfinished=%4 seconds=%5", _w + 1, _waves, count SC_lanes, { !(_x get "done") } count SC_lanes, (time - _t) toFixed 1] call SC_log;
		[SC_units] call BCT_cleanup;
		{ deleteVehicle _x; } forEach SC_things;
		SC_units = [];
		SC_things = [];
		sleep 1;
	};
};

// What another machine sees. On the machine that does not own the soldiers every man who is not its own is followed, and
// SC_seen, called there by the owner with what he sees himself, writes both down:
//   V <n> | owner: x y dir anim | here: x y dir anim | metres apart, degrees apart | moves seen, largest, their median gap | animations seen
SC_watched = createHashMap;
SC_watchStart = {
	addMissionEventHandler ["EachFrame", {
		{
			if (!local _x && { !(_x isKindOf "HeadlessClient_F") }) then {
				private _u = _x;
				private _rec = SC_watched getOrDefaultCall [netId _u, { createHashMapFromArray [["pos", getPosASL _u], ["moves", 0], ["max", 0], ["anims", []], ["t", []]] }, true];
				private _p = getPosASL _u;
				private _d = _p distance2D (_rec get "pos");
				if (_d > 0.0005) then {
					_rec set ["moves", (_rec get "moves") + 1];
					if (_d > (_rec get "max")) then { _rec set ["max", _d]; };
					_rec set ["pos", _p];
					(_rec get "t") pushBack diag_tickTime;
				};
				(_rec get "anims") pushBackUnique (toLowerANSI (animationState _u));
			};
		} forEach allUnits;
	}];
};
SC_seen = {
	params ["_u", "_n", "_pos", "_dir", "_anim"];
	if (isNull _u) exitWith { ["V %1 | gone", _n] call SC_log; };
	private _rec = SC_watched getOrDefault [netId _u, createHashMapFromArray [["moves", 0], ["max", 0], ["anims", []], ["t", []]]];
	private _t = _rec get "t";
	private _gaps = [];
	for "_i" from 1 to (count _t - 1) do { _gaps pushBack ((_t select _i) - (_t select (_i - 1))); };
	_gaps sort true;
	private _here = getPosASL _u;
	["V %1 | %2 %3 %4 %5 | %6 %7 %8 %9 | %10 %11 | %12 %13 %14 | %15", _n, (_pos select 0) toFixed 3, (_pos select 1) toFixed 3, _dir toFixed 1, _anim,
		(_here select 0) toFixed 3, (_here select 1) toFixed 3, (getDir _u) toFixed 1, animationState _u, (_here distance2D _pos) toFixed 3,
		([getDir _u, _dir] call SC_angle) toFixed 1, _rec get "moves", (_rec get "max") toFixed 3,
		if (_gaps isEqualTo []) then { -1 } else { (_gaps select (floor ((count _gaps) / 2))) toFixed 3 }, (_rec get "anims") joinString ","] call SC_log;
	SC_watched deleteAt (netId _u);
};
// The machine to tell: the server from a client, the client from the server, -1 where there is none.
SC_other = { if (!isServer) then { 2 } else { [-1, owner (missionNamespace getVariable ["HC1", objNull])] select SC_client } };
SC_show = {
	params ["_u", "_n"];
	private _to = call SC_other;
	if (_to >= 0) then { [_u, _n, getPosASL _u, getDir _u, animationState _u] remoteExecCall ["SC_seen", _to]; };
};
