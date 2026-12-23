// Counts how often a scene reaches the two timed decisions. Paste before the scene starts, and log BCT_n when it ends:
//   diag_log format ["[BCOMBAT_TEST] INFO counted %1", BCT_n toArray false];
// asked: a retry was scheduled. checked: it came due and was still wanted. landing: a review came due on the same hold.
// Early means before its own time on the clock that judges it. Paste it once a mission: twice, it would call itself.
BCT_n = createHashMapFromArray [["asked", 0], ["checked", 0], ["checkedEarly", 0], ["landing", 0], ["landingEarly", 0]];
BCT_oSchedule = bcombat_fnc_cover_retry_schedule;
BCT_oCheck = bcombat_fnc_cover_retry_check;
BCT_oLanding = bcombat_fnc_position_landing;
bcombat_fnc_cover_retry_schedule = {
	private _u = _this select 0;
	_this call BCT_oSchedule;
	if (!isNil { _u getVariable "bcombat_cover_retry" }) then { BCT_n set ["asked", (BCT_n get "asked") + 1] };
};
bcombat_fnc_cover_retry_check = {
	params ["_u", "_t"];
	if ((_u getVariable ["bcombat_cover_retry", []]) isEqualRef _t) then {
		BCT_n set ["checked", (BCT_n get "checked") + 1];
		if (time < _t select 0) then { BCT_n set ["checkedEarly", (BCT_n get "checkedEarly") + 1] };
	};
	_this call BCT_oCheck;
};
bcombat_fnc_position_landing = {
	params ["_u", "_h"];
	if (([_u] call bcombat_fnc_cover_hold) isEqualRef _h) then {
		BCT_n set ["landing", (BCT_n get "landing") + 1];
		private _e = (([_u] call bcombat_fnc_owner_record) get "cover") getOrDefault ["episode", createHashMap];
		if (time < (_e getOrDefault ["next", 0])) then { BCT_n set ["landingEarly", (BCT_n get "landingEarly") + 1] };
	};
	_this call BCT_oLanding;
};
