// Registered as test_cm_clock, test_cm_callbacks and test_cm_routes by probe.py. Runs the probe on the server, then on
// the Headless Client when one is there, and logs each line as [CM].
private _probe = BCT_currentTest select [8];
private _args = switch (_probe) do {
	case "callbacks": { [[2400, 3000, 0], 15] };
	case "routes": { [[2400, 3000, 0], 120] };
	default { [] };
};
private _show = {
	params ["_where", "_done"];
	{ diag_log text format ["[CM] %1 %2 | %3", _done select 0, _where, _x]; } forEach (_done select 3);
};
CM_doneHere = nil;
CM_doneThere = nil;
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, [1, 20] select (missionNamespace getVariable ["CM_hc", false]), 0.2] call BCT_waitUntil;
if !(missionNamespace getVariable ["CM_onlyClient", false]) then {
	private _job = _args execVM format ["probes\%1.sqf", _probe];
	waitUntil { sleep 0.5; scriptDone _job };
	[!isNil "CM_doneHere", _probe + " finished on the server"] call BCT_assertTrue;
	if (!isNil "CM_doneHere") then { ["server", CM_doneHere] call _show; };
};
if (_hc) then {
	if (count _args > 0) then { _args set [0, [5400, 3000, 0]]; };
	[_args, format ["probes\%1.sqf", _probe]] remoteExec ["execVM", owner HC1];
	[[{ !isNil "CM_doneThere" }, 500, 0.5] call BCT_waitUntil, _probe + " finished on the client"] call BCT_assertTrue;
	if (!isNil "CM_doneThere") then { ["client", CM_doneThere] call _show; };
};
[true, "done"] call BCT_assertTrue;
