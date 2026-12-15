// What does declining an actual cover choice cost? Compare soldiers on
// active routes, including those between strides, without forcing a choice.
params ["_scenario", "_cases"];
private _saved = [bcombat_degradation_distance, bcombat_allow_halt_cover, bcombat_allow_initiative,
	bcombat_allow_smoke_grenades, bcombat_cover_radius];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_smoke_grenades = false;
bcombat_cover_radius = [40,25];
call BCB_beginIsolationCheck;
private _people = [];
private _objects = [];
private _runs = [];
// In these groups two soldiers get separate incoming cues in one frame.
// Neither request is delayed. A third soldier stays on the route in oneOfTwo.
private _together = ["leaderFirst","partnerFirst","oneOfTwo"];
{
	private _case = _x;
	private _id = _forEachIndex;
	private _base = [980 + 3100 * (_id mod 3), 870 + 3100 * floor (_id / 3), 0];
	private _g = createGroup [west,true];
	private _team = [];
	private _size = if (_case in BCT_routeDuos) then { 2 } else { [3,1] select (_case == "solo") };
	{
		private _man = _g createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "NONE"];
		[_man, _id] call BCB_watchTrialUnit;
		[_man] call BCB_prepPassive;
		_man setDir 0;
		_man setUnitPos "UP";
		_team pushBack _man;
	} forEach ([[0,0,0], [5,-5,0], [-5,-5,0]] select [0, _size]);
	_g setBehaviour "AWARE";
	private _v = [east, _base vectorAdd [0,145,0]] call BCT_spawnUnit;
	[_v, _id] call BCB_watchTrialUnit;
	[_v] call BCB_prepUnarmed;
	_v disableAI "ALL";
	_v setDir 180;
	_people append (_team + [_v]);
	private _point = _base vectorAdd [0,320,0];
	private _west = _base vectorAdd [-220,65,0];
	private _u = leader _g;
	_u setVariable ["BCT_routePair", [[_u,_team,_point,_west]]];
	_runs pushBack [_u,_v,_team,_case,_point,_west,createHashMap];
} forEach _cases;
{ [[_x] call BCT_waitUnitInit, "shelter actor initialized"] call BCT_assertTrue; } forEach _people;
{
	_x params ["_u","_v","","_case","_point","_west"];
	_u reveal [_v,4];
	group _u addWaypoint [[_point,_west] select (_case in ["gain","offRoute"]),0];
	if (_case == "advance") then { group _u addWaypoint [_west,0]; };
} forEach _runs;
[[{ _runs findIf { !([_x select 0, waypointPosition [group (_x select 0),1]] call BCT_routePlan) } < 0 },
	6, 0.1] call BCT_waitUntil, "leaders planned the first objective"] call BCT_assertTrue;
{
	_x params ["_u","","_team","_case","_point"];
	[_u,_team,_point,_case] call BCT_routeSetup;
} forEach _runs;
sleep 4;
private _wall = {
	params ["_pos"];
	private _stone = createVehicle ["Land_Stone_8m_F", _pos, [], 0, "CAN_COLLIDE"];
	_stone setDir 0;
	_stone setPosATL _pos;
	_objects pushBack _stone;
};
{
	_x params ["_u","_v","_team","_case","_point","","_st"];
	[[_u, _point] call BCT_routePlan, _case + " planned point before pass"] call BCT_assertTrue;
	// At full pressure the moving search reaches 14 m. Keep the wall
	// inside that radius whether or not the soldier is between strides.
	if (_case in _together) then {
		[(getPosATL _u) vectorAdd [-12,0,0]] call _wall;
		[(getPosATL (_team select 1)) vectorAdd [12,0,0]] call _wall;
		(_team select 1) setVariable ["BCT_routePair", []];
		_st set ["partner",createHashMap];
	} else {
		[(getPosATL _u) vectorAdd [12,0,0]] call _wall;
	};
} forEach _runs;
private _pass = {
	params ["_man","_v","_state"];
	_state set ["open", [_man,_v] call BCB_isExposed];
	_man setVariable ["bcombat_suppression_level", 100];
	[_man,_v] call BCB_closePass;
	private _note = _man getVariable ["bcombat_cover_decision",[]];
	[_note param [0,-1], time, "pass reached decision"] call BCT_assertEqual;
	private _choice = _note param [1,""];
	_state set ["choice", [_choice,"none"] select (_choice == "")];
	_state set ["admitted", ([_man] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover"];
};
call BCT_routeObserve;
private _start = time;
isNil {
	_start = time;
	{
		_x params ["_u","_v","_team","_case","_point","","_st"];
		_st set ["speed", vectorMagnitude velocity _u];
		_st set ["before", count formationMembers _u >= 2];
		_u setVariable ["BCT_launchCase", ["ordinary",_case,BCT_routeEdit]];
		if (_case in ["partnerFirst","oneOfTwo"]) then { [_team select 1,_v,_st get "partner"] call _pass; };
		[_u,_v,_st] call _pass;
		if (_case == "leaderFirst") then { [_team select 1,_v,_st get "partner"] call _pass; };
		if !(_st get "admitted") then {
			_u setVariable ["BCT_launchCase",nil];
			[_u,_case] call BCT_routeEdit;
		};
	} forEach _runs;
};
private _prev = _start;
private _screen = {
	params ["_man","_v","_state"];
	if ([_man,_v] call BCB_isExposed) exitWith { _state deleteAt "since"; };
	_state set ["screenTime", (_state getOrDefault ["screenTime",0]) + (time - _prev)];
	private _since = _state getOrDefault ["since", time, true];
	if (time - _since >= 1) then { _state set ["shelter", true]; };
};
waitUntil {
	sleep 0.1;
	_people call BCB_sampleTrialTargets;
	private _elapsed = time - _start;
	{
		_x params ["_u","_v","_team","_case","","","_st"];
		if (_elapsed < 12) then {
			[_u,_v,_st] call _screen;
			if (_case in _together) then { [_team select 1,_v,_st get "partner"] call _screen; };
		};
		if (_elapsed >= 26 && { !("from" in _st) }) then {
			_st set ["from", getPosATL _u];
			if (_case in _together) then { _st set ["partnerFrom", getPosATL (_team select 1)]; };
			private _turn = (_x select 5) vectorAdd [-160,0,0];
			_st set ["turn", _turn];
			private _g = group _u;
			[_g,currentWaypoint _g] setWaypointPosition [_turn,0];
		};
	} forEach _runs;
	_prev = time;
	_elapsed >= 40
};
call BCT_routeRestore;
{
	_x params ["_u","_v","_team","_case","_point","","_st"];
	private _keep = _case in BCT_routeKeepsPoint;
	private _d = (getPosATL _u) vectorDiff (_st get "from");
	private _gain = [-(_d select 0), _d select 1] select _keep;
	private _ok = _gain > 10 && { [_u, [_st get "turn",_point] select _keep] call BCT_routePlan };
	private _method = (_u getVariable ["BCT_routeIssue",[]]) param [0,"none"];
	private _event = ([_u,"abandoned"] call BCT_ownerLastEntry) param [5,""];
	private _edit = (_u getVariable ["BCT_launchSeen",[]]) param [0,false];
	private _residue = ["bcombat_task","bcombat_hop","bcombat_stance","bcombat_task_ai_state","bcombat_hop_ai_state"] select {
		!isNil { _u getVariable _x }
	};
	private _suppressed = [_u] call bcombat_fnc_suppression_is_active;
	private _free = !([_u,"move"] call bcombat_fnc_owner_holds) && { !([_u] call bcombat_fnc_cover_moving) }
		&& { (_residue - ["bcombat_stance"]) isEqualTo [] } && { getForcedSpeed _u == -1 }
		&& { (group _u getVariable ["bcombat_cover_blacklist",[]]) isEqualTo [] };
	diag_log format ["[BCOMBAT_TEST] INFO shelter %1 final roster %2 decisions %3 remaining %4",_case,[_team] call BCT_routeRoster,
		[_u] call BCT_ownerEntries,[_residue,[_u,"move"] call bcombat_fnc_owner_holds,getForcedSpeed _u,group _u getVariable ["bcombat_cover_blacklist",[]]]];
	// Suppression can still own posture at +40. Only after observation,
	// exercise its normal release separately from cover's travel cleanup.
	if (_suppressed) then { [_u] call bcombat_fnc_suppression_end; };
	private _metrics = [
		["case",_case], ["speed",_st get "speed"], ["open",parseNumber (_st get "open")],
		["choice",_st get "choice"], ["admitted",parseNumber (_st get "admitted")], ["probe",parseNumber _edit],
		["started",parseNumber (([_u,"moving"] call BCT_ownerEntries) isNotEqualTo [])],
		["first",_method], ["alignment",parseNumber (_event == "waypoint alignment changed")],
		["shelter",parseNumber (_st getOrDefault ["shelter",false])], ["screenTime",_st getOrDefault ["screenTime",0]],
		["obeyed",parseNumber _ok], ["gain",_gain], ["travelFree",parseNumber _free],
		["suppression",parseNumber _suppressed], ["stanceTag",parseNumber ("bcombat_stance" in _residue)],
		["afterRelease",parseNumber ([_u] call BCT_routeClean)]
	];
	if (_scenario == "return_shelter") then {
		_metrics pushBack ["returnChanged", parseNumber (_event == "waypoint return changed")];
		_metrics pushBack ["attachedBefore", parseNumber (_st get "before")];
		_metrics pushBack ["attachedAfter", if (_edit) then { parseNumber (_u getVariable "BCT_attachedAfter") } else { "na" }];
		_metrics pushBack ["membersAtIssue", (_u getVariable ["BCT_routeIssue",[]]) param [6,"na"]];
		private _partner = [["partnerOpen","na"],["partnerAdmitted","na"],["partnerFirstMove","na"],
			["partnerShelter","na"],["partnerGain","na"],["partnerFree","na"]];
		if (_case in _together) then {
			private _p = _team select 1;
			private _ps = _st get "partner";
			private _dx = (_st get "partnerFrom" select 0) - (getPosATL _p select 0);
			if ([_p] call bcombat_fnc_suppression_is_active) then { [_p] call bcombat_fnc_suppression_end; };
			_partner = [
				["partnerOpen",parseNumber (_ps get "open")], ["partnerAdmitted",parseNumber (_ps get "admitted")],
				["partnerFirstMove",(_p getVariable ["BCT_routeIssue",[]]) param [0,"none"]],
				["partnerShelter",parseNumber (_ps getOrDefault ["shelter",false])],
				["partnerGain",_dx], ["partnerFree",parseNumber ([_p] call BCT_routeClean)]
			];
		};
		_metrics append _partner;
	};
	[_scenario, _forEachIndex, _metrics] call BCB_emit;
	[_u] call bcombat_fnc_task_clear;
} forEach _runs;
[_scenario] call BCB_endIsolationCheck;
[_people + _objects] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_smoke_grenades = _saved select 3;
bcombat_cover_radius = _saved select 4;
