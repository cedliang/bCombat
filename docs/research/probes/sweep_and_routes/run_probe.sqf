// Registered as test_cm_routes by prepare_routes.py. Runs the probe on the server, then on the Headless Client when one is
// there, and logs each line as [CM].
private _show = {
	params ["_where", "_done"];
	{ diag_log text format ["[CM] %1 %2 | %3", _done select 0, _where, _x]; } forEach (_done select 3);
};
CM_doneHere = nil;
CM_doneThere = nil;
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 20, 0.2] call BCT_waitUntil;
// With a client connected the server runs without its frame cap, which is what turn_load wants from --hc.
if (_hc && { "PROBE" != "turn_load" }) then {
	[[[5400, 3000, 0], 120], "probes\PROBE.sqf"] remoteExec ["execVM", owner HC1];
	[[{ !isNil "CM_doneThere" }, 900, 0.5] call BCT_waitUntil, "finished on the client"] call BCT_assertTrue;
	if (!isNil "CM_doneThere") then { ["client", CM_doneThere] call _show; };
} else {
	private _job = [[2400, 3000, 0], 120] execVM "probes\PROBE.sqf";
	waitUntil { sleep 0.5; scriptDone _job };
	[!isNil "CM_doneHere", "finished on the server"] call BCT_assertTrue;
	if (!isNil "CM_doneHere") then { ["server", CM_doneHere] call _show; };
};
[true, "done"] call BCT_assertTrue;
