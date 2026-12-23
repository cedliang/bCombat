// The 24 against 24 broken ground fight with the three attacking squads handed to the Headless Client before it starts.
// Counts how many attackers end up with a lowered normal skill, and what became of both sides. One fight per mission.
// Register test_hc_skill_fight_w.sqf and test_hc_skill_fight_e.sqf (see README.md).
//   _this: "w" (west attacks) or "e" (east attacks)
params ["_orient"];
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _owner = owner HC1;
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_observer.sqf";
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";

// Full detail on both machines: no player is near. The client sets its own below, once its settings have settled.
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west, east];

private _origin = [3000, 3000, 0];
BTF_origin = _origin;
private _atk = [west, east] select (_orient == "e");
private _def = [east, west] select (_orient == "e");
([_origin, false] call BTF_buildBrokenGround) params ["_objs"];
private _at = { _origin vectorAdd _this };

private _squads = [];
{
	_x params ["_side", "_pos", "_dir", "_mode", "_formation", "_behaviour"];
	([_side, _pos call _at, _dir, _mode, _formation, 8, _behaviour] call BTF_spawnSquad) params ["_grp", "_units"];
	_squads pushBack createHashMapFromArray [["group", _grp], ["units", _units], ["isAtk", _side == _atk], ["initPos", _pos call _at]];
} forEach [
	[_atk, [-68, 12, 0], 0, "YELLOW", "WEDGE", "AWARE"],
	[_atk, [56, 12, 0], 0, "RED", "WEDGE", "AWARE"],
	[_atk, [0, 8, 0], 0, "YELLOW", "LINE", "AWARE"],
	[_def, [-6, 158, 0], 180, "YELLOW", "LINE", "COMBAT"],
	[_def, [0, 226, 0], 180, "YELLOW", "LINE", "COMBAT"],
	[_def, [78, 248, 0], 180, "RED", "WEDGE", "AWARE"]
];
private _attackers = [];
private _defenders = [];
{ ([_defenders, _attackers] select (_x get "isAtk")) append (_x get "units"); } forEach _squads;
[_attackers + _defenders, "hc skill fight"] call BTF_waitAllInit;

// Hold both sides while the attackers change hands.
{ _x disableAI "MOVE"; _x disableAI "TARGET"; _x disableAI "AUTOTARGET"; } forEach (_attackers + _defenders);
{ if (_x get "isAtk") then { (_x get "group") setGroupOwner _owner; }; } forEach _squads;
[[{ _attackers findIf { local _x } < 0 }, 15, 0.1] call BCT_waitUntil, "the attackers went to the client"] call BCT_assertTrue;

BSF_reply = nil;
[[_attackers, _defenders], {
	params ["_attackers", "_defenders"];
	private _until = diag_tickTime + 15;
	waitUntil { _attackers findIf { !(local _x) || { !(_x getVariable ["bcombat_init_done", false]) } } < 0 || { diag_tickTime > _until } };
	bcombat_degradation_distance = -1;
	bcombat_danger_max_distance = -1;
	bcombat_player_positions_until = -1;
	bcombat_allowed_sides = [west, east];
	BSF_men = _attackers;
	BSF_start = _attackers apply { _x getVariable ["bcombat_skill_ac", -1] };
	BSF_rounds = 0; BSF_hits = 0;
	{
		_x addEventHandler ["FiredMan", { BSF_rounds = BSF_rounds + 1; }];
		_x addEventHandler ["Hit", { BSF_hits = BSF_hits + 1; }];
		_x enableAI "MOVE"; _x enableAI "TARGET"; _x enableAI "AUTOTARGET";
	} forEach _attackers;
	// What the client sees of its own men: [living, lowered, mean normal skill, mean start, rounds, hits taken, fps, detail]
	BSF_state = {
		private _alive = 0; private _low = 0; private _sum = 0; private _sumStart = 0;
		{
			if (alive _x) then {
				private _n = _x getVariable ["bcombat_skill_ac", -1];
				private _s = BSF_start select _forEachIndex;
				_alive = _alive + 1; _sum = _sum + _n; _sumStart = _sumStart + _s;
				if (_n < _s - 0.005) then { _low = _low + 1; };
			};
		} forEach BSF_men;
		[_alive, _low, _sum / (_alive max 1), _sumStart / (_alive max 1), BSF_rounds, BSF_hits, round diag_fps, bcombat_degradation_distance]
	};
	BSF_reply = [clientOwner, bcombat_suppressive_fire_duration_infantry, bcombat_degradation_distance];
	publicVariableServer "BSF_reply";
}] remoteExec ["spawn", _owner];
[[{ !isNil "BSF_reply" }, 25, 0.1] call BCT_waitUntil, "the client is ready"] call BCT_assertTrue;
if (isNil "BSF_reply") exitWith {};
diag_log text format ["[BCOMBAT_TEST] INFO skillfight %1 client=%2", _orient, BSF_reply];

private _goals = [[-68, 178, 0], [56, 178, 0], [0, 86, 0]];
{ [_squads select _forEachIndex, _x call _at, false] call BTF_setSquadGoal; } forEach _goals;
BSF_dRounds = 0; BSF_dHits = 0;
{
	_x addEventHandler ["FiredMan", { BSF_dRounds = BSF_dRounds + 1; }];
	_x addEventHandler ["Hit", { BSF_dHits = BSF_dHits + 1; }];
	_x enableAI "MOVE"; _x enableAI "TARGET"; _x enableAI "AUTOTARGET";
} forEach _defenders;

private _t0 = time;
private _later = [[40, 5, [-28, 168, 0]], [60, 3, [-64, 198, 0]], [70, 2, [0, 174, 0]]];
private _next = 30;
while { time - _t0 < 151 } do {
	private _t = time - _t0;
	if (_later isNotEqualTo [] && { _t >= (_later select 0 select 0) }) then {
		(_later deleteAt 0) params ["", "_sq", "_goal"];
		[_squads select _sq, _goal call _at, false] call BTF_setSquadGoal;
	};
	if (_t >= _next) then {
		BSF_now = nil;
		[[], { BSF_now = call BSF_state; publicVariableServer "BSF_now"; }] remoteExec ["call", _owner];
		private _got = [{ !isNil "BSF_now" }, 3, 0.05] call BCT_waitUntil;
		private _gain = 0; private _n = 0;
		{
			private _from = (_x get "initPos") select 1;
			if (_x get "isAtk") then { { if (alive _x) then { _gain = _gain + ((getPosATL _x) select 1) - _from; _n = _n + 1; } } forEach (_x get "units"); };
		} forEach _squads;
		diag_log text format ["[BCOMBAT_TEST] INFO skillfight %1 t=%2 atk=%3 def=%4 drounds=%5 dhits=%6 gain=%7 fps=%8 owned=%9", _orient, _next,
			if (_got) then { BSF_now } else { [] }, { alive _x } count _defenders, BSF_dRounds, BSF_dHits, (_gain / (_n max 1)) toFixed 1, round diag_fps,
			{ alive _x && { owner _x == _owner } } count _attackers];
		[_got && { BSF_now select 7 == -1 }, format ["the client answered at %1 s, at full detail", _next]] call BCT_assertTrue;
		_next = _next + 30;
	};
	sleep 0.2;
};
[_squads, _objs] call BTF_cleanupFight;
