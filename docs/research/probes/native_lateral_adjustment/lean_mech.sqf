// Native lateral adjustment mechanics. No opponents. Every lane is one soldier
// facing north from a settled neutral pose; events run on the simulation clock.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance];
bcombat_degradation_distance = -1;
NL_rows = [];
NL_lanes = [];
private _spec = [
	// geometry: settled poses
	["kR_hold","MIDDLE",[[0,"act","AdjustR"]]],
	["kL_hold","MIDDLE",[[0,"act","AdjustL"]]],
	["sR_hold","UP",[[0,"act","AdjustR"]]],
	["sL_hold","UP",[[0,"act","AdjustL"]]],
	["k_ctrl","MIDDLE",[]],
	["s_ctrl","UP",[]],
	// exits from a settled kneel-right lean
	["kR_back_AdjustL","MIDDLE",[[0,"act","AdjustR"],[2.5,"act","AdjustL"]]],
	["kR_back_PlayerCrouch","MIDDLE",[[0,"act","AdjustR"],[2.5,"act","PlayerCrouch"]]],
	["kR_back_moveNow","MIDDLE",[[0,"act","AdjustR"],[2.5,"movenow","AmovPknlMstpSrasWrflDnon"]]],
	["kR_back_moveQ","MIDDLE",[[0,"act","AdjustR"],[2.5,"moveq","AmovPknlMstpSrasWrflDnon"]]],
	["kR_back_switchExit","MIDDLE",[[0,"act","AdjustR"],[2.5,"switch","AadjPknlMstpSrasWrflDright_AmovPknlMstpSrasWrflDnon"]]],
	["kR_back_moveNowExit","MIDDLE",[[0,"act","AdjustR"],[2.5,"movenow","AadjPknlMstpSrasWrflDright_AmovPknlMstpSrasWrflDnon"]]],
	["kR_back_actQ","MIDDLE",[[0,"act","AdjustR"],[2.5,"actq","PlayerCrouch"]]],
	["kL_back_PlayerCrouch","MIDDLE",[[0,"act","AdjustL"],[2.5,"act","PlayerCrouch"]]],
	["sR_back_AdjustL","UP",[[0,"act","AdjustR"],[2.5,"act","AdjustL"]]],
	["sL_back_AdjustR","UP",[[0,"act","AdjustL"],[2.5,"act","AdjustR"]]],
	// queued round trip from a single moment
	["kR_queue_round","MIDDLE",[[0,"movenow","AadjPknlMstpSrasWrflDright"],[0,"moveq","AmovPknlMstpSrasWrflDnon"]]],
	["kR_actnow_then_moveq","MIDDLE",[[0,"act","AdjustR"],[0,"moveq","AmovPknlMstpSrasWrflDnon"]]],
	// idempotence and wrong-command hazards
	["k_PlayerCrouch_neutral","MIDDLE",[[0,"act","PlayerCrouch"]]],
	["kR_AdjustR_twice","MIDDLE",[[0,"act","AdjustR"],[2.5,"act","AdjustR"]]],
	// stance changes while leaning
	["kR_up_then_mid","MIDDLE",[[0,"act","AdjustR"],[2.5,"pos","UP"],[6,"pos","MIDDLE"]]],
	["kR_down_then_mid","MIDDLE",[[0,"act","AdjustR"],[2.5,"pos","DOWN"],[7,"pos","MIDDLE"]]],
	["kR_weak_up","MIDDLE",[[0,"act","AdjustR"],[2.5,"weak","UP"],[6,"weak","AUTO"]]],
	["kR_Stand_action","MIDDLE",[[0,"act","AdjustR"],[2.5,"act","Stand"]]],
	["kR_aware","MIDDLE",[[0,"act","AdjustR"],[2.5,"beh","AWARE"]]],
	// turning while leaning
	["kR_watch_right60","MIDDLE",[[0,"act","AdjustR"],[2.5,"watch",[52,30]]]],
	["kR_watch_left120","MIDDLE",[[0,"act","AdjustR"],[2.5,"watch",[-52,-30]]]],
	["k_watch_right60","MIDDLE",[[2.5,"watch",[52,30]]]],
	// orders during and after entry
	["kR_move_0.0","MIDDLE",[[0,"act","AdjustR"],[0,"domove",[0,15]]]],
	["kR_move_0.3","MIDDLE",[[0,"act","AdjustR"],[0.3,"domove",[0,15]]]],
	["kR_move_0.8","MIDDLE",[[0,"act","AdjustR"],[0.8,"domove",[0,15]]]],
	["kR_move_2.5","MIDDLE",[[0,"act","AdjustR"],[2.5,"domove",[0,15]]]],
	["kR_move_back_2.5","MIDDLE",[[0,"act","AdjustR"],[2.5,"domove",[0,-15]]]],
	["k_move_2.5","MIDDLE",[[2.5,"domove",[0,15]]]],
	["k_move_back_2.5","MIDDLE",[[2.5,"domove",[0,-15]]]],
	["sR_move_2.5","UP",[[0,"act","AdjustR"],[2.5,"domove",[0,15]]]],
	["s_move_2.5","UP",[[2.5,"domove",[0,15]]]],
	["kR_moveto_side_2.5","MIDDLE",[[0,"act","AdjustR"],[2.5,"moveto",[1.5,0]]]],
	["k_moveto_side_2.5","MIDDLE",[[2.5,"moveto",[1.5,0]]]]
];
private _men = [];
{
	_x params ["_id","_stance","_events"];
	private _i = _forEachIndex;
	private _base = [2200 + 40 * (_i mod 8), 2200 + 40 * floor (_i / 8), 0];
	private _u = [west,_base] call BCT_spawnUnit;
	[_u] call BCB_prepPassive;
	_u setPosATL _base;
	_u setDir 0;
	_u setUnitPos _stance;
	_men pushBack _u;
	NL_lanes pushBack [_id,_u,_events,createHashMap];
} forEach _spec;
{ [[_x,8] call BCT_waitUnitInit,"init"] call BCT_assertTrue } forEach _men;
sleep 7;
{
	_x params ["_id","_u"];
	_x pushBack (getPosASL _u);
	_x pushBack (getDir _u);
	NL_rows pushBack ["start",_id,animationState _u,getPosASL _u,getDir _u,unitPos _u];
} forEach NL_lanes;
NL_rel = {
	params ["_p","_o"];
	private _d = _p vectorDiff _o;
	[(_d select 0) toFixed 3, (_d select 1) toFixed 3, (_d select 2) toFixed 3] apply { parseNumber _x }
};
NL_tick = {
	private _t = time - NL_zero;
	if (_t > NL_window) exitWith {};
	{
		_x params ["_id","_u","_events","_s","_o","_dir"];
		{
			_x params ["_at","_kind","_arg"];
			private _key = str _forEachIndex;
			if (_t >= _at && { !(_key in _s) }) then {
				_s set [_key,_t];
				switch (_kind) do {
					case "act": { _u playActionNow _arg };
					case "actq": { _u playAction _arg };
					case "movenow": { _u playMoveNow _arg };
					case "moveq": { _u playMove _arg };
					case "switch": { _u switchMove _arg };
					case "pos": { _u setUnitPos _arg };
					case "weak": { _u setUnitPosWeak _arg };
					case "beh": { (group _u) setBehaviour _arg };
					case "watch": { _u doWatch (ASLToAGL (_o vectorAdd (_arg + [1.5]))) };
					case "domove": { _u doMove (ASLToAGL (_o vectorAdd (_arg + [0]))) };
					case "moveto": { _u moveTo (ASLToAGL (_o vectorAdd (_arg + [0]))) };
				};
				NL_rows pushBack ["event",_id,_t,_kind,_arg,animationState _u];
			};
		} forEach _events;
		private _last = _s getOrDefault ["last",-1];
		private _anim = animationState _u;
		if (_t - _last >= 0.05 || { _anim != (_s getOrDefault ["anim",""]) }) then {
			_s set ["last",_t];
			_s set ["anim",_anim];
			private _bones = ["pelvis","spine2","spine3","leftfoot","rightfoot"] apply {
				[_u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"]),_o] call NL_rel
			};
			private _sh = ["leftshoulder","rightshoulder"] apply {
				[_u modelToWorldWorld (_u selectionPosition [_x,"Memory"]),_o] call NL_rel
			};
			NL_rows pushBack ["s",_id,parseNumber (_t toFixed 3),_anim,[getPosASL _u,_o] call NL_rel,[eyePos _u,_o] call NL_rel,
				_bones,_sh,parseNumber ((getDir _u) toFixed 1),parseNumber ((vectorMagnitude velocity _u) toFixed 2),
				currentCommand _u,unitPos _u,moveToCompleted _u];
		};
	} forEach NL_lanes;
};
NL_window = 16;
isNil {
	NL_zero = time;
	NL_handle = addMissionEventHandler ["EachFrame",NL_tick];
};
waitUntil { time - NL_zero > NL_window };
removeMissionEventHandler ["EachFrame",NL_handle];
{ diag_log ("[nl] " + str _x) } forEach NL_rows;
diag_log format ["[nl] done rows=%1", count NL_rows];
[_men] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
