// Does a soldier's AUTOCOMBAT switch travel with him when his squad changes machine, and can a restore made just
// before the change be lost on the way? Needs --hc.
// Each trial is a squad of three on the server:
//   A  AUTOCOMBAT off by the probe and back on _d seconds before the transfer (_d < 0: still off at the transfer)
//   B  AUTOCOMBAT off for good, as a mission would leave it
//   C  untouched
// The HC reads all three once they are local and again 3 s later, then the squad comes back and the server reads them.
// Case: "default", or delays joined by "_" with m for minus, e.g. m1_0_0.05 for -1, 0 and 0.05 s.
if (!_hc) exitWith { ["needs --hc"] call BCT_fail; false };
private _hcId = owner HC1;
// The HC's own bCombat stays out too, as on the server.
if (_mode == "excluded") then { [{ bcombat_allowed_sides = [civilian] }] remoteExec ["call", _hcId]; sleep 1 };
private _delays = [-1, 0, 0.02, 0.05, 0.1, 0.2, 0.4, 1];
if (_case != "default") then { _delays = (_case splitString "_") apply { parseNumber (_x regexReplace ["m", "-"]) } };
private _k = 0;
{
	private _d = _x;
	for "_rep" from 1 to 2 do {
		private _pos = [1500 + 600 * (_k mod 8), 1500 + 600 * floor (_k / 8), 0];
		_k = _k + 1;
		private _g = createGroup [west, true];
		private _units = [];
		{
			private _u = _g createUnit ["B_Soldier_F", _pos vectorAdd _x, [], 0, "NONE"];
			_u setPosATL (_pos vectorAdd _x);
			_units pushBack _u;
		} forEach [[0, 0, 0], [4, -4, 0], [-4, -4, 0]];
		_units params ["_a", "_b", "_c"];
		_g setBehaviour "COMBAT";
		sleep 3;
		_b disableAI "AUTOCOMBAT";
		_a disableAI "AUTOCOMBAT";
		private _tOff = time;
		if (_d >= 0) then {
			sleep 0.3;
			_a enableAI "AUTOCOMBAT";
			// Measured from the restore. A zero delay transfers in the same frame.
			if (_d > 0) then { private _until = time + _d; waitUntil { time >= _until } };
		};
		private _before = [_a, _b, _c] apply { _x checkAIFeature "AUTOCOMBAT" };
		_g setGroupOwner _hcId;
		private _moved = [{ !local _a && { !local _b } && { !local _c } }, 10, 0.02] call BCT_waitUntil;
		BCT_handoffReply = nil;
		// One argument, the list: remoteExec spawns [[_a, _b, _c]] spawn {...}.
		[[[_a, _b, _c]], {
			params ["_units"];
			private _until = time + 10;
			waitUntil { sleep 0.02; time > _until || { _units findIf { !local _x } < 0 } };
			private _arrive = _units apply { [local _x, _x checkAIFeature "AUTOCOMBAT", behaviour _x] };
			sleep 3;
			private _later = _units apply { [local _x, _x checkAIFeature "AUTOCOMBAT", behaviour _x] };
			BCT_handoffReply = [_arrive, _later];
			publicVariableServer "BCT_handoffReply";
		}] remoteExec ["spawn", _hcId];
		private _replied = [{ !isNil "BCT_handoffReply" }, 25, 0.05] call BCT_waitUntil;
		private _reply = if (_replied) then { BCT_handoffReply } else { [[], []] };
		// The remote copy as the server sees it while the HC owns them.
		private _remoteView = [_a, _b, _c] apply { _x checkAIFeature "AUTOCOMBAT" };
		_g setGroupOwner 2;
		private _back = [{ local _a && { local _b } && { local _c } }, 10, 0.02] call BCT_waitUntil;
		private _backNow = [_a, _b, _c] apply { _x checkAIFeature "AUTOCOMBAT" };
		sleep 3;
		private _backLater = [_a, _b, _c] apply { _x checkAIFeature "AUTOCOMBAT" };
		[["kind", "handoff"], ["delay", _d], ["rep", _rep], ["moved", _moved], ["replied", _replied], ["back", _back],
			["serverBefore", _before], ["hcArrive", _reply select 0], ["hcLater", _reply select 1],
			["serverRemoteView", _remoteView], ["serverBackNow", _backNow], ["serverBackLater", _backLater]] call MX_row;
		[_units] call BCT_cleanup;
		sleep 0.5;
	};
} forEach _delays;
BCT_handoffReply = nil;
true
