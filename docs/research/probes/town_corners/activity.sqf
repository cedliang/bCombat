// Optional companion to a "second" row on open ground or on the move.
// Record the LAST note even when it predates contact. The reader bounds it
// against the same soldier's preceding non-contact sample.
TC_decision = {
	private _note = _this getVariable ["bcombat_cover_decision",[]];
	if (_note isEqualTo []) exitWith { [] };
	_note params ["_at","_winner","_scores","","","_detail"];
	_detail params ["_trigger","","","_search","","_outcome"];
	[time - _at,_trigger,_winner,_search,_outcome,_detail param [10,""],_detail param [13,_outcome],
		_scores isNotEqualTo [],_scores findIf { _x select 0 == "cover" } >= 0]
};

// Same clipped ray as TC_screen. Keep the surface class for the fairness test.
// A terrain-only fallback in hard_occlusion_hit reports the origin, so extend
// the ray one threshold at a time instead of trusting its returned distance.
TC_surface = {
	params ["_man","_point","_height","_range"];
	private _a = (getPosASL _man) vectorAdd [0,0,_height];
	private _b = _a vectorAdd ((_point vectorDiff _a) vectorMultiply (1 min (_range / ((_point distance2D _a) max 0.01))));
	([_b,_a,_man] call bcombat_fnc_hard_occlusion_hit) params ["_hit","","_object"];
	if (!_hit) exitWith { "" };
	if (isNull _object) exitWith { "ground" };
	if (_object in (nearestTerrainObjects [getPosATL _man,["WALL","FENCE"],20,false,true])) then { "wall" } else { "other" }
};

TC_activity = {
	params ["_man","_who","_sec","_moving","_point","_walking","_size"];
	private _wp = ((group _man) call bcombat_fnc_group_get_waypoint) select 2;
	private _pose = stance _man;
	private _screen = [];
	if (!_moving && { _point isNotEqualTo [] }) then {
		private _height = [_pose] call bcombat_fnc_cover_body_height;
		private _near = [_man,_point,0.60,4] call TC_surface;
		private _body = [_man,_point,_height,2] call TC_surface;
		private _both = if (_body == "") then { [_man,_point,_height,4] call TC_surface } else { _body };
		private _bin = 5;
		if (_near == "" && { ([_man,_point,0.60,5] call TC_surface) == "" }) then {
			_bin = 10;
			if (([_man,_point,0.60,10] call TC_surface) == "") then {
				_bin = [20,99] select (([_man,_point,0.60,20] call TC_surface) == "");
			};
		};
		_screen = [_bin,_near,_body,_both,getPosASL _man call TC_xyz,_point call TC_xyz];
	};
	["activity",_sec,_who,_man getVariable "BTF_isAtk",leader _man == _man,_wp,_walking,_size,
		_pose,time - ((BTF_uStats select _who) get "lastShotAt") <= 5,_man getVariable ["bcombat_suppression_level",0],
		[_man] call bcombat_fnc_task_get_name,currentCommand _man,[_man] call bcombat_fnc_in_engine_attack,
		[_man] call bcombat_fnc_in_formation,[_man] call bcombat_fnc_cover_moving,[_man] call bcombat_fnc_hop_active,
		(expectedDestination _man) param [1,""],_man call TC_decision,_screen] call TC_log;
};

TC_activityStart = {
	[bcombat_debug_enable,"cover refusal notes unavailable"] call BCT_assertTrue;
	TC_impacts = TC_men apply {
		[
			_x addEventHandler ["Hit", {
				if (!isNil "BTF_t0") then { ["impact",(_this select 0) getVariable "BTF_uid",time,"hit"] call TC_log; };
			}],
			_x addEventHandler ["Killed", {
				if (!isNil "BTF_t0") then { ["impact",(_this select 0) getVariable "BTF_uid",time,"death"] call TC_log; };
			}]
		]
	};
};

TC_activityStop = {
	{
		(TC_impacts select _forEachIndex) params ["_hit","_death"];
		_x removeEventHandler ["Hit",_hit];
		_x removeEventHandler ["Killed",_death];
	} forEach TC_men;
};
