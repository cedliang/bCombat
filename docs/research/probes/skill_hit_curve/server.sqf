// initServer of the generated firing-range mission only (see run.py). Never part of the test suite.
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
(call compile preprocessFileLineNumbers "shc_params.sqf") params ["_arm", "_case", "_seconds", "_wallClass", "_wallGap", "_wallLift", "_hc", "_lanes"];
private _native = _arm == "native";
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
private _ready = [{
	time > 0.5 && { _native || { missionNamespace getVariable ["bcombat_init_done", false]
		&& { missionNamespace getVariable ["cba_settings_ready", false] } } }
}, 30, 0.1] call BCT_waitUntil;
[_ready && { _loaded == !_native } && { isClass (configFile >> "CfgPatches" >> "cba_main") == _loaded }, "boot and mods must match the arm"] call BCT_assertTrue;
diag_log text format ["[SHC CONFIG] arm=%1 case=%2 engine=%3 fsm=%4 bcombat=%5 difficulty=%6 lanes=%7 date=%8 sun=%9 fog=%10 overcast=%11 view=%12", _arm, _case, productVersion,
	getText (configFile >> "CfgVehicles" >> "CAManBase" >> "fsmDanger"), getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr"), difficulty,
	count _lanes, date, sunOrMoon, fog, overcast, viewDistance];
SHC_log = { diag_log text _this };
call compile preprocessFileLineNumbers "shc_common.sqf";

private _hcOwner = 2;
if (_hc) then {
	private _on = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 60, 0.2] call BCT_waitUntil;
	[_on, "the Headless Client connected"] call BCT_assertTrue;
	if (_on) then {
		_hcOwner = owner HC1;
		SHC_hcReady = false;
		[[], { call compile preprocessFileLineNumbers "shc_common.sqf"; SHC_hcReady = true; publicVariableServer "SHC_hcReady"; }] remoteExec ["call", _hcOwner];
		[[{ SHC_hcReady }, 20, 0.1] call BCT_waitUntil, "the client compiled the range"] call BCT_assertTrue;
	};
};
// The stock mission can start an ordinary soldier next to the client slot.
private _slot = missionNamespace getVariable ["HC1", objNull];
{ if (!isPlayer _x && { _x != _slot }) then { deleteVehicle _x } } forEach allUnits;
resistance setFriend [east, 0]; east setFriend [resistance, 0];
resistance setFriend [west, 1]; west setFriend [resistance, 1];
if (_loaded) then {
	// Full detail with nobody connected. West shooters are bCombat soldiers, resistance shooters and targets are not.
	bcombat_degradation_distance = -1;
	bcombat_player_positions_until = -1;
	bcombat_allowed_sides = [west];
	diag_log text format ["[SHC SETTINGS] %1", ["bcombat_enable", "bcombat_allowed_sides", "bcombat_suppressive_fire_duration", "bcombat_allow_fire_back",
		"bcombat_allow_suppressive_fire", "bcombat_allow_reveal", "bcombat_allow_cover"] apply { [_x, missionNamespace getVariable _x] }];
};
sleep 0.5;

// What this difficulty turns each sub-skill into, and what a scripted soldier starts with.
private _g = createGroup [west, true];
private _d = _g createUnit ["B_Soldier_F", [300, 300, 0], [], 0, "CAN_COLLIDE"];
sleep 1;
diag_log text format ["[SHC] default %1", SHC_subs apply { [_x, (_d skill _x) toFixed 3, (_d skillFinal _x) toFixed 3] }];
{
	private _sub = _x;
	diag_log text format ["[SHC] final sub=%1 %2", _sub, [0, 0.1, 0.22, 0.35, 0.5, 0.75, 1] apply { _d setSkill [_sub, _x]; [_x, (_d skill _sub) toFixed 3, (_d skillFinal _sub) toFixed 4] }];
} forEach SHC_subs;
deleteVehicle _d;

private _waves = 0;
{ _waves = _waves max ((_x select 0) + 1) } forEach _lanes;
for "_w" from 0 to (_waves - 1) do {
	if (BCT_currentFailures isNotEqualTo []) then { break };
	private _here = _lanes select { (_x select 0) == _w };
	private _spot = ((_here select 0) select 3) == "spot";
	private _things = [];
	private _descs = [];
	private _targets = [];
	{
		_x params ["", "_slotNo", "_id", "_kind", "_range", "_sub", "_value", "_cover", "_posture", "_who", "_owner", "_beh", "_act", "_watch", "_aim"];
		private _row = floor (_slotNo / 14);
		private _x0 = 600 + 500 * (_slotNo mod 14) + 250 * (_row mod 2) + 8 * (_w mod 10);
		private _y0 = 600 + 900 * _row + 5 * (_w mod 10);
		private _gs = createGroup [[west, resistance] select (_who == "guer"), true];
		private _s = _gs createUnit ["B_Soldier_F", [_x0, _y0, 0], [], 0, "CAN_COLLIDE"];
		[_s] joinSilent _gs;
		_s setPosATL [_x0, _y0, 0];
		_s setDir 0;
		_s allowDamage false;
		_s allowFleeing 0;
		_s setUnitPos _posture;
		_s disableAI "PATH";
		// Nobody throws: a grenade would count neither as a round nor as a miss.
		{ if (toLower _x find "grenade" >= 0 || { toLower _x find "smoke" >= 0 } || { toLower _x find "chem" >= 0 }) then { _s removeMagazines _x } } forEach (magazines _s);
		_gs setFormDir 0;
		_gs setBehaviour _beh;
		if (_watch) then { _s doWatch [_x0, _y0 + 2000, 1]; };
		_gs setCombatMode "BLUE";
		private _gt = createGroup [east, true];
		// A runner crosses from left to right, a firing target faces sideways, a still one faces the soldier.
		private _tx = _x0 - ([0, 45] select (_act == "run"));
		private _t = _gt createUnit ["O_Soldier_F", [_tx, _y0 + _range, 0], [], 0, "CAN_COLLIDE"];
		_t setPosATL [_tx, _y0 + _range, 0];
		_t setDir ([90, 180] select (_act == "still"));
		_t allowDamage false;
		_t allowFleeing 0;
		_t setUnitPos "UP";
		_gt setCombatMode "BLUE";
		// "ALL" also stops a scripted shot, so a target that has to fire keeps the rest of his AI.
		{ _t disableAI _x } forEach ([["ALL"], ["MOVE", "PATH", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "COVER", "SUPPRESSION", "FSM"]] select (_act == "fire"));
		_t hideObjectGlobal true;
		if (_act == "fire") then { _t addEventHandler ["FiredMan", { SHC_loud = SHC_loud + 1; }]; };
		private _wall = objNull;
		if (_cover == "wall") then {
			_wall = createVehicle [_wallClass, [_x0, _y0 + _range - _wallGap, 0], [], 0, "CAN_COLLIDE"];
			_wall setPosATL [_x0, _y0 + _range - _wallGap, _wallLift];
			_wall setDir 0;
			_things pushBack _wall;
		};
		_things append [_s, _t];
		_targets pushBack [_t, _act];
		_descs pushBack [[_id, _s, _t, _wall, _sub, _value, _aim], _owner];
	} forEach _here;
	sleep 1.5;
	private _away = _descs select { (_x select 1) == "hc" };
	{ (group ((_x select 0) select 1)) setGroupOwner _hcOwner; } forEach _away;
	if (_away isNotEqualTo []) then {
		[[{ _away findIf { local ((_x select 0) select 1) } < 0 }, 15, 0.1] call BCT_waitUntil, "the shooters went to the client"] call BCT_assertTrue;
		sleep 0.5;
	};
	{ [_x select 0] remoteExecCall ["SHC_watch", [2, _hcOwner] select ((_x select 1) == "hc")]; } forEach _descs;
	sleep 3;
	private _covered = createHashMap;
	{
		(_x select 0) params ["_id", "_s", "_t", "_wall"];
		if (!isNull _wall && { !((round (_s distance _t)) in _covered) }) then {
			_covered set [round (_s distance _t), 1];
			private _free = [];
			for "_h" from 1 to 36 do {
				private _to = (getPosASL _t) vectorAdd [0, 0, _h / 20];
				if ((lineIntersectsSurfaces [eyePos _s, _to, _s, _t, true, 1, "FIRE", "GEOM"]) isEqualTo []) then { _free pushBack (_h / 20) };
			};
			diag_log text format ["[SHC] exposure id=%1 wall=%2 height=%3 targetEye=%4 shooterEye=%5 aimPos=%7 seen=%6", _id, typeOf _wall,
				(((boundingBoxReal _wall) select 1) select 2) - (((boundingBoxReal _wall) select 0) select 2), (eyePos _t select 2) - (getPosASL _t select 2),
				(eyePos _s select 2) - (getPosASL _s select 2), _free, (aimPos _t select 2) - (getPosASL _t select 2)];
		};
	} forEach _descs;
	{ (_x select 0) hideObjectGlobal false; if ((_x select 1) == "run") then { (_x select 0) switchMove "AmovPercMrunSlowWrflDf"; }; } forEach _targets;
	sleep 0.3;
	private _to = [[2], [2, _hcOwner]] select (_away isNotEqualTo []);
	[_spot] remoteExecCall ["SHC_go", _to];
	private _until = time + _seconds;
	SHC_loud = 0;
	private _loud = _targets select { (_x select 1) == "fire" };
	while { time < _until } do {
		// One round every 1.5 s, sideways: he can be heard and his flash seen, and he hits nobody.
		{ (_x select 0) forceWeaponFire [primaryWeapon (_x select 0), "Single"]; } forEach _loud;
		sleep (1.5 min (_until - time) max 0.01);
	};
	[] remoteExecCall ["SHC_stop", _to];
	sleep 1.5;
	{ if ((_x select 1) == "run") then { diag_log text format ["[SHC] runner wave=%1 ran=%2", _w, (getPosATL (_x select 0)) select 0]; } } forEach (_targets select [0, 3]);
	if (_loud isNotEqualTo []) then { diag_log text format ["[SHC] loud wave=%1 targets=%2 rounds=%3", _w, count _loud, SHC_loud]; };
	[_w] remoteExecCall ["SHC_finish", _to];
	sleep 1.5;
	{ deleteVehicle _x } forEach _things;
	sleep 0.5;
	// The engine stops at 288 groups a side and is slow to drop empty ones. Each machine deletes its own.
	[] remoteExecCall ["SHC_drop", _to];
	sleep 0.5;
	diag_log text format ["[SHC] wave=%1 of=%2 spot=%3 lanes=%4 left=%5 groups=%6", _w, _waves, _spot, count _here, count allUnits, count allGroups];
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
