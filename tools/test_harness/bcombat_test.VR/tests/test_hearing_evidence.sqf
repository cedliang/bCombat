call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _all = [];
private _free = objNull;
{
	private _base = [1100 + 3200*(_forEachIndex mod 2),2450+3200*floor (_forEachIndex/2),0];
	private _pair = [_base] call BCT_screened;
	_all append _pair;
	_pair params ["_u","_e"];
	if (_x == "ignored") then { (group _u) ignoreTarget [_e,true] };
	if (_x == "move") then { _u doMove (_base vectorAdd [-55,0,0]); sleep 0.35 };
	private _point = _base vectorAdd [0,70,0];
	private _blast = _x == "blast";
	private _issued = [];
	isNil {
		private _saved = bcombat_fnc_random_pos;
		private _begin = bcombat_fnc_scout_begin;
		if (_blast) then { bcombat_fnc_random_pos = { (_this select 0) vectorAdd [4,0,0] } };
		bcombat_fnc_scout_begin = { _issued = _this select 1; _this call _begin };
		[_e,objNull,_point,140,1,["gunshot","grenade"] select _blast] call bcombat_fnc_soundalert;
		bcombat_fnc_scout_begin = _begin;
		bcombat_fnc_random_pos = _saved;
	};
	if (_blast) then { [_issued,_point vectorAdd [4,0,0],"scatter follows detonation, not the thrower"] call BCT_assertEqual };
	private _sent = [_u] call bcombat_fnc_scout_active;
	diag_log text format ["hearing %1 sent=%2 gain=%3 raw=%4",_x,_sent,_u getVariable ["bcombat_alert",[]],_u targetKnowledge _e];
	[(_u getVariable ["bcombat_alert",[]]) isNotEqualTo [],"notice independent of investigation"] call BCT_assertTrue;
	if (_x in ["free","blast"]) then { [_sent,"free scout sent"] call BCT_assertTrue };
	if (_x == "ignored") then {
		[_sent,"ignore forbids a scout even when nearest is null"] call BCT_assertFalse;
		[isNil {_u getVariable "bcombat_investigate_time"},"no charge for veto"] call BCT_assertTrue;
		(group _u) ignoreTarget [_e,false];
		isNil {
			private _scatter = bcombat_fnc_random_pos;
			bcombat_fnc_random_pos = { (group _u) ignoreTarget [_e,true]; _this select 0 };
			[_u,_point,40,_e] call bcombat_fnc_investigate;
			bcombat_fnc_random_pos = _scatter;
		};
		[[_u,_e] call bcombat_fnc_is_target_ignored,"late veto reached"] call BCT_assertTrue;
		[[_u] call bcombat_fnc_scout_active,"ignore during scatter blocks issue"] call BCT_assertFalse;
	};
	if (_x == "move") then { [_sent,"investigation must yield to mission Move"] call BCT_assertFalse };
	if (_x == "free") then {
		_free = _u;
		(group _u) ignoreTarget [_e,true];
		[[_u] call bcombat_fnc_scout_active,"ignoring a source does not cancel an existing walk"] call BCT_assertTrue;
	};
} forEach ["ignored","move","blast","free"];
private _replacement = (getPosATL _free) vectorAdd [-100,0,0];
_free doMove _replacement;
[[{!([_free] call bcombat_fnc_scout_active)},25,0.2] call BCT_waitUntil,"real scout deadline"] call BCT_assertTrue;
private _before = expectedDestination _free;
[_free] call bcombat_fnc_scout_expire;
[(expectedDestination _free) select [0,2],_before select [0,2],"expiry gives no new command"] call BCT_assertEqual;
[(_before select 0) distance2D _replacement < 2,"replacement survives scout deadline"] call BCT_assertTrue;
[_all] call BCT_cleanup;
call BCT_endEvidence;
