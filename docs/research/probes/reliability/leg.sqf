// Inserted after the stock ATTACK admission and before the first cover request.
BCRL_subject = _k1;
BCRL_dest = +_k1Dest;
BCRL_rows = [];
BCRL_leg = bcombat_fnc_cover_leg_sample;
bcombat_fnc_cover_leg_sample = {
	private _bcrResult = _this call BCRL_leg;
	if (!isNil "_unit" && { _unit isEqualTo BCRL_subject }) then {
		private _bcrPos = _this select 3;
		private _bcrPlan = _this select 5;
		private _bcrValid = count _bcrPlan >= 2 && { _bcrPlan select [0,2] isNotEqualTo [0,0] };
		private _bcrError = if (_bcrValid) then { _bcrPlan distance2D _bcrPos } else { -1 };
		BCRL_rows pushBack [
			_this select 1, _this select 2, _bcrError, _this select 6, _bcrResult select 1, _bcrResult select 2,
			currentCommand _unit, _reasserts, (_this select 0) select 1, _progT, vectorMagnitude velocity _unit,
			moveToCompleted _unit, moveToFailed _unit, ((_this select 8) vectorDiff _bcrPos) select [0,2],
			_bcrPos distance2D BCRL_dest, local _unit, diag_frameNo
		];
	};
	_bcrResult
};
// ----
bcombat_fnc_cover_leg_sample = BCRL_leg;
private _bcrOutcome = [time, _k1Done, _k1Arrived, _k1Dragged, _k1 distance2D _k1Dest,
	[_k1] call BCT_ownerEntries, count BCRL_rows];
// ----
// Flush only after all test assertions have run.
diag_log text format ["[BCRL] %1", _bcrOutcome];
{ diag_log text format ["[BCRL] %1", _x] } forEach BCRL_rows;
BCRL_subject = nil;
BCRL_dest = nil;
BCRL_rows = nil;
BCRL_leg = nil;
