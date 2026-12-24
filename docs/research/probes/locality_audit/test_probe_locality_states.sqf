// Needs --hc. What does each command bCombat gives a soldier look like on both machines when he changes owner and comes
// back? One state per soldier, set by the machine that owns him first (the origin), then to the other machine and back.
// Four passes: from the server and from the client, with bCombat as shipped and with its Local handler taken out, which
// leaves the engine alone. See README.md for how to read the log.
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 12, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _client = owner HC1;
private _copies = 4;
[[], { call compile preprocessFileLineNumbers "tests\locality_recorder.sqf"; BCT_laOldHandler = bcombat_fnc_on_unit_local; }] remoteExec ["call", 0];
sleep 1;

// The states. Each runs where the soldier is local: [soldier, his leader or himself, an inert enemy to his north].
BCT_laSet = {
	params ["_label", "_u", "_leader", "_enemy"];
	switch (_label) do {
		case "strong": { _u setUnitPos "MIDDLE"; };
		case "weak": { _u setUnitPosWeak "MIDDLE"; };
		case "tagged": { _u setUnitPosWeak "MIDDLE"; _u setVariable ["bcombat_stance", "Middle"]; };
		case "speed": { _u forceSpeed 0; };
		case "stop": { doStop _u; };
		case "hold": { doStop _u; [_u, _leader, getPosATL _u, _u] call bcombat_fnc_cover_claim_move; [_u, time + 90, time + 90] call bcombat_fnc_cover_hold_begin; };
		case "move": { _u doMove ((getPosATL _u) vectorAdd [0, 120, 0]); };
		case "watch": { _u doWatch ((getPosATL _u) vectorAdd [0, 100, 0]); };
		case "target": { _u reveal [_enemy, 4]; _u doTarget _enemy; };
		case "burst": { _u reveal [_enemy, 4]; _u doTarget _enemy; _u suppressFor 25; };
		case "lof": { _u setVariable ["bcombat_lof_blocked", true]; [_u, "bcombat_lof_ai_state", ["FIREWEAPON"]] call bcombat_fnc_save_ai_state; };
		case "pause": { [_u, "bcombat_task_ai_state", ["MOVE"], true, 0] call bcombat_fnc_save_ai_state; _u forceSpeed 0; };
		case "umode": { _u setUnitCombatMode "BLUE"; };
		case "behaviour": { _u setCombatBehaviour "STEALTH"; };
		default {};
	};
};
publicVariable "BCT_laSet";
// The engine gives a follower's weak stance back within a frame or two, and bCombat releases a fire inhibit without a
// fire order in under a second. These are renewed on every frame until the soldier leaves his first owner.
BCT_laKeep = {
	params ["_lanes"];
	private _kept = (_lanes select { (_x select 4) in ["weak", "tagged", "lof", "pause"] }) apply { +_x };
	{ (_x select 1) setVariable ["BCT_laKept", true]; } forEach _kept;
	private _id = addMissionEventHandler ["EachFrame", {
		{
			_x params ["", "_u", "_leader", "_enemy", "_label"];
			if (!local _u) then { _u setVariable ["BCT_laKept", nil]; };
			if (_u getVariable ["BCT_laKept", false]) then {
				private _gone = switch (_label) do {
					case "lof": { isNil { _u getVariable "bcombat_lof_ai_state" } };
					case "pause": { isNil { _u getVariable "bcombat_task_ai_state" } };
					default { toUpper unitPos _u == "AUTO" };
				};
				if (_gone) then { [_label, _u, _leader, _enemy] call BCT_laSet; };
			};
		} forEach (_thisArgs select 0);
	}, [_kept]];
};
publicVariable "BCT_laKeep";
private _labels = ["strong", "weak", "tagged", "speed", "stop", "hold", "free", "move", "watch", "target", "burst", "lof", "pause", "umode", "behaviour"];

private _pass = {
	params ["_name", "_origin", "_other", "_engineOnly"];
	[[_engineOnly], {
		params ["_engineOnly"];
		bcombat_fnc_on_unit_local = [BCT_laOldHandler, {}] select _engineOnly;
		bcombat_enable = !_engineOnly;
	}] remoteExec ["call", 0];
	sleep 1;
	private _lanes = [];
	private _all = [];
	private _groups = [];
	{
		private _label = _x;
		private _column = _forEachIndex;
		for "_i" from 1 to _copies do {
			private _at = [3000 + 60 * _column, 3000 + 45 * _i, 0];
			private _g = createGroup [west, true];
			private _leader = _g createUnit ["B_Soldier_TL_F", _at, [], 0, "NONE"];
			private _u = _leader;
			// The weak stances are read on a soldier alone: in formation the engine takes them back.
			if !(_label in ["weak", "tagged"]) then { _u = _g createUnit ["B_Soldier_F", _at vectorAdd [-8, 0, 0], [], 0, "NONE"]; };
			private _enemy = objNull;
			if (_label in ["target", "burst"]) then {
				_enemy = [east, [3000 + 60 * _column, 3380, 0]] call BCT_spawnUnit;
				_enemy allowDamage false;
				{ _enemy disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON", "FSM"];
				_enemy setUnitPos "UP";
				_all pushBack _enemy;
			};
			{ _x allowDamage false; _x setDir 90; } forEach [_leader, _u];
			_g setBehaviour "AWARE";
			_g setCombatMode (["BLUE", "YELLOW"] select (_label in ["burst", "umode"]));
			_all append [_leader, _u];
			_groups pushBack _g;
			_lanes pushBack [format ["%1#%2", _label, _i], _u, _leader, _enemy, _label];
		};
	} forEach _labels;
	private _men = _lanes apply { _x select 1 };
	sleep 4;
	if (_origin != 2) then {
		{ _x setGroupOwner _origin } forEach _groups;
		[{ _men findIf { owner _x != _origin || { local _x } } < 0 }, 40, 0.1] call BCT_waitUntil;
		sleep 4;
	};
	[[_lanes apply { [_x select 0, _x select 1] }], { _this call BCT_laWatch }] remoteExec ["call", 0];
	sleep 1;
	[[_lanes], { { _x params ["", "_u", "_leader", "_enemy", "_label"]; [_label, _u, _leader, _enemy] call BCT_laSet; } forEach (_this select 0); _this call BCT_laKeep; }] remoteExec ["call", _origin];
	sleep 2;
	private _stamp = {
		params ["_what"];
		diag_log text format ["[BCOMBAT_TEST] INFO locality pass=%1 mark %2 t=%3 owners=%4", _name, _what, serverTime toFixed 2, (_men apply { owner _x }) call { private _o = _this; [2, _client] apply { private _w = _x; { _x == _w } count _o } }];
		{
			_x params ["_label", "_u", "_leader"];
			diag_log text format ["[BCOMBAT_TEST] INFO locality pass=%1 at=%2 lane=%3 dir=%4 aim=%5 pos=%6 leader=%7 speed=%8", _name, _what, _label,
				round getDir _u, round ((_u weaponDirection currentWeapon _u) call { (_this select 0) atan2 (_this select 1) }), (getPosATL _u) apply { round _x }, round (_u distance2D _leader), round speed _u];
		} forEach _lanes;
	};
	["set"] call _stamp;
	{ _x setGroupOwner _other } forEach _groups;
	private _gone = [{ _men findIf { owner _x != _other } < 0 }, 40, 0.1] call BCT_waitUntil;
	["away"] call _stamp;
	sleep 8;
	["before the return"] call _stamp;
	{ _x setGroupOwner _origin } forEach _groups;
	private _back = [{ _men findIf { owner _x != _origin } < 0 }, 40, 0.1] call BCT_waitUntil;
	["back"] call _stamp;
	sleep 8;
	["8 s after"] call _stamp;
	sleep 22;
	["30 s after"] call _stamp;
	// Do the held, the stopped and the free followers still follow? The leader walks off 60 m.
	[[_lanes], { { (_x select 2) doMove ((getPosATL (_x select 2)) vectorAdd [60, 0, 0]); } forEach (_this select 0); }] remoteExec ["call", _origin];
	sleep 18;
	["leader walked"] call _stamp;
	diag_log text format ["[BCOMBAT_TEST] INFO locality pass=%1 all changed owner: %2, %3", _name, _gone, _back];
	[[_name], { _this call BCT_laReport }] remoteExec ["call", 0];
	sleep 3;
	[_all] call BCT_cleanup;
	sleep 1;
};
["server", 2, _client, false] call _pass;
["client", _client, 2, false] call _pass;
["server-engine", 2, _client, true] call _pass;
["client-engine", _client, 2, true] call _pass;
[[], { bcombat_fnc_on_unit_local = BCT_laOldHandler; bcombat_enable = true; }] remoteExec ["call", 0];
sleep 1;
