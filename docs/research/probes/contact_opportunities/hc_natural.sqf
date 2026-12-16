// Headless Client full-detail verification: runs the overlap contact scene with the
// West AI observer transferred to HC1, verifies bcombat_degradation_distance = -1 and
// full-detail bcombat_fnc_danger_handle_queue execution on the HC owner, with zero
// vanilla danger fallback calls.

call compile preprocessFileLineNumbers "common.sqf";

params ["_scene", "_obs", "_cycle", "_windowOverride", "_hc"];
[_hc && { !isNil "HC1" } && { !isNull HC1 } && { owner HC1 > 2 }, "hc_overlap requires live HC1"] call BCT_assertTrue;

call CO_logSettings;

private _hcOwner = owner HC1;
private _origin = [3000, 3000, 0];
private _walls = [];
{
	private _p = _origin vectorAdd [_x, 40, 0];
	private _w = createVehicle ["Land_CncWall4_F", _p, [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	_w setPosATL _p;
	_walls pushBack _w;
} forEach [-20, -15.2, -10.4, -1.6, 3.2, 17.0, 21.8];
sleep 0.2;

// Prepare HC1 full-detail state and lightweight batch observer.
CO_hcReady = nil;
CO_hcReport = nil;

[[_hcOwner], {
	params ["_expectedOwner"];
	bcombat_degradation_distance = -1;
	bcombat_player_positions_until = -1;
	{ if (!isNil { _x getVariable "bcombat_degradation_cache" }) then { _x setVariable ["bcombat_degradation_cache", nil]; }; } forEach allUnits;
	CO_hcBatches = [];
	CO_hcFbSig = 0;
	CO_hcFbStop = 0;
	CO_hcOrigSig = bcombat_fnc_danger_signal_enemy;
	bcombat_fnc_danger_signal_enemy = { CO_hcFbSig = CO_hcFbSig + 1; _this call CO_hcOrigSig };
	CO_hcOrigStop = bcombat_fnc_danger_fallback_may_stop;
	bcombat_fnc_danger_fallback_may_stop = { CO_hcFbStop = CO_hcFbStop + 1; _this call CO_hcOrigStop };
	CO_hcOrigDanger = bcombat_fnc_danger_handle_queue;
	bcombat_fnc_danger_handle_queue = {
		private _u = _this param [0, objNull];
		private _q = _this param [1, []];
		if (!isNil "CO_hcTargetNet" && { netId _u == CO_hcTargetNet }) then {
			private _raw = _q apply { [_x param [0, -1], netId (_x param [3, objNull])] };
			CO_hcBatches pushBack [round (time * 1000) / 1000, diag_frameNo, clientOwner, local _u, [_u] call bcombat_fnc_is_in_detail_range, _raw];
		};
		_this call CO_hcOrigDanger
	};
	private _fsmSafe = (getText (configFile >> "CfgVehicles" >> "CAManBase" >> "fsmDanger")) splitString "\" joinString "/";
	[[clientOwner, _expectedOwner, bcombat_init_done, bcombat_degradation_distance, _fsmSafe], {
		CO_hcReady = _this;
	}] remoteExecCall ["call", 2];
}] remoteExecCall ["call", _hcOwner];

private _gotReady = [{ !isNil "CO_hcReady" }, 10, 0.05] call BCT_waitUntil;
[_gotReady, "HC1 must acknowledge full-detail setup"] call BCT_assertTrue;
["hcReady", CO_hcReady] call BCR_log;

private _grpW = createGroup [west, true];
private _w0 = _grpW createUnit ["B_Soldier_F", _origin, [], 0, "NONE"];
_w0 setDir 0;
_w0 allowFleeing 0;
_grpW setBehaviour "AWARE";
_grpW setCombatMode "YELLOW";
[_w0, 8] call BCT_waitUnitInit;

// Transfer West observer to HC1 and verify ownership and locality on HC1.
private _transferred = _grpW setGroupOwner _hcOwner;
[_transferred, "setGroupOwner to HC1 must succeed"] call BCT_assertTrue;
private _rem = [{ !local _w0 && { owner _w0 == _hcOwner } }, 10, 0.05] call BCT_waitUntil;
[_rem, "W0 must become remote on server and owned by HC1"] call BCT_assertTrue;

CO_hcOwnedAck = nil;
[[netId _w0], {
	params ["_net"];
	CO_hcTargetNet = _net;
	private _u = objectFromNetId _net;
	// Wait briefly if InitPost/Local settling is still running.
	private _ok = !isNull _u && { local _u } && { [_u] call bcombat_fnc_is_ai_unit } && { [_u] call bcombat_fnc_is_in_detail_range };
	[[clientOwner, _net, !isNull _u, local _u, [_u] call bcombat_fnc_is_ai_unit, [_u] call bcombat_fnc_is_in_detail_range], {
		CO_hcOwnedAck = _this;
	}] remoteExecCall ["call", 2];
}] remoteExecCall ["call", _hcOwner];

private _gotAck = [{ !isNil "CO_hcOwnedAck" }, 10, 0.05] call BCT_waitUntil;
[_gotAck, "HC1 must confirm W0 locality and detail range"] call BCT_assertTrue;
["hcOwned", CO_hcOwnedAck] call BCR_log;
[(CO_hcOwnedAck select 3) && { CO_hcOwnedAck select 4 } && { CO_hcOwnedAck select 5 },
	format ["W0 must be local, active AI, and in detail range on HC1: %1", CO_hcOwnedAck]] call BCT_assertTrue;

// Spawn East walking contacts on server (hidden behind screens).
private _grpE0 = createGroup [east, true];
private _e0 = _grpE0 createUnit ["O_Soldier_F", _origin vectorAdd [-13, 43, 0], [], 0, "NONE"];
_e0 setPosATL (_origin vectorAdd [-13, 43, 0]);
_e0 allowDamage false; _e0 allowFleeing 0; _e0 setUnitPos "UP";
{ _e0 disableAI _x; } forEach ["AUTOCOMBAT", "COVER", "SUPPRESSION", "TARGET", "AUTOTARGET", "FSM"];
_grpE0 setBehaviour "CARELESS"; _grpE0 setCombatMode "BLUE"; _grpE0 setSpeedMode "NORMAL";

private _grpE1 = createGroup [east, true];
private _e1 = _grpE1 createUnit ["O_Soldier_F", _origin vectorAdd [18, 43, 0], [], 0, "NONE"];
_e1 setPosATL (_origin vectorAdd [18, 43, 0]);
_e1 allowDamage false; _e1 allowFleeing 0; _e1 setUnitPos "UP";
{ _e1 disableAI _x; } forEach ["AUTOCOMBAT", "COVER", "SUPPRESSION", "TARGET", "AUTOTARGET", "FSM"];
_grpE1 setBehaviour "CARELESS"; _grpE1 setCombatMode "BLUE"; _grpE1 setSpeedMode "LIMITED";

sleep 1.0;
private _t0 = time;
_e0 doMove (_origin vectorAdd [1, 43, 0]);
_e1 doMove (_origin vectorAdd [7, 43, 0]);
sleep 8.0;
_e1 doMove (_origin vectorAdd [18, 43, 0]);
sleep 5.0;
_e0 doMove (_origin vectorAdd [-13, 43, 0]);
_e1 doMove (_origin vectorAdd [7, 43, 0]);
sleep 8.0;

// Collect HC1 danger-queue journal and restore HC1 handlers.
[[], {
	bcombat_fnc_danger_handle_queue = CO_hcOrigDanger;
	bcombat_fnc_danger_signal_enemy = CO_hcOrigSig;
	bcombat_fnc_danger_fallback_may_stop = CO_hcOrigStop;
	[[clientOwner, count CO_hcBatches, CO_hcFbSig, CO_hcFbStop, CO_hcBatches], {
		CO_hcReport = _this;
	}] remoteExecCall ["call", 2];
}] remoteExecCall ["call", _hcOwner];

private _gotRep = [{ !isNil "CO_hcReport" }, 10, 0.05] call BCT_waitUntil;
[_gotRep, "HC1 must return danger batch journal"] call BCT_assertTrue;
CO_hcReport params ["_repOwner", "_nBatches", "_fbSig", "_fbStop", "_batches"];
["hcSummary", _repOwner, netId _w0, netId _e0, netId _e1, _nBatches, _fbSig, _fbStop] call BCR_log;
{
	["hcBatch", _x] call BCR_log;
} forEach _batches;
["fallback", _fbSig, _fbStop] call BCR_log;
[_nBatches > 0 && { _fbSig == 0 } && { _fbStop == 0 },
	format ["HC1 must run full-detail danger_handle_queue with zero fallback (batches=%1 fb=%2/%3)", _nBatches, _fbSig, _fbStop]] call BCT_assertTrue;

{ deleteVehicle _x; } forEach _walls;
[[_w0, _e0, _e1]] call BCT_cleanup;
sleep 0.2;
true
