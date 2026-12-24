// What one long frame adds to each clock. For every length: six long frames, by turns from a scheduled script (inside
// isNil) and from an EachFrame handler, with every frame of the 0.2 s before and the 0.5 s after recorded.
// Row: length asked, where, length spent, then over the whole window the gain of diag_tickTime, time, CBA_missionTime
// and serverTime in ms, the gain of time in the two frames after the long one, and diag_deltaTime there.
call compile preprocessFileLineNumbers "probes\common.sqf";
CM_log = [];
CM_rec = false;
CM_want = 0;
CM_spent = 0;
private _eh = addMissionEventHandler ["EachFrame", {
	if (CM_rec) then { CM_log pushBack [diag_frameNo, time, CBA_missionTime, diag_tickTime, diag_deltaTime, serverTime]; };
	if (CM_want > 0) then { CM_spent = [CM_want] call CM_hitch; CM_want = 0; };
}];
private _f0 = diag_frameNo;
private _t0 = diag_tickTime;
sleep 2;
["fps %1", ((diag_frameNo - _f0) / (diag_tickTime - _t0)) toFixed 1] call CM_say;
["float32 %1 %2", str ((65536 + 0.005) - 65536), str ((16777216 + 1) - 16777216)] call CM_say;
{
	private _len = _x;
	for "_r" from 0 to 5 do {
		sleep (0.3 + random 0.2);
		isNil { CM_log = []; CM_rec = true; CM_spent = 0; };
		sleep 0.2;
		private _where = ["script", "frame"] select (_r mod 2);
		if (_len > 0) then {
			if (_where == "script") then { isNil { CM_spent = [_len] call CM_hitch; }; } else { CM_want = _len; };
		};
		sleep 0.5;
		private _log = [];
		isNil { CM_rec = false; _log = CM_log; };
		private _a = _log select 0;
		private _b = _log select -1;
		// The interval of the long frame, by wall time.
		private _at = 1;
		for "_i" from 1 to count _log - 1 do {
			if ((_log select _i select 3) - (_log select (_i - 1) select 3) > (_log select _at select 3) - (_log select (_at - 1) select 3)) then { _at = _i; };
		};
		private _steps = [];
		for "_i" from _at to ((_at + 2) min (count _log - 1)) do {
			_steps pushBack [
				(1000 * ((_log select _i select 1) - (_log select (_i - 1) select 1))) toFixed 1,
				(1000 * ((_log select _i select 2) - (_log select (_i - 1) select 2))) toFixed 1,
				(1000 * (_log select _i select 4)) toFixed 1
			];
		};
		["hitch len=%1 where=%2 spent=%3 frames=%4 tick=%5 time=%6 cba=%7 server=%8 steps=%9", _len, _where, (1000 * CM_spent) toFixed 1, count _log,
			(1000 * ((_b select 3) - (_a select 3))) toFixed 1, (1000 * ((_b select 1) - (_a select 1))) toFixed 1,
			(1000 * ((_b select 2) - (_a select 2))) toFixed 1, (1000 * ((_b select 5) - (_a select 5))) toFixed 1, _steps] call CM_say;
	};
} forEach [0, 0.05, 0.08, 0.1, 0.12, 0.15, 0.2, 0.3, 0.5, 1];
removeMissionEventHandler ["EachFrame", _eh];
["clock"] call CM_reply;
