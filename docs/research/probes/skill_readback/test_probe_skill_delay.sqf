// Needs --hc. The delay of the second application on the client, with the server and the client slowed in turn.
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
BCT_sd_server = 0;
private _slow = addMissionEventHandler ["EachFrame", {
	if (BCT_sd_server > 0) then { private _t = diag_tickTime + BCT_sd_server; for "_i" from 0 to 1e6 do { if (diag_tickTime > _t) exitWith {} } };
}];
{
	_x params ["_name", "_server", "_client"];
	BCT_sd_server = _server;
	BCT_sdHC = nil;
	private _f0 = diag_frameNo;
	private _t0 = diag_tickTime;
	[[_client], {
		BCT_sdHC = [[2000, 3000, 0], 20, _this select 0] call compile preprocessFileLineNumbers "tests\skill_delay.sqf";
		publicVariableServer "BCT_sdHC";
	}] remoteExec ["spawn", owner HC1];
	[[{ !isNil "BCT_sdHC" }, 200, 0.5] call BCT_waitUntil, "the client reported " + _name] call BCT_assertTrue;
	private _fps = (diag_frameNo - _f0) / (diag_tickTime - _t0);
	BCT_sd_server = 0;
	if (!isNil "BCT_sdHC") then {
		BCT_sdHC params ["_cfps", "_n", "_missed", "_d", "_change", "_grid"];
		diag_log text format ["[BCOMBAT_TEST] INFO delay %1: server fps %2, client fps %3, writes %4, not seen %5, median %6 s, longest %7 s, change up to %8 steps, off a step by up to %9",
			_name, _fps toFixed 1, _cfps toFixed 1, _n, _missed, (_d param [floor (count _d / 2), -1]) toFixed 3, (_d param [count _d - 1, -1]) toFixed 3, _change toFixed 3, _grid toFixed 4];
	};
} forEach [["both fast", 0, 0], ["server 10 fps", 0.1, 0], ["server 4 fps", 0.25, 0], ["client 10 fps", 0, 0.1], ["both 10 fps", 0.1, 0.1], ["server 1 fps", 1, 0]];
removeMissionEventHandler ["EachFrame", _slow];
