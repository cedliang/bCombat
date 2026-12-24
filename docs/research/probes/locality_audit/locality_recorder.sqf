// Runs on the server and on HC1. Reads the watched soldiers on every frame, keeps a row whenever something changed, and
// counts the frames in which a soldier's locality had changed but his Local event had not come yet.
BCT_laFeatures = ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM", "FIREWEAPON", "AUTOCOMBAT", "COVER", "SUPPRESSION", "ANIM"];
BCT_laKeys = ["bcombat_cover_pause", "bcombat_stop_ai_state", "bcombat_task_ai_state", "bcombat_lof_ai_state", "bcombat_hop_ai_state",
	"bcombat_owed_ai_state", "bcombat_owner", "bcombat_suppress_burst", "bcombat_lof_blocked"];
BCT_laState = {
	params ["_u"];
	[
		local _u,
		local group _u,
		getForcedSpeed _u,
		(BCT_laFeatures select { !(_u checkAIFeature _x) }) joinString "+",
		unitPos _u,
		currentCommand _u,
		combatBehaviour _u,
		unitCombatMode _u,
		!isNull assignedTarget _u,
		_u getVariable ["bcombat_stance", "-"],
		_u getVariable ["bcombat_stance_restore", "-"],
		(BCT_laKeys select { !isNil { _u getVariable _x } }) apply { _x select [8] },
		_u getVariable ["bcombat_debug_danger_state", "-"]
	]
};
// Starts watching: an array of [label, soldier].
BCT_laWatch = {
	params ["_lanes"];
	BCT_laLanes = _lanes;
	BCT_laLast = _lanes apply { [] };
	BCT_laRows = _lanes apply { [] };
	BCT_laShots = _lanes apply { 0 };
	BCT_laTold = _lanes apply { local (_x select 1) };
	BCT_laGap = [0, 0, 0, 0];
	{
		(_x select 1) setVariable ["BCT_laIndex", _forEachIndex];
		(_x select 1) addEventHandler ["Local", {
			params ["_u", "_now"];
			private _i = _u getVariable ["BCT_laIndex", -1];
			if (_i < 0 || { _i >= count BCT_laLanes }) exitWith {};
			BCT_laTold set [_i, _now];
			BCT_laGap set [2, (BCT_laGap select 2) + 1];
			if (_now isNotEqualTo local _u) then { BCT_laGap set [3, (BCT_laGap select 3) + 1]; };
			(BCT_laRows select _i) pushBack [serverTime, diag_frameNo, ["Local event", _now]];
		}];
		(_x select 1) addEventHandler ["FiredMan", {
			params ["_u"];
			private _i = _u getVariable ["BCT_laIndex", -1];
			if (_i < 0 || { !local _u } || { _i >= count BCT_laLanes }) exitWith {};
			private _n = (BCT_laShots select _i) + 1;
			BCT_laShots set [_i, _n];
			if (_n < 3 || { _n mod 5 == 0 }) then { (BCT_laRows select _i) pushBack [serverTime, diag_frameNo, ["Shot", _n]]; };
		}];
	} forEach _lanes;
	if (!isNil "BCT_laHandler") exitWith {};
	BCT_laHandler = addMissionEventHandler ["EachFrame", {
		{
			private _u = _x select 1;
			if (!isNull _u) then {
				private _state = [_u] call BCT_laState;
				if (_state isNotEqualTo (BCT_laLast select _forEachIndex)) then {
					BCT_laLast set [_forEachIndex, _state];
					(BCT_laRows select _forEachIndex) pushBack [serverTime, diag_frameNo, _state];
				};
				if (local _u isNotEqualTo (BCT_laTold select _forEachIndex)) then { BCT_laGap set [0, (BCT_laGap select 0) + 1]; };
			};
		} forEach BCT_laLanes;
	}];
	// The same check from a scheduled script, which runs at another point of the frame.
	[] spawn {
		while { true } do {
			isNil {
				{ if (!isNull (_x select 1) && { local (_x select 1) isNotEqualTo (BCT_laTold select _forEachIndex) }) then { BCT_laGap set [1, (BCT_laGap select 1) + 1]; }; } forEach BCT_laLanes;
			};
			sleep 0.001;
		};
	};
};
// Sends the rows to the server's log and forgets the soldiers.
BCT_laReport = {
	params ["_pass"];
	private _who = ["client", "server"] select isServer;
	{
		private _label = _x select 0;
		private _shots = BCT_laShots select _forEachIndex;
		{
			_x params ["_time", "_frame", "_state"];
			[format ["[BCOMBAT_TEST] INFO locality pass=%1 lane=%2 on=%3 t=%4 f=%5 %6", _pass, _label, _who, _time toFixed 2, _frame, _state]] remoteExec ["diag_log", 2];
		} forEach (BCT_laRows select _forEachIndex);
		if (_shots > 0) then { [format ["[BCOMBAT_TEST] INFO locality pass=%1 lane=%2 on=%3 shots=%4", _pass, _label, _who, _shots]] remoteExec ["diag_log", 2]; };
	} forEach BCT_laLanes;
	[format ["[BCOMBAT_TEST] INFO locality pass=%1 on=%2 gap: frames seen by EachFrame %3, by a scheduled script %4, Local events %5, of them disagreeing with local %6",
		_pass, _who, BCT_laGap select 0, BCT_laGap select 1, BCT_laGap select 2, BCT_laGap select 3]] remoteExec ["diag_log", 2];
	BCT_laLanes = [];
	BCT_laRows = [];
	BCT_laLast = [];
	BCT_laTold = [];
};
