NF_xs = [2.35];
NF_arms = ["pmT_mv1", "pmT_mv3", "pmT_r", "pmT_rx", "pmT_pos", "pmT_down", "pmT_twice", "mv_ctrl", "pmT"];
NF_side = "right";
NF_oppose = false;
NF_depth = -1.9;
NF_sched = createHashMapFromArray [["pmT_mv1", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [13, "mv:[0,-3,0]"]]], ["pmT_mv3", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [15, "mv:[0,-3,0]"]]], ["pmT_r", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [15, "PlayerCrouch"]]], ["pmT_rx", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [15, "pm:AadjPknlMstpSrasWrflDright_AmovPknlMstpSrasWrflDnon"]]], ["pmT_pos", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [13, "pos:UP"]]], ["pmT_down", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [14, "pm:AmovPknlMstpSrasWrflDnon_AmovPpneMstpSrasWrflDnon"]]], ["pmT_twice", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [14, "PlayerCrouch"], [16, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"], [18, "PlayerCrouch"]]], ["mv_ctrl", [[13, "mv:[0,-3,0]"]]], ["pmT", [[12, "pm:AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright"]]]];
// Fixed-position firing from native lateral poses at the end of a concrete wall.
// One site per lane, 3 km apart. Acquisition with no wall for 8 s, then the wall
// appears. Arms act at 12 s. Observer truth is never an input to the arms.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance];
bcombat_degradation_distance = -1;
call BCB_beginIsolationCheck;
NF_rows = [];
if (isNil "NF_sched") then { NF_sched = createHashMap };
private _offsets = missionNamespace getVariable ["NF_xs", [2.2, 2.5, 2.8]];
private _arms = missionNamespace getVariable ["NF_arms", ["stay", "hold", "step"]];
private _side = missionNamespace getVariable ["NF_side", "right"];
private _oppose = missionNamespace getVariable ["NF_oppose", false];
private _depth = missionNamespace getVariable ["NF_depth", -2.2];
private _lanes = [];
private _men = [];
private _objects = [];
NF_body = {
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
private _id = 0;
{
	private _off = _x;
	{
		private _arm = _x;
		private _base = [1150 + 3050 * (_id mod 3), 1150 + 3050 * floor (_id / 3), 0];
		private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [0,0,-50], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL (_base vectorAdd [0,0,-50]);
		(boundingBoxReal _wall) params ["_mn","_mx"];
		private _edge = [_mx select 0, _mn select 0] select (_side == "left");
		private _sx = [_off, -_off] select (_side == "left");
		private _start = _base vectorAdd [_sx, _depth, 0];
		private _u = [west,_start] call BCT_spawnUnit;
		private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
		{
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x,_id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach [_u,_e];
		_u setPosATL _start;
		_u setDir 0;
		_u setUnitPos "MIDDLE";
		_e setPosATL (_base vectorAdd [0,75,0]);
		_e setDir 180;
		_e setUnitPos "UP";
		_objects pushBack _wall;
		_lanes pushBack [_id,_arm,_off,_u,_e,_wall,_base,_start,createHashMap];
		NF_rows pushBack ["lane",_id,_arm,_off,_side,_oppose,_mn,_mx,_edge,_start vectorDiff _base];
		_id = _id + 1;
	} forEach _arms;
} forEach _offsets;
{ [[_x,8] call BCT_waitUnitInit,"init"] call BCT_assertTrue } forEach _men;
private _zero = time;
NF_zero = _zero;
waitUntil { time - _zero >= 8 };
{
	_x params ["_id","_arm","_off","_u","_e","_wall","_base","_start","_s"];
	_wall setPosATL _base;
	_u setVariable ["NF_lane",[_id,_e,_wall]];
	_u addEventHandler ["FiredMan",{
		params ["_u","_weapon","","","","","_bullet"];
		(_u getVariable "NF_lane") params ["_id","_e","_wall"];
		if (_weapon != primaryWeapon _u || { isNull _e }) exitWith {};
		private _body = [_u,_e,_wall] call NF_body;
		private _rec = [_id,parseNumber ((time - NF_zero) toFixed 3),animationState _u,_body];
		_bullet setVariable ["NF_issue",_rec];
		NF_rows pushBack (["shot"] + _rec);
	}];
	_e addEventHandler ["HitPart",{
		(_this select 0) params ["","","_bullet"];
		private _rec = _bullet getVariable ["NF_issue",[]];
		if (_rec isEqualTo []) exitWith {};
		_bullet setVariable ["NF_issue",nil];
		NF_rows pushBack (["link"] + _rec);
	}];
} forEach _lanes;
waitUntil { time - _zero >= 10 };
{
	_x params ["_id","_arm","_off","_u","_e"];
	(group _u) setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	if (_oppose) then { (group _e) setCombatMode "YELLOW"; _e setUnitCombatMode "YELLOW"; };
} forEach _lanes;
private _verb = ["AdjustR","AdjustL"] select (_side == "left");
while { time - _zero < 32 } do {
	private _t = time - _zero;
	_men call BCB_sampleTrialTargets;
	{
		_x params ["_id","_arm","_off","_u","_e","_wall","_base","_start","_s"];
		private _due = switch (_arm) do {
			case "hold": { [[12,_verb],[17.5,"PlayerCrouch"]] };
			case "step": { [[12,_verb],[13,"PlayerCrouch"]] };
			case "hold2": { [[12,_verb],[14,"PlayerCrouch"]] };
			case "long": { [[12,_verb]] };
			case "longdf": { [[12,_verb],[12.8,"doFire"],[15,"doFire"],[18,"doFire"],[21,"doFire"]] };
			case "fat": { [[12,_verb],[13,"fat"],[14,"fat"],[15,"fat"],[16,"fat"],[17,"fat"],[18,"fat"]] };
			case "nfat": { [[13,"fat"],[14,"fat"],[15,"fat"],[16,"fat"],[17,"fat"],[18,"fat"]] };
			default { if (_arm in NF_sched) then { NF_sched get _arm } else { if ((_arm select [0,1]) == "e") then { [[12,_verb],[12 + parseNumber (_arm select [1]),"PlayerCrouch"]] } else { [] } } };
		};
		{
			_x params ["_at","_what"];
			private _key = str _forEachIndex;
			if (_t >= _at && { !(_key in _s) }) then {
				_s set [_key,true];
				NF_rows pushBack ["act",_id,_t,_what,animationState _u];
				switch (_what) do {
					case "doFire": { _u doFire _e };
					case "fat": { NF_rows pushBack ["fat",_id,_t,_u fireAtTarget [_e,currentMuzzle _u]] };
					default {
						private _i = _what find ":";
						if (_i < 0) exitWith { _u playActionNow _what };
						private _k = _what select [0,_i];
						private _v = _what select [_i + 1];
						switch (_k) do {
							case "pm": { _u playMoveNow _v };
							case "pmq": { _u playMove _v };
							case "aq": { _u playAction _v };
							case "pos": { _u setUnitPos _v };
							case "mv": { _u enableAI "PATH"; _u doMove (_start vectorAdd (parseSimpleArray _v)); _s set ["mv",[_t,getPosASL _u]] };
						};
					};
				};
			};
		} forEach _due;
		private _raw = _u targetKnowledge _e;
		private _view = [_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e];
		private _fire = [_u,"FIRE",_e] checkVisibility [eyePos _u,aimPos _e];
		NF_rows pushBack ["p",_id,parseNumber (_t toFixed 2),animationState _u,
			(getPosASL _u vectorDiff (AGLToASL _start)) apply { parseNumber (_x toFixed 3) },
			(eyePos _u vectorDiff (AGLToASL _start)) apply { parseNumber (_x toFixed 3) },
			parseNumber (_view toFixed 2),parseNumber (_fire toFixed 2),[_u,_e,_wall] call NF_body,
			parseNumber ((time - (_raw select 2)) toFixed 1),_raw select 1,
			parseNumber ((vectorMagnitude velocity _u) toFixed 2),assignedTarget _u == _e,[_u] call bcombat_fnc_task_get_name];
	} forEach _lanes;
	sleep 0.1;
};
{ diag_log ("[nf] " + str _x) } forEach NF_rows;
diag_log format ["[nf] done rows=%1", count NF_rows];
[_men + _objects] call BCT_cleanup;
["nf"] call BCB_endIsolationCheck;
bcombat_degradation_distance = _saved select 0;
