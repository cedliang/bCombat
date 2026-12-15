// The active objective changes while the actor still reports its original
// plan. Make the edit in the real unscheduled first-issue call so a frame
// boundary cannot turn this regression into a settled-order test.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
BCT_originalLaunch = bcombat_fnc_cover_launch;
bcombat_fnc_cover_launch = {
	private _u = _this select 0;
	private _case = _u getVariable ["BCT_editCase", ""];
	if (_case != "" && { count _this >= 4 }) then {
		if (_case != "settled") then { [_u, _case] call BCT_routeEdit; };
		private _point = (_u getVariable "BCT_routePair") select 0 select 2;
		private _same = [_u, _point] call BCT_routePlan && {
			((expectedDestination _u select 0) select [0, 2]) isEqualTo (_point select [0, 2])
		};
		_u setVariable ["BCT_boundary", [canSuspend, [_u,"move"] call bcombat_fnc_owner_holds,
			_same, count _this == 5]];
	};
	_this call BCT_originalLaunch
};
private _clear = ["steady","append","refresh","index","radius","reuse","shape","sibling","hopClear","openingClear","cross","near"];
private _edits = ["edit","replace","advance","type","delete","solo","isolated","acting","private","team","gain","hop","opening","fallback","far"];
private _results = [_edits + ["settled","hold"] + _clear] call BCT_routePanel;
bcombat_fnc_cover_launch = BCT_originalLaunch;
BCT_originalLaunch = nil;
{
	private _case = _x get "case";
	private _hop = _case in ["hop","opening","hopClear","openingClear"];
	[_x get "boundary", [false, false, _case != "settled", _hop], _case + " pending plan at actual first issue"] call BCT_assertEqual;
	[_x get "control", _case + " untouched twin follows mission"] call BCT_assertTrue;
	[_x get "obeyed", _case + " later plan and over 10 m progress"] call BCT_assertTrue;
	[_x get "roster", _case + " final commands and both formation parents match control"] call BCT_assertTrue;
	[_x get "clean", _case + " released task, reservation, claim, stance and overrides"] call BCT_assertTrue;
	if (_case in _clear) then {
		[_x get "first", ["walk","hop"] select _hop, _case + " uninterrupted launch"] call BCT_assertEqual;
		[_x get "scheduled", _case + " unscheduled first movement"] call BCT_assertFalse;
		[_x get "approach" > 4, _case + " made progress toward cover"] call BCT_assertTrue;
	} else {
		private _reason = switch (_case) do {
			case "settled": { "new order before launch" };
			case "hold": { "outside the waypoint area" };
			default { "waypoint alignment changed" };
		};
		[_x get "refusal", _reason, _case + " refusal reason"] call BCT_assertEqual;
		[_x get "started", _case + " no launch logged"] call BCT_assertFalse;
		[_x get "first", "none", _case + " no native movement or hop stride"] call BCT_assertEqual;
		[_x get "early", _case + " clean before reservation expiry"] call BCT_assertTrue;
		[_x get "replay", _case + " no hand-back after refusal"] call BCT_assertFalse;
	};
} forEach _results;
count _results
