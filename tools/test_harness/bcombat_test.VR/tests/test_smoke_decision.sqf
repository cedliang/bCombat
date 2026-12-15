// One real bullet opener. Compare the same actor, order and sight with a wall, no
// wall and a deferred search, then interpose changes between ranking and admission.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_cover,bcombat_allow_smoke_grenades,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_cover = true;
bcombat_allow_smoke_grenades = true;
private _base = [4650,2910,0];
private _u = [west,_base] call BCT_spawnUnit;
private _v = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
[_u] call BCB_prepPassive;
[_v] call BCB_prepUnarmed;
_v disableAI "ALL";
_u setDir 0;
_u setUnitPos "UP";
_u addMagazine "SmokeShell";
_u selectThrowable "SmokeShell";
private _wall = createVehicle ["Land_Stone_8m_F",_base vectorAdd [22,0,0],[],0,"CAN_COLLIDE"];
_wall setDir 0;
[[_u] call BCT_waitUnitInit,"decision fixture ready"] call BCT_assertTrue;
_u reveal [_v,4];
sleep 4;
private _fallbackAt = -1;
private _setFn = bcombat_fnc_task_set;
private _chooseFn = bcombat_fnc_cover_choose;
private _calls = 0;
private _fireFn = bcombat_fnc_react_return_fire;
private _reset = {
	[_u] call bcombat_fnc_task_clear;
	_u setVariable ["bcombat_suppression_level",100];
	_u setVariable ["bcombat_move_to_cover_checktime",-99];
	_u setVariable ["bcombat_smoke_grenades_checktime",-99];
	_u setVariable ["bcombat_evasive_cover",nil];
	_calls = 0;
};
private _pass = {
	[_u,_v] call BCB_closePass;
	_u getVariable ["bcombat_cover_decision",[]]
};
private _task = { [_u] call bcombat_fnc_task_get_name };
isNil {
	bcombat_debug_enable = true;
	bcombat_fnc_react_return_fire = { _calls = _calls + 1; false };
	call _reset;
	private _note = call _pass;
	[_note select 1,"cover",format ["take protection %1",_note]] call BCT_assertEqual;
	[call _task,"bcombat_fnc_task_move_to_cover","no override"] call BCT_assertEqual;
	[_u getVariable "bcombat_smoke_grenades_checktime",-99,"bounded proposal skipped"] call BCT_assertEqual;
	[_calls,0,"no fire after admission"] call BCT_assertEqual;
	call _reset;
	bcombat_fnc_task_set = { false };
	call _pass;
	[call _task,"","rejected move yields"] call BCT_assertEqual;
	[_calls,0,"no fire after move refusal"] call BCT_assertEqual;
	[_u getVariable "bcombat_move_to_cover_checktime",time,"collection but no long cooldown"] call BCT_assertEqual;
	[(group _u) getVariable ["bcombat_cover_blacklist",[]],[],"no reservation on refusal"] call BCT_assertEqual;
	bcombat_fnc_task_set = _setFn;
	_wall setPosATL [320,320,0];
	_note = call _pass;
	[call _task,"","deferred search cannot cause smoke"] call BCT_assertEqual;
	[_calls,1,"deferral permits fire"] call BCT_assertEqual;
	[(_note select 5) select 3,"throttled","fresh deferral note"] call BCT_assertEqual;
	call _reset;
	// On the flat VR surface, no reverse-slope sample can qualify. Neither
	// standing clearance nor evaluation of an empty shortlist is necessary.
	private _clear = bcombat_fnc_cover_pos_clear;
	private _evaluate = bcombat_fnc_cover_evaluate;
	private _checks = 0;
	bcombat_fnc_cover_pos_clear = { _checks = _checks + 1; _this call _clear };
	bcombat_fnc_cover_evaluate = { _checks = _checks + 1; _this call _evaluate };
	_note = call _pass;
	bcombat_fnc_cover_pos_clear = _clear;
	bcombat_fnc_cover_evaluate = _evaluate;
	[_checks,0,"no clearance or ranking of nonexistent shelter"] call BCT_assertEqual;
	[(_note select 5) select 4,[0,0],"empty search measured no routes or stances"] call BCT_assertEqual;
	[_note select 1,"smoke",format ["open response %1",_note]] call BCT_assertEqual;
	[call _task,"bcombat_fnc_task_throw","one admitted response"] call BCT_assertEqual;
	[_calls,0,"smoke excludes fire"] call BCT_assertEqual;
	[_u getVariable "bcombat_move_to_cover_checktime",time,"ordinary collection charged"] call BCT_assertEqual;
	[isNil { _u getVariable "bcombat_smoke_grenade_time" },"no action clock on admission"] call BCT_assertTrue;
	call _reset;
	bcombat_allow_cover = false;
	call _pass;
	[call _task,"bcombat_fnc_task_throw","independent smoke setting"] call BCT_assertEqual;
	[_u getVariable "bcombat_move_to_cover_checktime",-99,"no cover budget spent"] call BCT_assertEqual;
	call _reset;
	bcombat_allow_cover = true;
	_u disableAI "COVER";
	call _pass;
	[call _task,"bcombat_fnc_task_throw","COVER lock permits independent smoke"] call BCT_assertEqual;
	_u enableAI "COVER";
	call _reset;
	{
		_u disableAI _x;
		call _pass;
		[call _task,"bcombat_fnc_task_throw","static smoke under " + _x] call BCT_assertEqual;
		_u enableAI _x;
		call _reset;
	} forEach ["PATH","MOVE"];
	// Replay one marginal detour. Only its measured shelter changes, then a
	// group member takes the slot between ranking and admission.
	private _poolFn = bcombat_fnc_cover_pool;
	private _pathFn = bcombat_fnc_cover_path_term;
	private _situationFn = bcombat_fnc_cover_situation;
	private _mayFire = bcombat_fnc_may_open_fire;
	private _collections = 0;
	private _refund = 0;
	private _crossing = false;
	bcombat_fnc_may_open_fire = { true };
	bcombat_fnc_cover_situation = {
		private _snapshot = _this call _situationFn;
		if (_crossing) then { _snapshot set ["heading",(_snapshot get "base") vectorAdd [100,0,0]]; };
		{ _snapshot set _x; } forEach [["drive",2/3],["pressure",1/3],["bold",1],["alert",50],["pressAt",-99]];
		_snapshot
	};
	bcombat_fnc_cover_pool = {
		_collections = _collections + 1;
		private _snapshot = _this select 0;
		private _parts = [];
		private _origin = _snapshot get "base";
		private _end = _origin vectorAdd [25,0,0];
		private _score = [_origin,_end,[],false,"hard","low",false,0,true,[],_parts] call bcombat_fnc_cover_score;
		private _meta = createHashMapFromArray [["parts",_parts],["class","hard"],["height","low"]];
		[_origin,_snapshot get "anchor",40,[],[[_score,[ASLToAGL _end,objNull,0,_meta]]]]
	};
	bcombat_fnc_cover_path_term = { [_refund,25-_refund/bcombat_cover_path_shelter] };
	call _reset;
	_note = call _pass;
	[_note select 1,"smoke",format ["open detour loses %1",_note]] call BCT_assertEqual;
	private _scoreOf = { ((_this select 5) select 9) select 3 };
	private _smokeScore = _note call _scoreOf;
	[_smokeScore,4.217,0.01,"unrounded screen score"] call BCT_assertNear;
	call _reset;
	_crossing = true;
	_note = call _pass;
	[_note select 1,"cover","lateral objective reverses the open choice during a pause"] call BCT_assertEqual;
	_crossing = false;
	call _reset;
	_refund = 5;
	_note = call _pass;
	[_note select 1,"cover","same detour with shelter wins"] call BCT_assertEqual;
	[_note call _scoreOf,_smokeScore,"no route credit for smoke"] call BCT_assertEqual;
	call _reset;
	// Three of six sheltered samples now beat even the smoke ceiling.
	_refund = 7.5;
	_note = call _pass;
	[_note select 1,"cover","half-sheltered detour wins"] call BCT_assertEqual;
	[(_note select 5) select 9,["bounded"],"do not probe a dominated screen"] call BCT_assertEqual;
	[_u getVariable "bcombat_smoke_grenades_checktime",-99,"no cost for unmeasured smoke"] call BCT_assertEqual;
	call _reset;
	_refund = 0;
	bcombat_fnc_cover_choose = {
		private _decision = _this call _chooseFn;
		(group _u) setVariable ["bcombat_smoke_grenade_time",time];
		[group _u, ((_decision select 2) select 2) select 0, 5] call bcombat_fnc_cover_blacklist_add;
		_decision
	};
	_note = call _pass;
	[_note select 1,"smoke","first choice before double loss"] call BCT_assertEqual;
	[call _task,"","lost fallback destination must yield"] call BCT_assertEqual;
	[_calls,0,"no third choice"] call BCT_assertEqual;
	[_collections,5,"lost fallback does not search again"] call BCT_assertEqual;
	[_u getVariable "bcombat_move_to_cover_checktime",time,"no movement commitment after lost fallback"] call BCT_assertEqual;
	(group _u) setVariable ["bcombat_cover_blacklist",nil];
	(group _u) setVariable ["bcombat_smoke_grenade_time",nil];
	call _reset;
	bcombat_fnc_cover_choose = {
		private _decision = _this call _chooseFn;
		(group _u) setVariable ["bcombat_smoke_grenade_time",time];
		_decision
	};
	_note = call _pass;
	[_note select 1,"smoke","preferred action before losing slot"] call BCT_assertEqual;
	[call _task,"bcombat_fnc_task_move_to_cover","stored second choice admitted"] call BCT_assertEqual;
	[_collections,6,"one collection per decision"] call BCT_assertEqual;
	[_u getVariable "bcombat_move_to_cover_checktime",time,"only the probe charged before fallback issue"] call BCT_assertEqual;
	(group _u) setVariable ["bcombat_smoke_grenade_time",nil];
	_fallbackAt = time;
	bcombat_fnc_cover_pool = _poolFn;
	bcombat_fnc_cover_path_term = _pathFn;
	bcombat_fnc_cover_situation = _situationFn;
	bcombat_fnc_may_open_fire = _mayFire;
	bcombat_fnc_cover_choose = _chooseFn;
	bcombat_fnc_react_return_fire = _fireFn;
};
[[{ ([_u] call bcombat_fnc_cover_issued_move) isNotEqualTo [] || { [_u] call bcombat_fnc_hop_active } }, 4, 0.03] call BCT_waitUntil,
	"stored fallback started"] call BCT_assertTrue;
[_u getVariable "bcombat_move_to_cover_checktime",_fallbackAt + 10,"original fallback deadline at first issue"] call BCT_assertEqual;
isNil {
	bcombat_fnc_react_return_fire = { _calls = _calls + 1; false };
	call _reset;
	private _note = [];
	private _interpose = "slot";
	bcombat_fnc_cover_choose = {
		private _decision = _this call _chooseFn;
		switch (_interpose) do {
			case "slot": { (group _u) setVariable ["bcombat_smoke_grenade_time",time]; };
			case "inventory": { _u removeMagazines ((((_decision select 0) select 2) select 1) select 0); };
			case "order": { _u doMove (_base vectorAdd [-50,0,0]); };
			case "registry": { bcombat_fnc_task_set = { false }; };
		};
		_decision
	};
	_note = call _pass;
	[_note select 1,"smoke","selection remains visible"] call BCT_assertEqual;
	[(_note select 5) select 10,"fallback cooldown","only smoke lost"] call BCT_assertEqual;
	[_calls,1,"stored Press permits fire"] call BCT_assertEqual;
	[isNil { _u getVariable "bcombat_cover_press_at" },"empty search earns no commitment"] call BCT_assertTrue;
	(group _u) setVariable ["bcombat_smoke_grenade_time",nil];
	call _reset;
	_interpose = "inventory";
	_note = call _pass;
	[(_note select 5) select 10,"fallback inventory","loss of the selected pair must not substitute another"] call BCT_assertEqual;
	[call _task,"","no throw on inventory loss"] call BCT_assertEqual;
	[_calls,1,"stored Press still permits fire"] call BCT_assertEqual;
	_u addMagazine "SmokeShell";
	{
		call _reset;
		_interpose = _x;
		_note = call _pass;
		bcombat_fnc_task_set = _setFn;
		[call _task,"","no task after "+_x] call BCT_assertEqual;
		[_calls,0,"no extra fire after "+_x] call BCT_assertEqual;
		[(_note select 5) select 10,["registry","stale"] select (_x=="order"),"admission diagnostic"] call BCT_assertEqual;
	} forEach ["registry","order"];
	bcombat_fnc_cover_choose = _chooseFn;
	bcombat_fnc_react_return_fire = _fireFn;
	bcombat_debug_enable = _saved select 3;
};
bcombat_degradation_distance = _saved select 0;
bcombat_allow_cover = _saved select 1;
bcombat_allow_smoke_grenades = _saved select 2;
[[_u,_v,_wall]] call BCT_cleanup;
