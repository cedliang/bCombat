// Walk-then-lean execution test at the end of a concrete wall. bCombat is
// switched off for every soldier (allowed sides = civilian) so only the
// scripted primitives act: doStop + moveTo (as the edge walk issues it) to a
// neutral-window or lean-window target, then a native lean entered by
// playMoveNow of the entry transition once the walker stands in neutral kneel.
// Targets use the known wall geometry; this tests execution, not choice.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
call BCB_beginIsolationCheck;
WL_rows = [];
private _lanesDef = missionNamespace getVariable ["WL_lanes", [
	[[1.39,-2.48],"walkN","right"], [[1.39,-2.48],"walkL","right"],
	[[1.75,-2.40],"walkN","right"], [[1.75,-2.40],"walkL","right"],
	[[1.81,-2.77],"walkN","right"], [[1.81,-2.77],"walkL","right"],
	[[-1.41,-2.49],"walkN","left"], [[-1.41,-2.49],"walkL","left"],
	[[1.39,-2.48],"stay","right"]
]];
private _xN = missionNamespace getVariable ["WL_xN", 2.685];
private _xL = missionNamespace getVariable ["WL_xL", 2.35];
private _xNl = missionNamespace getVariable ["WL_xNl", -2.95];
private _xLl = missionNamespace getVariable ["WL_xLl", -2.33];
WL_body = {
	params ["_u","_e","_wall"];
	private _from = eyePos _e;
	(["pelvis","spine2","spine3"] apply {
		private _at = _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"]);
		_wall in ((lineIntersectsSurfaces [_from,_at,_u,_e,true,1,"FIRE","GEOM"]) param [0,[]])
	}) + (["leftshoulder","rightshoulder"] apply {
		private _at = _u modelToWorldWorld (_u selectionPosition [_x,"Memory"]);
		_wall in ((lineIntersectsSurfaces [_from,_at,_u,_e,true,1,"FIRE","GEOM"]) param [0,[]])
	})
};
private _lanes = [];
private _men = [];
private _objects = [];
{
	_x params ["_rel","_arm","_side"];
	private _id = _forEachIndex;
	private _base = [1150 + 3050 * (_id mod 3), 1150 + 3050 * floor (_id / 3), 0];
	private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [0,0,-50], [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd [0,0,-50]);
	private _start = _base vectorAdd [_rel select 0, _rel select 1, 0];
	private _scale = (75 - (_rel select 1)) / 76.9;
	private _tx = switch (true) do {
		case (_side == "right" && { _arm == "walkN" }): { _xN * _scale };
		case (_side == "right"): { _xL * _scale };
		case (_arm == "walkN"): { _xNl * _scale };
		default { _xLl * _scale };
	};
	private _target = _base vectorAdd [_tx, _rel select 1, 0];
	private _u = [west,_start] call BCT_spawnUnit;
	private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
	{
		[_x] call BCB_prepPassive;
		_x allowFleeing 0;
		if (_x == _e) then { _x disableAI "PATH"; };
		[_x,_id] call BCB_watchTrialUnit;
		_men pushBack _x;
	} forEach [_u,_e];
	_u setPosATL _start;
	_u setDir 0;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance","Middle"];
	doStop _u;
	[group _u] call bcombat_fnc_group_halt_state;
	_e setPosATL (_base vectorAdd [0,75,0]);
	_e setDir 180;
	_e setUnitPos "UP";
	_objects pushBack _wall;
	_lanes pushBack [_id,_arm,_side,_u,_e,_wall,_base,_start,_target,createHashMap];
	WL_rows pushBack ["lane",_id,_arm,_side,_rel,_target vectorDiff _base];
} forEach _lanesDef;
{ [[_x,8] call BCT_waitUnitInit,"init"] call BCT_assertTrue } forEach _men;
private _zero = time;
WL_zero = _zero;
waitUntil { time - _zero >= 8 };
{
	_x params ["_id","_arm","_side","_u","_e","_wall","_base"];
	_wall setPosATL _base;
	isNil {
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		private _at = getPosATL _u;
		[_u,_at,"halt",_epoch] call bcombat_fnc_cover_begin;
		[_u,_u,_at,[]] call bcombat_fnc_cover_claim_move;
		[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
		[_u] call bcombat_fnc_cover_end_move;
		[_u,time + 4,time + 60,4,_e] call bcombat_fnc_cover_hold_begin;
		WL_rows pushBack ["hold",_id,currentCommand _u,[_u] call bcombat_fnc_cover_owns_stop,animationState _u];
	};
	_u setVariable ["WL_lane",[_id,_e,_wall]];
	_u addEventHandler ["FiredMan",{
		params ["_u","_weapon","","","","","_bullet"];
		(_u getVariable "WL_lane") params ["_id","_e","_wall"];
		if (_weapon != primaryWeapon _u || { isNull _e }) exitWith {};
		private _rec = [_id,parseNumber ((time - WL_zero) toFixed 3),animationState _u,[_u,_e,_wall] call WL_body,
			parseNumber ((vectorMagnitude velocity _u) toFixed 2)];
		_bullet setVariable ["WL_issue",_rec];
		WL_rows pushBack (["shot"] + _rec);
	}];
	_e addEventHandler ["HitPart",{
		(_this select 0) params ["","","_bullet"];
		private _rec = _bullet getVariable ["WL_issue",[]];
		if (_rec isEqualTo []) exitWith {};
		_bullet setVariable ["WL_issue",nil];
		WL_rows pushBack (["link"] + _rec);
	}];
} forEach _lanes;
waitUntil { time - _zero >= 10 };
{
	_x params ["_id","_arm","_side","_u","_e"];
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
} forEach _lanes;
while { time - _zero < 32 } do {
	private _t = time - _zero;
	_men call BCB_sampleTrialTargets;
	{
		_x params ["_id","_arm","_side","_u","_e","_wall","_base","_start","_target","_s"];
		if (_arm == "lean" && { _t >= 12 } && { !("lean" in _s) } && { animationState _u == "amovpknlmstpsraswrfldnon" }) then {
			_s set ["lean",_t];
			_u playMoveNow (["AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright","AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDleft"] select (_side == "left"));
			WL_rows pushBack ["act",_id,_t,"lean",animationState _u,getPosASL _u vectorDiff (AGLToASL _base)];
		};
		if (_arm in ["walkN","walkL"]) then {
			if (_t >= 12 && { !("issued" in _s) }) then {
				_s set ["issued",_t];
				[_u,_target] call bcombat_fnc_owner_edge_move;
				WL_rows pushBack ["act",_id,_t,"moveTo",animationState _u,getPosASL _u vectorDiff (AGLToASL _base)];
			};
			if ("issued" in _s && { !("arrived" in _s) } && { _t - (_s get "issued") > 0.8 }
				&& { moveToCompleted _u || { moveToFailed _u } || { vectorMagnitude velocity _u < 0.05 && { _t - (_s get "issued") > 2.5 } } }) then {
				_s set ["arrived",_t];
				WL_rows pushBack ["act",_id,_t,"arrived",animationState _u,getPosASL _u vectorDiff (AGLToASL _base),moveToCompleted _u,moveToFailed _u];
			};
			if (_arm == "walkL" && { "arrived" in _s } && { !("lean" in _s) } && { animationState _u == "amovpknlmstpsraswrfldnon" }
				&& { vectorMagnitude velocity _u < 0.05 }) then {
				_s set ["lean",_t];
				private _move = ["AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright","AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDleft"] select (_side == "left");
				_u playMoveNow _move;
				WL_rows pushBack ["act",_id,_t,"lean",animationState _u,getPosASL _u vectorDiff (AGLToASL _base)];
			};
		};
		private _raw = _u targetKnowledge _e;
		WL_rows pushBack ["p",_id,parseNumber (_t toFixed 2),animationState _u,
			(getPosASL _u vectorDiff (AGLToASL _base)) apply { parseNumber (_x toFixed 3) },
			(eyePos _u vectorDiff (AGLToASL _base)) apply { parseNumber (_x toFixed 3) },
			parseNumber (([_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]) toFixed 2),
			parseNumber (([_u,"FIRE",_e] checkVisibility [eyePos _u,aimPos _e]) toFixed 2),
			[_u,_e,_wall] call WL_body,
			parseNumber ((time - (_raw select 2)) toFixed 1),_raw select 1,
			parseNumber ((vectorMagnitude velocity _u) toFixed 2),currentCommand _u,unitPos _u];
	} forEach _lanes;
	sleep 0.1;
};
{ diag_log ("[wl] " + str _x) } forEach WL_rows;
diag_log format ["[wl] done rows=%1", count WL_rows];
[_men + _objects] call BCT_cleanup;
["wl"] call BCB_endIsolationCheck;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
