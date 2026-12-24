// The turn before a direct hop beside an uneven load: every second frame is held up by _burn ms. bench_hop's long_turn
// (90, 179 and -179 degrees) runs four times for each load, in an order that puts every load early and late.
//   delay        seconds until the first animation request, that is the length of the turn
//   short field  share of frames in which diag_deltaTime read less than 0.7 times the time since the frame before
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
private _manifest = missionNamespace getVariable "BCB_scenarioManifest";
BCB_scenarioManifest = [[BCT_currentTest, "long_turn"]];
CM_burn = 0;
CM_frames = [0, 0, 0];
CM_last = diag_tickTime;
private _eh = addMissionEventHandler ["EachFrame", {
	private _now = diag_tickTime;
	CM_frames set [0, (CM_frames select 0) + 1];
	if (diag_deltaTime < 0.7 * (_now - CM_last)) then { CM_frames set [1, (CM_frames select 1) + 1]; };
	CM_frames set [2, (CM_frames select 2) + _now - CM_last];
	CM_last = _now;
	if (CM_burn > 0 && { diag_frameNo mod 2 == 0 }) then {
		private _end = _now + CM_burn / 1000;
		for "_i" from 1 to 1e7 do { if (diag_tickTime >= _end) exitWith {}; };
	};
}];
{
	CM_burn = _x;
	CM_frames = [0, 0, 0];
	CM_last = diag_tickTime;
	diag_log text format ["[CM] turn_load server | burn %1 begins", _x];
	call compile preprocessFileLineNumbers "bench\bench_hop.sqf";
	diag_log text format ["[CM] turn_load server | burn %1 ends: frames %2, mean ms %3, short field %4", _x, CM_frames select 0,
		(1000 * (CM_frames select 2) / ((CM_frames select 0) max 1)) toFixed 1, ((CM_frames select 1) / ((CM_frames select 0) max 1)) toFixed 3];
} forEach [0, 12, 30, 30, 12, 0, 12, 0, 30, 30, 0, 12];
CM_burn = 0;
removeMissionEventHandler ["EachFrame", _eh];
if (isNil "_manifest") then { BCB_scenarioManifest = nil; } else { BCB_scenarioManifest = _manifest; };
["turn_load"] call CM_reply;
