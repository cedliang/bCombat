// First native command or animated stride per task. An opening hop's
// handoff, later snap or repeated moveTo belongs to the same start.
BCB_launchIssue = {
	params ["_u","_method"];
	private _handle = (_u getVariable ["bcombat_task",[]]) param [0,scriptNull];
	if ((_u getVariable ["BCB_handle",scriptNull]) isEqualTo _handle) exitWith {};
	_u setVariable ["BCB_handle",_handle];
	private _prior = ([_u] call bcombat_fnc_cover_hold) param [2,[]];
	private _shared = ([_u,"routeGroup",false] call bcombat_fnc_cover_field) isEqualType grpNull;
	private _issues = _u getVariable ["BCB_issues",[]];
	_issues pushBack [_method,time,getPosATL _u,[_u] call bcombat_fnc_cover_target,_prior,_shared,count formationMembers _u];
	_u setVariable ["BCB_issues",_issues];
};

BCB_launchObserve = {
	call BCT_beginCoverLaunch;
	BCB_launchCollect = bcombat_fnc_cover_collect;
	bcombat_fnc_cover_collect = {
		private _actor = _this select 0;
		_actor setVariable ["BCB_searches",1 + (_actor getVariable ["BCB_searches",0])];
		_this call BCB_launchCollect
	};
	BCB_launchTravel = bcombat_fnc_cover_travel;
	bcombat_fnc_cover_travel = {
		private _via = _this call BCB_launchTravel;
		[_this select 0,_via] call BCB_launchIssue;
		_via
	};
	BCB_launchPlay = bcombat_fnc_hop_play;
	bcombat_fnc_hop_play = {
		[_this select 0,"hop"] call BCB_launchIssue;
		_this call BCB_launchPlay
	};
};

BCB_launchRestore = {
	bcombat_fnc_cover_collect = BCB_launchCollect;
	bcombat_fnc_cover_travel = BCB_launchTravel;
	bcombat_fnc_hop_play = BCB_launchPlay;
	BCB_launchCollect = nil;
	BCB_launchTravel = nil;
	BCB_launchPlay = nil;
	call BCT_endCoverLaunch;
};
