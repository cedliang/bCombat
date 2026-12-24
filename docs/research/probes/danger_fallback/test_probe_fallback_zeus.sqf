// Needs --hc. Does the engine run the danger FSM for a soldier under remote control? The control that the Zeus module
// takes is "player remoteControl unit" and "vehicle unit switchCamera cameraView" on the curator's machine, which owns
// the soldier. HC1 has a player object, so it can give the same two commands. It has no screen and no human.
//
// Four riflemen on HC1, each alone. An armed enemy who does nothing appears in plain sight 60 m ahead, and 6 s later a grenade
// goes off 25 m from the soldier. Each gives a danger event of its own (enemy, can fire, explosion):
//   plain     left alone
//   control   player remoteControl him
//   camera    the same, then switchCamera to him, as the module does
//   player    HC1's player is moved into him with selectPlayer
// Only one soldier at a time can be controlled, so each has a turn of 15 s with a new enemy, twice. After control's and
// camera's turn, objNull remoteControl him and another 15 s with a new enemy.
// Columns: [calls from the danger FSM, the first four as [s into the turn, cause, causes queued], rounds, danger state seen, held at speed 0, isPlayer,
// remoteControlled him, whether remoteControlled HC1's player is him, is_ai_unit, knowsAbout the enemy, rounds left].
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
BCT_dzRows = nil;
private _run = {
	params ["_turns"];
	private _rows = [];
	private _savedDistance = bcombat_degradation_distance;
	bcombat_degradation_distance = -1;
	bcombat_player_positions_until = -1;
	BCT_dfAsk = bcombat_fnc_is_ai_unit;
	BCT_dzLog = [];
	bcombat_fnc_is_ai_unit = {
		if (!isNil "_dangerCause" && { !isNil "_dangerUntil" }) then {
			BCT_dzLog pushBack [_this select 0, time, _dangerCause, if (isNil "_queue") then { [] } else { _queue apply { _x select 0 } }];
		};
		_this call BCT_dfAsk
	};
	private _me = player;
	private _n = 0;
	private _turn = {
		params ["_label", "_take", ["_after", {}]];
		private _p = [1500 + 1500 * (_n mod 5), 1500 + 1500 * floor (_n / 5), 0];
		_n = _n + 1;
		private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _p, [], 0, "NONE"];
		_u allowDamage false;
		_u setDir 90;
		(group _u) setFormDir 90;
		(group _u) setBehaviour "AWARE";
		(group _u) setCombatMode "YELLOW";
		_u addEventHandler ["FiredMan", { params ["_who"]; _who setVariable ["BCT_shots", (_who getVariable ["BCT_shots", 0]) + 1]; }];
		private _until = diag_tickTime + 10;
		waitUntil { sleep 0.1; _u getVariable ["bcombat_init_done", false] || { diag_tickTime > _until } };
		sleep 1;
		_u call _take;
		sleep 1;
		private _phase = {
			params ["_name"];
			BCT_dzLog = [];
			private _from = time;
			_u setVariable ["BCT_shots", 0];
			private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _p vectorAdd [60, 0, 0], [], 0, "NONE"];
			_e allowDamage false;
			_e setDir 270;
			{ _e disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "MOVE", "PATH"];
			_e setUnitPos "UP";
			(group _e) setCombatMode "BLUE";
			private _states = [];
			private _held = false;
			private _end = time + 15;
			private _bang = time + 6;
			while { time < _end } do {
				if (time > _bang) then {
					_bang = 1e10;
					triggerAmmo (createVehicle ["GrenadeHand", (getPosATL _u) vectorAdd [0, 25, 0.2], [], 0, "CAN_COLLIDE"]);
				};
				_states pushBackUnique (_u getVariable ["bcombat_debug_danger_state", ""]);
				if (getForcedSpeed _u == 0) then { _held = true; };
				sleep 0.02;
			};
			private _mine = BCT_dzLog select { (_x select 0) == _u };
			_rows pushBack [_name, count _mine, (_mine select [0, 4]) apply { [((_x select 1) - _from) toFixed 2, _x select 2, _x select 3] }, _u getVariable "BCT_shots", _states, _held, isPlayer _u,
				str (remoteControlled _u), remoteControlled _me == _u, [_u] call BCT_dfAsk, _u knowsAbout _e, _u ammo primaryWeapon _u];
			deleteVehicle _e;
			sleep 1;
		};
		[_label] call _phase;
		if (_after isNotEqualTo {}) then {
			_u call _after;
			sleep 1;
			[_label + ", released"] call _phase;
		};
		deleteVehicle _u;
	};
	private _release = { objNull remoteControl _this; _me switchCamera "INTERNAL"; };
	for "_i" from 1 to _turns do {
		["plain", {}] call _turn;
		if (isServer) then { continue };
		["control", { _me remoteControl _this }, _release] call _turn;
		["camera", { _me remoteControl _this; (vehicle _this) switchCamera cameraView; }, _release] call _turn;
	};
	if (!isServer) then { ["player", { selectPlayer _this }, { selectPlayer _me }] call _turn; };
	bcombat_fnc_is_ai_unit = BCT_dfAsk;
	bcombat_degradation_distance = _savedDistance;
	bcombat_player_positions_until = -1;
	[_rows, isNull _me, typeOf _me, hasInterface]
};
{ diag_log text format ["[BCOMBAT_TEST] INFO zeus on the server %1", _x]; } forEach (([1] call _run) select 0);
[[_run], { BCT_dzRows = [2] call (_this select 0); publicVariableServer "BCT_dzRows"; }] remoteExec ["spawn", owner HC1];
[[{ !isNil "BCT_dzRows" }, 330, 0.5] call BCT_waitUntil, "the client reported"] call BCT_assertTrue;
if (!isNil "BCT_dzRows") then {
	{ diag_log text format ["[BCOMBAT_TEST] INFO zeus %1", _x]; } forEach (BCT_dzRows select 0);
	diag_log text format ["[BCOMBAT_TEST] INFO zeus machine %1", BCT_dzRows select [1, 3]];
};
