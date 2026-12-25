// Stop the follower inside the real scheduled probe. Neither actor has
// issued a move. The leader may yield only to this already accepted handle.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance, bcombat_debug_enable, bcombat_allow_halt_cover];
// Once with the rule that a follower walks first when his leader goes too, and once with the prototype that lets him run
// (dev feature Body, bcombat_cover_behind_leader). Everything else has to hold for both.
private _devSaved = [bcombat_dev_body, bcombat_cover_behind_leader];
{
private _runs = _x;
bcombat_dev_body = _runs;
bcombat_cover_behind_leader = _runs;
bcombat_degradation_distance = -1;
bcombat_debug_enable = true;
bcombat_allow_halt_cover = false;
private _cases = [];
private _people = [];
{
	private _base = [1000 + _forEachIndex * 350, 4390 + ([0, 1200] select _runs), 0];
	private _north = _base vectorAdd [0,300,0];
	private _u = [west, _base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	(group _u) setBehaviour "AWARE";
	{ _x setDir 0; _x setUnitPos "UP"; } forEach [_u,_p];
	_people append [_u,_p];
	_cases pushBack [_u,_p,_x,_north];
} forEach ["brief","over","change","stop","lock","abort","solo"];
{ [[_x] call BCT_waitUnitInit, "pending cover actor"] call BCT_assertTrue; } forEach _people;
{ group (_x select 0) addWaypoint [_x select 3,0]; } forEach _cases;
[[{
	_cases findIf {
		_x params ["_u","_p","","_north"];
		!([_u,_north] call BCT_routePlan) || { formLeader _p != _u } || { formationLeader _p != _u }
	} < 0
},6] call BCT_waitUntil, "pairs on active routes"] call BCT_assertTrue;
sleep 2;

private _intervene = {
	params ["_p","_case","_plan"];
	private _u = leader _p;
	private _until = time + 1;
	waitUntil { ([_u,"waiting"] call BCT_ownerEntries) isNotEqualTo [] || { time >= _until } };
	_p setVariable ["BCT_probe",[_plan get "why", time]];
	[!([_u,"move"] call bcombat_fnc_owner_holds), _case + " no claim while waiting"] call BCT_assertTrue;
	switch (_case) do {
		case "over": { sleep 0.85; };
		case "change": {
			private _from = getPosATL _u;
			private _west = _from vectorAdd [-90,0,0];
			_u setVariable ["BCT_west", [_from,_west,time]];
			_u doMove _west;
		};
		case "stop": { doStop _u; };
		case "lock": { _u disableAI "PATH"; };
		case "abort": { [_u] call bcombat_fnc_task_clear; };
		default { sleep 0.05; };
	};
	_p setVariable ["BCT_resumed",time];
};
call BCB_launchObserve;
isNil {
	{
		_x params ["_u","_p","_case"];
		[[_u,"ordinary","control",{},true] call BCT_submitCoverLaunch,_case + " leader admitted"] call BCT_assertTrue;
		if (_case != "solo") then {
			private _s = [_p,objNull,false,"request",-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
			private _dest = (getPosATL _p) vectorAdd [0,8,0];
			_p setVariable ["BCT_launchCase",["ordinary",_case,_intervene]];
			[[_s,[_dest,objNull,0,createHashMap]] call bcombat_fnc_cover_dispatch,"move",_case + " follower admitted"] call BCT_assertEqual;
		};
	} forEach _cases;
};
sleep 2;
call BCB_launchRestore;
{
	_x params ["_u","_p","_case"];
	private _wait = [_u,"waiting"] call BCT_ownerEntries;
	private _issued = _u getVariable ["BCB_issues",[]];
	private _other = _p getVariable ["BCB_issues",[]];
	private _solo = _case == "solo";
	[count _wait, [1,0] select _solo, _case + " waits only for pending work"] call BCT_assertEqual;
	if (!_solo) then {
		[!isNil { _p getVariable "BCT_resumed" }, _case + " scheduled intervention ran"] call BCT_assertTrue;
	};
	if (_case in ["brief","over","solo"]) then {
		[count _issued,1,_case + " one actual leader start"] call BCT_assertEqual;
		[_u getVariable ["bcombat_move_to_cover_checktime",-1], (_u getVariable "BCT_admittedAt") + 10,
			_case + " deadline belongs to original admission"] call BCT_assertEqual;
		if (_solo) then { [_other,[], "no follower action created"] call BCT_assertEqual; };
		if (_issued isNotEqualTo [] && { !_solo && { _wait isNotEqualTo [] } }) then {
			private _at = _issued select 0 select 1;
			private _delay = _at - (_wait select 0 select 0);
			if (_case == "brief") then {
				[count _other,1,"brief follower also started"] call BCT_assertEqual;
				[(_p getVariable ["BCT_probe",["no probe"]]) select 0,"","follower had a viable direct hop"] call BCT_assertEqual;
				if (_other isNotEqualTo []) then {
					[_other select 0 select 0,["doMove","hop"] select _runs,"follower's first leg during concurrent departure"] call BCT_assertEqual;
					[(_other select 0 select 1) <= _at, "pending follower goes first"] call BCT_assertTrue;
				};
				[_issued select 0 select 5,"departed partner still gives a shared return"] call BCT_assertTrue;
			} else {
				[_delay >= 0.24 && { _at < (_p getVariable ["BCT_resumed",-1]) }, "leader bound expires before the delayed follower"] call BCT_assertTrue;
			};
		};
	} else {
		[_issued,[], _case + " no leader issue on interruption"] call BCT_assertEqual;
		[isNil { _u getVariable "bcombat_move_to_cover_checktime" }, _case + " no commitment"] call BCT_assertTrue;
		[[_u,"move"] call bcombat_fnc_owner_holds,_case + " no claim"] call BCT_assertFalse;
		[[_u] call bcombat_fnc_cover_moving,_case + " no pending cover"] call BCT_assertFalse;
		[((group _u) getVariable ["bcombat_cover_blacklist",[]]) findIf { (_x select 2) == _u },-1,
			_case + " released reservation"] call BCT_assertEqual;
		switch (_case) do {
			case "stop": { [currentCommand _u,"STOP","preserve new STOP"] call BCT_assertEqual; };
			case "lock": { [_u checkAIFeature "PATH","preserve new lock"] call BCT_assertFalse; };
			case "change": {
				private _west = _u getVariable ["BCT_west",[]];
				[_west isNotEqualTo [],"replacement issued during the wait"] call BCT_assertTrue;
				if (_west isNotEqualTo []) then {
					[[_u,_west select 1] call BCT_routePlan,"west order planned by two seconds"] call BCT_assertTrue;
					diag_log format ["[BCOMBAT_TEST] INFO paired order %1 at %2 s, origin %3 now %4 plan %5 crossed %6",
						clientOwner, time - (_west select 2), _west select 0, getPosATL _u, expectedDestination _u, (getPosATL _u select 0) < 1699];
				};
			};
		};
	};
} forEach _cases;
// A planned westward replacement still has to turn a northbound actor.
// Measure actual travel from the intervention, including on the HC.
private _actor = (_cases select 2) select 0;
private _west = _actor getVariable ["BCT_west",[]];
if (_west isNotEqualTo []) then {
	_west params ["_from","_goal","_issuedAt"];
	private _progress = [{
		(_from distance2D _goal) - (_actor distance2D _goal) > 10 && { [_actor,_goal] call BCT_routePlan }
	}, 10, 0.05] call BCT_waitUntil;
	[_progress,"actual westward travel over 10 m on replacement order"] call BCT_assertTrue;
	[(getPosATL _actor select 0) < 1699,"actual mission Move west"] call BCT_assertTrue;
	diag_log format ["[BCOMBAT_TEST] INFO paired progress %1 after %2 s, gain %3 m, command %4 plan %5",
		clientOwner,time - _issuedAt,(_from distance2D _goal) - (_actor distance2D _goal),currentCommand _actor,expectedDestination _actor];
};
{ [_x] call bcombat_fnc_task_clear; } forEach _people;
[_people] call BCT_cleanup;
} forEach [false, true];
bcombat_dev_body = _devSaved select 0;
bcombat_cover_behind_leader = _devSaved select 1;
bcombat_degradation_distance = _saved select 0;
bcombat_debug_enable = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
