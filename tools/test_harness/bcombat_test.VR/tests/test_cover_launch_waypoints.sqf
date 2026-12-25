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
		if !(_case in BCT_routeSettled) then { [_u, _case] call BCT_routeEdit; };
		private _point = (_u getVariable "BCT_routePair") select 0 select 2;
		private _same = [_u, _point] call BCT_routePlan && {
			((expectedDestination _u select 0) select [0, 2]) isEqualTo (_point select [0, 2])
		} && { _u == formLeader _u && { _u == formationLeader _u } };
		if (_case in BCT_routeSettled && { _case != "settled" }) then {
			private _g = group _u;
			[waypointPosition [_g,currentWaypoint _g] distance2D _point < 0.1, _case != "offRoute", _case + " waypoint match"] call BCT_assertEqual;
			[_u getVariable "BCT_attachedBefore", !(_case in ["join","pointJoin"]), _case + " initially has followers"] call BCT_assertEqual;
			[count formationMembers _u >= 2, _case in ["join","pointJoin","sibling"], _case + " now has followers"] call BCT_assertEqual;
			if (_case == "sibling") then {
				private _team = (_u getVariable "BCT_routePair") select 0 select 1;
				[count formationMembers _u, 2, "one follower still attached"] call BCT_assertEqual;
				[currentCommand (_team select 2), "STOP", "other follower stopped"] call BCT_assertEqual;
			};
		};
		_u setVariable ["BCT_boundary", [canSuspend, [_u,"move"] call bcombat_fnc_owner_holds,
			_same, count _this == 5]];
	};
	_this call BCT_originalLaunch
};
private _clear = ["steady","append","refresh","index","radius","reuse","shape","sibling","hopClear","openingClear","routeClear","cross","near","offRoute"];
private _edits = ["edit","replace","advance","type","delete","solo","isolated","acting","private","team","gain","hop","opening","route","fallback","far"];
private _departures = ["split","pointSplit","join","pointJoin","sameMove","duoCover"];
_clear append _departures;
private _results = [_edits + ["settled","hold"] + _clear] call BCT_routePanel;
bcombat_fnc_cover_launch = BCT_originalLaunch;
BCT_originalLaunch = nil;
{
	private _case = _x get "case";
	// In "cross" the cover lies beside his way, so a hop takes him over in his run.
	private _hop = _case in ["hop","opening","route","hopClear","openingClear","routeClear","cross"];
	[_x get "boundary", [false, false, _case != "settled", _hop], _case + " pending plan at actual first issue"] call BCT_assertEqual;
	[_x get "control", _case + " untouched twin follows mission"] call BCT_assertTrue;
	// These three private points coincide with the editable MOVE. In
	// sameMove the actor even received the order during admission.
	private _lostPoint = _case in ["pointSplit","pointJoin","sameMove"];
	[_x get "obeyed", !_lostPoint, _case + " original mission duty after detour"] call BCT_assertEqual;
	if (_case in _departures) then {
		[_x get "handback", "doFollow self", _case + " returned to editable route"] call BCT_assertEqual;
		[_x get "turned", _case + " edited plan and over 10 m progress"] call BCT_assertTrue;
	};
	if (_case in ["pointJoin","sameMove"]) then {
		// The untouched actors keep the personal order. The other
		// members can therefore follow different formation leaders.
		private _joined = [["MOVE",0,0],["MOVE",0,0],["MOVE",0,0]];
		private _split = [["MOVE",0,0],["MOVE",1,1],["MOVE",1,1]];
		[_x get "rosters", [[_split,_joined],[_joined,_split]] select (_case == "sameMove"),
			_case + " final commands and both formation parents on each side"] call BCT_assertEqual;
	} else {
		[_x get "roster", _case + " final commands and both formation parents match control"] call BCT_assertTrue;
	};
	[_x get "clean", _case + " released task, reservation, claim, stance and overrides"] call BCT_assertTrue;
	[(_x get "forwardHop") > 1, _hop && { _case in _clear }, _case + " forward progress during the actual hop"] call BCT_assertEqual;
	if (_case in ["hopClear","openingClear","routeClear","cross"]) then {
		diag_log format ["[BCOMBAT_TEST] INFO cover stride %1 %2 first %3 active %4 m, total approach %5 m",
			clientOwner, _case, _x get "first", _x get "forwardHop", _x get "approach"];
	};
	if (_case in _clear) then {
		[_x get "first", ["walk","hop"] select _hop, _case + " uninterrupted launch"] call BCT_assertEqual;
		[_x get "scheduled", _case + " unscheduled first movement"] call BCT_assertFalse;
		[_x get "approach" > 4, _case + " made progress toward cover"] call BCT_assertTrue;
	} else {
		private _reason = switch (true) do {
			case (_case == "settled"): { "new order before launch" };
			case (_case == "hold"): { "outside the waypoint area" };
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
