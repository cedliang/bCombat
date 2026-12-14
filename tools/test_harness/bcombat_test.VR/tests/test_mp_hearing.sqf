// Multiplayer hearing & grenade alert contract test:
// 1. bcombat_fnc_soundalert_grenade removed (replaced by Explode EH + bcombat_grenadeExploded).
// 2. bcombat_fnc_danger with objNull escalates SAFE AI group to COMBAT.
// 3. MiniGrenade (isKindOf "GrenadeHand") Explode EH alerts listener at true detonation position.
// 4. bcombat_fnc_investigate respects bcombat_allow_investigate and local/is_ai_unit guards.
// 5. Bidirectional MP hearing across Dedicated Server <-> HC1 when HC1 is connected: the listener and its
//    squadmate are alerted, not suppressed.

[isNil "bcombat_fnc_soundalert_grenade", "bcombat_fnc_soundalert_grenade should not be defined"] call BCT_assertTrue;

// Disable degradation through CBA's authoritative server setting because VR has no human players.
private _origDegrade = ["bcombat_degradation_distance", "server"] call CBA_settings_fnc_get;
private _origDegradePriority = ["bcombat_degradation_distance", "server"] call CBA_settings_fnc_priority;
["bcombat_degradation_distance", -1, 2, "server"] call CBA_settings_fnc_set;
[bcombat_degradation_distance, -1, "CBA server setting should disable degradation on the server"] call BCT_assertEqual;

// --- 1. bcombat_fnc_danger with objNull ---
private _dangerUnit = [west, [3100, 3000, 0]] call BCT_spawnUnit;
_dangerUnit disableAI "MOVE";
_dangerUnit setCombatMode "BLUE";
(group _dangerUnit) setBehaviour "SAFE";
[_dangerUnit, 4] call BCT_waitUnitInit;

[behaviour _dangerUnit, "SAFE", "fresh unit should start SAFE before bcombat_fnc_danger"] call BCT_assertEqual;
[_dangerUnit, objNull] call bcombat_fnc_danger;
[behaviour _dangerUnit, "COMBAT", "bcombat_fnc_danger with objNull should escalate SAFE group to COMBAT"] call BCT_assertEqual;

// --- 2. Grenade Explode EH alerts at true detonation position (MiniGrenade isKindOf GrenadeHand) ---
private _origGrenadeRange = bcombat_hearing_grenade_distance;
bcombat_hearing_grenade_distance = 100;
private _gListener = [west, [3200, 3000, 0]] call BCT_spawnUnit;
private _gThrower = [east, [3200, 3160, 0]] call BCT_spawnUnit; // 160m away (> 100m grenade hearing range)

{
	_x disableAI "MOVE";
	_x disableAI "AUTOTARGET";
	_x setCombatMode "BLUE";
	_x allowDamage false;
} forEach [_gListener, _gThrower];
_gListener setDir 180; // facing away from thrower
(group _gListener) setBehaviour "SAFE";

[_gListener, 4] call BCT_waitUnitInit;
[_gThrower, 4] call BCT_waitUnitInit;

private _gren = createVehicle ["mini_Grenade", [3200, 3015, 0.5], [], 0, "CAN_COLLIDE"];
_gren setShotParents [_gThrower, _gThrower];
[_gThrower, "Throw", "MiniGrenadeMuzzle", "MiniGrenadeMuzzle", "mini_Grenade", "MiniGrenade", _gren] call bcombat_fnc_eh_fired;
triggerAmmo _gren;

private _grenHeard = [{ behaviour _gListener == "COMBAT" && { (_gListener getVariable ["bcombat_suppression_level", 0]) > 0 } }, 4, 0.05] call BCT_waitUntil;
[_grenHeard, "MiniGrenade Explode EH should alert listener at detonation site (15m) even when thrower is 160m away"] call BCT_assertTrue;
bcombat_hearing_grenade_distance = _origGrenadeRange;

// --- 3. bcombat_fnc_investigate respects bcombat_allow_investigate ---
private _origInvestigate = bcombat_allow_investigate;
bcombat_allow_investigate = false;
_dangerUnit setVariable ["bcombat_investigate_time", nil];
[_dangerUnit, [3120, 3000, 0], 10, _gThrower] call bcombat_fnc_investigate;
[isNil { _dangerUnit getVariable "bcombat_investigate_time" }, "bcombat_fnc_investigate should do nothing when bcombat_allow_investigate is false"] call BCT_assertTrue;
bcombat_allow_investigate = true;
[_dangerUnit, [3120, 3000, 0], 10, _gThrower] call bcombat_fnc_investigate;
bcombat_allow_investigate = _origInvestigate;

// --- 4. Live Dedicated <-> HC1 bidirectional MP gunfire hearing ---
private _hcReady = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 5, 0.25] call BCT_waitUntil;
if (_hcReady) then {
	private _hcOwner = owner HC1;

	// 4a. HC1-owned shooter -> Server-owned SAFE listener (120m apart, listener facing away).
	private _srvListener = [west, [3300, 3000, 0]] call BCT_spawnUnit;
	private _hcShooter = [east, [3420, 3000, 0]] call BCT_spawnUnit;

	{
		_x disableAI "MOVE";
		_x disableAI "AUTOTARGET";
		_x setCombatMode "BLUE";
		_x allowDamage false;
	} forEach [_srvListener, _hcShooter];
	_srvListener setDir 270; // facing west, away from east shooter
	_hcShooter setDir 90;    // firing east, away from listener (so no Cause-9 bullet pass)
	(group _srvListener) setBehaviour "SAFE";

	[_srvListener, 4] call BCT_waitUnitInit;
	[_hcShooter, 4] call BCT_waitUnitInit;
	// A squadmate of the listener: background gunfire alerts every soldier who hears it, not only the leader.
	private _srvMember = (group _srvListener) createUnit ["B_Soldier_F", [3300, 3010, 0], [], 0, "NONE"];
	_srvMember disableAI "MOVE";
	_srvMember allowDamage false;
	[_srvMember, 4] call BCT_waitUnitInit;

	(group _hcShooter) setGroupOwner _hcOwner;
	private _tx1 = [{ !local _hcShooter && { owner _hcShooter == _hcOwner } }, 8, 0.1] call BCT_waitUntil;
	[_tx1, "HC shooter should transfer to HC1"] call BCT_assertTrue;

	// Wait for HC1 Local EH and replicated CBA degradation=-1 before firing a real round.
	BCT_hcFired = nil;
	[[_hcShooter], {
		params ["_u"];
		private _readyDeadline = diag_tickTime + 4;
		waitUntil {
			diag_tickTime >= _readyDeadline
			|| { local _u && { _u getVariable ["bcombat_init_done", false] } && { bcombat_degradation_distance == -1 } }
		};
		private _w = primaryWeapon _u;
		private _m = (getArray (configFile >> "CfgWeapons" >> _w >> "muzzles")) param [0, _w];
		if (_m == "this") then { _m = _w; };
		private _startAmmo = _u ammo _w;
		private _deadline = diag_tickTime + 4;
		while { diag_tickTime < _deadline && { (_u ammo _w) >= _startAmmo } } do {
			_u forceWeaponFire [_m, "Single"];
			sleep 0.15;
		};
		BCT_hcFired = [(_u ammo _w) < _startAmmo, bcombat_degradation_distance];
		publicVariableServer "BCT_hcFired";
	}] remoteExec ["spawn", _hcOwner];

	private _hcFiredReported = [{ !isNil "BCT_hcFired" }, 10, 0.1] call BCT_waitUntil;
	[_hcFiredReported, "HC1 should report its shot and degradation setting"] call BCT_assertTrue;
	if (_hcFiredReported) then {
		BCT_hcFired params ["_hcFired", "_hcDegrade"];
		[_hcFired, "HC1-owned shooter should fire a live rifle round"] call BCT_assertTrue;
		[_hcDegrade, -1, "CBA should replicate the server's degradation setting to HC1"] call BCT_assertEqual;
	};
	BCT_hcFired = nil;

	// Heard gunfire alerts (alertness and a crouch window); it does not suppress.
	private _srvHeard = [{ behaviour _srvListener == "COMBAT" && { ([_srvListener] call bcombat_fnc_alertness) > 0 } }, 5, 0.1] call BCT_waitUntil;
	[_srvHeard, format ["Server-owned SAFE AI should be alerted to COMBAT by HC1-owned gunfire (behaviour=%1 alert=%2)", behaviour _srvListener, [_srvListener] call bcombat_fnc_alertness]] call BCT_assertTrue;
	[_srvListener getVariable ["bcombat_suppression_level", 0], 0, "heard gunfire must not suppress the Server-owned listener"] call BCT_assertEqual;
	[([_srvListener] call bcombat_fnc_alert_source) select 0, "gunfire", "heard gunfire should name its source"] call BCT_assertEqual;
	[!isNil { _srvMember getVariable "bcombat_alert_gunfire_window" }, "The receiving owner must coalesce relayed gunfire"] call BCT_assertTrue;
	[(_srvListener getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"relayed gunfire alone gives no pursuit point on server"] call BCT_assertEqual;
	private _memberAlert = [_srvMember] call bcombat_fnc_alertness;
	[_memberAlert > 0, format ["the listener's squadmate should be alerted by HC1-owned gunfire (alert=%1)", _memberAlert]] call BCT_assertTrue;
	[_srvMember getVariable ["bcombat_suppression_level", 0], 0, "heard gunfire must not suppress the squadmate"] call BCT_assertEqual;

	// 4b. Server-owned shooter -> HC1-owned SAFE listener (120m apart, listener facing away).
	private _hcListener = [west, [3600, 3000, 0]] call BCT_spawnUnit;
	private _srvShooter = [east, [3720, 3000, 0]] call BCT_spawnUnit;

	{
		_x disableAI "MOVE";
		_x disableAI "AUTOTARGET";
		_x setCombatMode "BLUE";
		_x allowDamage false;
	} forEach [_hcListener, _srvShooter];
	_hcListener setDir 270;
	_srvShooter setDir 90;
	(group _hcListener) setBehaviour "SAFE";

	[_hcListener, 4] call BCT_waitUnitInit;
	[_srvShooter, 4] call BCT_waitUnitInit;

	(group _hcListener) setGroupOwner _hcOwner;
	private _tx2 = [{ !local _hcListener && { owner _hcListener == _hcOwner } }, 8, 0.1] call BCT_waitUntil;
	[_tx2, "HC listener should transfer to HC1"] call BCT_assertTrue;

	// Wait for HC1 Local EH to finish local setup before firing on Server.
	BCT_hcReady = nil;
	[[_hcListener], {
		params ["_u"];
		private _deadline = diag_tickTime + 4;
		waitUntil { diag_tickTime >= _deadline || { local _u && { _u getVariable ["bcombat_init_done", false] } } };
		(group _u) setBehaviour "SAFE";
		BCT_hcReady = local _u && { _u getVariable ["bcombat_init_done", false] };
		publicVariableServer "BCT_hcReady";
	}] remoteExec ["spawn", _hcOwner];
	[{ !isNil "BCT_hcReady" && { BCT_hcReady } }, 6, 0.1] call BCT_waitUntil;
	BCT_hcReady = nil;

	// Fire a live round on Server.
	private _sw = primaryWeapon _srvShooter;
	private _sm = (getArray (configFile >> "CfgWeapons" >> _sw >> "muzzles")) param [0, _sw];
	if (_sm == "this") then { _sm = _sw; };
	private _sStartAmmo = _srvShooter ammo _sw;
	private _sDeadline = diag_tickTime + 4;
	while { diag_tickTime < _sDeadline && { (_srvShooter ammo _sw) >= _sStartAmmo } } do {
		_srvShooter forceWeaponFire [_sm, "Single"];
		sleep 0.15;
	};
	[(_srvShooter ammo _sw) < _sStartAmmo, "Server-owned shooter should fire a live rifle round"] call BCT_assertTrue;

	// Probe HC1 listener state.
	BCT_hcHeard = nil;
	[[_hcListener], {
		params ["_u"];
		private _deadline = diag_tickTime + 4;
		waitUntil {
			diag_tickTime >= _deadline
			|| { behaviour _u == "COMBAT" && { ([_u] call bcombat_fnc_alertness) > 0 } }
		};
		BCT_hcHeard = [behaviour _u, [_u] call bcombat_fnc_alertness,(_u getVariable ["bcombat_last_sight",[]]) param [3,[]]];
		publicVariableServer "BCT_hcHeard";
	}] remoteExec ["spawn", _hcOwner];

	private _hcProbeOk = [{ !isNil "BCT_hcHeard" }, 6, 0.1] call BCT_waitUntil;
	[_hcProbeOk, "HC1 should report listener state after Server gunfire"] call BCT_assertTrue;
	if (_hcProbeOk) then {
		BCT_hcHeard params ["_hcBeh", "_hcAlert", "_hcSight"];
		[_hcSight,[],"relayed gunfire alone gives no pursuit point on HC"] call BCT_assertEqual;
		[_hcBeh, "COMBAT", "HC1-owned SAFE AI should escalate to COMBAT from Server gunfire"] call BCT_assertEqual;
		[_hcAlert > 0, format ["HC1-owned AI should be alerted by Server gunfire (got %1)", _hcAlert]] call BCT_assertTrue;
		// No suppression check here: 4a's shooter fires east along this listener's row, so a round can pass it.
	};
	BCT_hcHeard = nil;

	// Spawn a remotely owned grenade on HC1 and feed it through server-side bcombat_fnc_eh_fired
	// to verify the -serverMod !local _bullet Deleted fallback relays at the replicated detonation site.
	BCT_remoteGrenadeDetonation = [];
	BCT_remoteGrenadeRelays = [];
	BCT_remoteGrenadeHooked = 0;
	BCT_remoteGrenadeShooter = _srvShooter;
	private _grenadeRelayEH = ["bcombat_grenadeExploded", {
		params ["_source", "_posASL"];
		if (_source isEqualTo BCT_remoteGrenadeShooter) then { BCT_remoteGrenadeRelays pushBack _posASL; };
	}] call CBA_fnc_addEventHandler;
	private _testProjEH = addMissionEventHandler ["ProjectileCreated", {
		params ["_proj"];
		// Other HC-owned soldiers can throw grenades during this trial.
		if (!local _proj && { typeOf _proj == "mini_Grenade" } && { _proj distance2D [3520, 3160] < 15 }) then {
			BCT_remoteGrenadeHooked = BCT_remoteGrenadeHooked + 1;
			[BCT_remoteGrenadeShooter, "Throw", "MiniGrenadeMuzzle", "MiniGrenadeMuzzle", "mini_Grenade", "MiniGrenade", _proj] call bcombat_fnc_eh_fired;
		};
	}];
	[{
		private _timed = createVehicle ["mini_Grenade", [3520, 3160, 0.2], [], 0, "CAN_COLLIDE"];
		_timed setShotParents [player, player];
		_timed setVelocity [0, 12, 8];
		_timed addEventHandler ["Explode", {
			BCT_remoteGrenadeDetonation = _this select 1;
			publicVariableServer "BCT_remoteGrenadeDetonation";
		}];
	}] remoteExec ["call", _hcOwner];
	private _relayArrived = [{ BCT_remoteGrenadeRelays isNotEqualTo [] && { BCT_remoteGrenadeDetonation isNotEqualTo [] } }, 8, 0.05] call BCT_waitUntil;
	removeMissionEventHandler ["ProjectileCreated", _testProjEH];
	[BCT_remoteGrenadeHooked, 1, "server should receive the remote grenade from HC1"] call BCT_assertEqual;
	[_relayArrived, "server should relay a remotely owned grenade at detonation via Deleted fallback"] call BCT_assertTrue;
	if (_relayArrived) then {
		[(BCT_remoteGrenadeRelays select 0) distance BCT_remoteGrenadeDetonation, 0, 2, "server relay should use the replicated detonation position"] call BCT_assertNear;
	};
	["bcombat_grenadeExploded", _grenadeRelayEH] call CBA_fnc_removeEventHandler;
	BCT_remoteGrenadeShooter = nil;
	BCT_remoteGrenadeHooked = nil;
	BCT_remoteGrenadeRelays = nil;
	BCT_remoteGrenadeDetonation = nil;

	[[_srvListener, _srvMember, _hcShooter, _hcListener, _srvShooter]] call BCT_cleanup;
};

["bcombat_degradation_distance", _origDegrade, _origDegradePriority, "server"] call CBA_settings_fnc_set;
[[_dangerUnit, _gListener, _gThrower]] call BCT_cleanup;
