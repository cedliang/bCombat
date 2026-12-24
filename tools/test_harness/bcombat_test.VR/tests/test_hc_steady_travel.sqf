// A soldier handed to the headless client in the middle of a hop along a route (lib/route.sqf). The old owner stops at
// once, and nothing of it follows him: the new owner sees no record, his behaviour and AI features as the mission left
// them, and can order him about. The developer overlay's listening stays behind as well: the new owner starts its own at the
// first request, and sends a viewer here the plan Arma makes there, once.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 10, 0.2] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _start = [5200, 1500, 0];
private _u = [west, _start] call BCT_spawnUnit;
_u setPosATL _start;
_u allowDamage false;
(group _u) setBehaviour "AWARE";
[[_u] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue;
sleep 1;
// The hop takes over from the engine's walk, so he is handed over with an order. Without one the engine may lose the
// next order the new owner gives, whether he hops, stands or runs (VR probe).
private _oldWait = bcombat_route_quiet_wait;
bcombat_route_quiet_wait = 0;
private _onRoute = {
	private _hop = _u getVariable "bcombat_hop";
	!isNil "_hop" && { "route" in _hop }
};
private _goal = _start vectorAdd [25, 0, 0];
[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, "hit"]] call bcombat_fnc_task_set,
	"cover walk accepted"] call BCT_assertTrue;
[[{ call _onRoute && { _u distance2D _start > 3 } }, 10, 0.02] call BCT_waitUntil, "running along a route"] call BCT_assertTrue;
private _behaviour = combatBehaviour _u;
[_u] call bcombat_fnc_debug_watch;
[(group _u) setGroupOwner owner HC1, "handed over mid-walk"] call BCT_assertTrue;
[[{ !local _u && { !([_u] call bcombat_fnc_hop_active) } && { isNil { _u getVariable "bcombat_route" } } }, 10, 0.02] call BCT_waitUntil,
	"the old owner lets go"] call BCT_assertTrue;
[isNil { _u getVariable "bcombat_debug_watch" } && { !(_u in bcombat_debug_watched) }, "the overlay's listening does not outlast the handover"] call BCT_assertTrue;
BCT_steadyReply = nil;
[[_u, _start vectorAdd [-60, 0, 0]], {
	params ["_u", "_west"];
	call compile preprocessFileLineNumbers "tests\helpers.sqf";
	[{ local _u && { _u getVariable ["bcombat_init_done", false] } }, 10, 0.1] call BCT_waitUntil;
	private _clean = [[_u] call bcombat_fnc_hop_active, combatBehaviour _u, getForcedSpeed _u,
		["TARGET", "AUTOTARGET", "MOVE", "PATH"] select { !(_u checkAIFeature _x) }];
	private _x0 = getPosATL _u select 0;
	_u doMove _west;
	// A soldier just handed over can take his time over a first order on a busy client.
	private _went = [{ (getPosATL _u select 0) < _x0 - 4 }, 25, 0.1] call BCT_waitUntil;
	diag_log format ["[BCOMBAT_TEST] INFO steady travel after handover x0=%1 x=%2 cmd=%3 plan=%4", _x0, getPosATL _u select 0, currentCommand _u, expectedDestination _u];
	BCT_steadyReply = [clientOwner, _clean, _went, currentCommand _u, ((expectedDestination _u) select 0) distance2D _west < 3];
	publicVariableServer "BCT_steadyReply";
}] remoteExec ["spawn", owner HC1];
[[{ !isNil "BCT_steadyReply" }, 45, 0.1] call BCT_waitUntil, "HC replied"] call BCT_assertTrue;
if (!isNil "BCT_steadyReply") then {
	[BCT_steadyReply, [owner HC1, [false, _behaviour, -1, []], true, "MOVE", true], "HC got a clean soldier who follows its order"] call BCT_assertEqual;
};
BCT_steadyReply = nil;
// The overlay's path of a soldier on the client.
private _savedDev = bcombat_diagnostic_overlays;
bcombat_diagnostic_overlays = true;
private _viewer = createVehicle ["Land_HelipadEmpty_F", _start vectorAdd [0, -20, 0], [], 0, "CAN_COLLIDE"];
BCT_overlayRows = [];
private _replies = ["bcombat_debug_sample_reply", { BCT_overlayRows append _this }] call CBA_fnc_addEventHandler;
private _ask = { ["bcombat_debug_sample_request", [_viewer, [_u], [(_u getVariable ["bcombat_debug_path", [""]]) select 0]], _u] call CBA_fnc_targetEvent };
call _ask;
[[{ BCT_overlayRows isNotEqualTo [] }, 5, 0.05] call BCT_waitUntil, "the client answers a viewer"] call BCT_assertTrue;
private _east = _start vectorAdd [40, 30, 0];
[_u, _east] remoteExec ["doMove", _u];
[[{ call _ask; !isNil { _u getVariable "bcombat_debug_path" } }, 20, 0.25] call BCT_waitUntil, "the plan he walks by arrives here"] call BCT_assertTrue;
private _path = (_u getVariable ["bcombat_debug_path", ["", [[0, 0, 0]]]]) select 1;
[(_path select -1) distance2D _east < 1, format ["and leads where he was sent (%1)", _path]] call BCT_assertTrue;
sleep 1;
BCT_overlayRows = [];
call _ask;
[[{ BCT_overlayRows isNotEqualTo [] }, 5, 0.05] call BCT_waitUntil, "the client answers again"] call BCT_assertTrue;
[BCT_overlayRows findIf { count _x > 3 }, -1, format ["a path the viewer has is not sent again (%1)", BCT_overlayRows]] call BCT_assertEqual;
["bcombat_debug_sample_reply", _replies] call CBA_fnc_removeEventHandler;
BCT_overlayRows = nil;
bcombat_diagnostic_overlays = _savedDev;
[_u, _viewer] call BCT_cleanup;
bcombat_route_quiet_wait = _oldWait;
