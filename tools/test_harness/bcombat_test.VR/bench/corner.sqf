// Hidden truth is sampled only by this journal and the subject movement script.
// Lane 0 turns away, 1 continues, 2 stops, 3 reverses toward the opening.
private _sound = _name == "sound";
private _cases = [];
private _all = [];
for "_i" from 0 to (_trials-1) do {
	private _base = [1350 + 3500*(_i mod 2),1700 + 3500*floor (_i/2),0];
	private _sign = [1,-1] select (_i >= 2);
	for "_xWall" from ([8,-8] select _sound) to 44 step 4 do {
		_all pushBack (createVehicle ["Land_CncWall4_F",_base vectorAdd [_xWall*_sign,30,0],[],0,"CAN_COLLIDE"]);
	};
	private _u = [west,_base] call BCT_spawnUnit;
	_u setPosATL _base;
	_u setDir 0;
	_u disableAI "HEARING";
	_u disableAI "FSM";
	_u disableAI "MOVE";
	(group _u) setBehaviour "COMBAT";
	private _start = _base vectorAdd [0,[34,90] select _sound,0];
	private _e = [east,_start] call BCT_spawnUnit;
	_e setPosATL _start;
	_e disableAI "AUTOCOMBAT";
	(group _e) setBehaviour "CARELESS";
	_e setDir (90*_sign);
	{
		_x setUnitPos "UP";
		_x disableAI "FIREWEAPON";
		_x allowDamage false;
		_x allowFleeing 0;
		(group _x) setCombatMode "BLUE";
		[_x,_i] call BCB_watchTrialUnit;
		_x addEventHandler ["FiredMan",{(_this select 0) setVariable ["shot",true]}];
	} forEach [_u,_e];
	_all append [_u,_e];
	_cases pushBack [_u,_e,_base,_sign];
};
sleep ([7,2] select _sound);
{
	_x params ["_u","_e","_base","_sign"];
	if (_sound) then {
		_u enableAI "HEARING";
		_u enableAI "MOVE";
		(group _u) setCombatMode "YELLOW";
		if (_forEachIndex == 1) then { (group _u) ignoreTarget [_e,true] };
		if (_forEachIndex == 2) then { _u doMove (_base vectorAdd [0,-60,0]) };
	} else {
		if (_assign) then { _u doTarget _e };
		_e doMove (_base vectorAdd [25*_sign,34,0]);
	};
} forEach _cases;
sleep 0.35;
if (_sound) then {
	{
		_x params ["_u","_e","_base"];
		[_e,objNull,_base vectorAdd [0,80,0],140,1,"gunshot"] call bcombat_fnc_soundalert;
	} forEach _cases;
};
private _t0 = time;
private _next = 0;
private _mobile = _sound;
private _ordered = false;
private _tickMS = [];
while {time-_t0 < _window - ([8,3] select _sound)} do {
	private _t = time-_t0;
	if (!_mobile && {_t >= 7}) then {
		_mobile = true;
		{
			_x params ["_u","_e"];
			_u enableAI "MOVE";
			(group _u) setCombatMode (["YELLOW","RED"] select (!_assign && {_forEachIndex >= 2}));
			_u setVariable ["atLoss",assignedTarget _u == _e];
			_u setVariable ["sample",_u getVariable ["bcombat_last_sight",[]]];
		} forEach _cases;
		if (_cadence < 10) then { _next = _t };
	};
	if (!_ordered && {_t > ([8.5,3] select _sound)}) then {
		_ordered = true;
		{
			_x params ["_u","_e","_base"];
			if (_name == "replace" || {_sound && {_forEachIndex == 3}}) then {
				_u doMove (_base vectorAdd [0,-60,0]);
			};
		} forEach _cases;
	};
	if (_t >= _next) then {
		private _begin = diag_tickTime;
		call _sweep;
		_tickMS pushBack (1000*(diag_tickTime-_begin));
		_next = _t+_cadence;
	};
	{
		_x params ["_u","_e","_base","_sign"];
		private _i = _forEachIndex;
		[_u,_e] call BCB_sampleTrialTargets;
		private _raw = _u targetKnowledge _e;
		private _s = _raw select 2;
		private _view = ([_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]) max ([_u,"VIEW",_e] checkVisibility [aimPos _u,aimPos _e]);
		if (!_mobile && {_view>0.5} && {_s>0} && {time-_s <= 1} && {_raw select 1}) then {
			_u setVariable ["seen",+(_raw select 6)];
			_u setVariable ["stamp",_s];
		};
		if (!_sound && {isNil {_u getVariable "fork"}} && {((getPosATL _e vectorDiff _base) select 0)*_sign >= 16}) then {
			_u setVariable ["fork",time];
			_u setVariable ["closed",_view<0.01];
			private _goal = [[18,51],[35,34],[19,34],[-5,34]] select _i;
			_e doMove (_base vectorAdd [(_goal select 0)*_sign,_goal select 1,0]);
		};
		if (!isNil {_u getVariable "fork"}) then {
			if (_view > 0.5 && {isNil {_u getVariable "open"}}) then { _u setVariable ["open",time] };
			if (_s > (_u getVariable ["fork",time]) && {_view > 0.5} && {isNil {_u getVariable "again"}}) then { _u setVariable ["again",time] };
			if (_view <= 0.01 && {isNil {_u getVariable "open"}} && {_s > 0}) then {
				_u setVariable ["drift",(_u getVariable ["drift",0]) max (_e distance2D (_raw select 6))];
			};
		};
		private _log = _u getVariable ["issues",[]];
		if (_log isNotEqualTo [] || {!isNil {_u getVariable "scoutPoint"}}) then {
			private _p = _u getVariable ["scoutPoint",(_log param [0,[0,[]]]) select 1];
			private _d = _u distance2D _p;
			if (_d <= 2 && {isNil {_u getVariable "visitAt"}}) then { _u setVariable ["visitAt",_t] };
			if (_d > 3 && {!isNil {_u getVariable "visitAt"}}) then { _u setVariable ["departed",true] };
			_u setVariable ["closest",_d min (_u getVariable ["closest",1e6])];
			if (isNil {_u getVariable "plan"} && {currentCommand _u == "MOVE"} && {((expectedDestination _u) select 0) distance2D _p < 2}) then {
				_u setVariable ["plan",time-_t0];
			};
			if (_view <= 0.5 && {currentCommand _u == "MOVE"}) then { _u setVariable ["lastHiddenMove",_t] };
		};
	} forEach _cases;
	sleep 0.12;
};
{
	_x params ["_u","_e","_base"];
	private _log = _u getVariable ["issues",[]];
	private _p = _u getVariable ["scoutPoint",(_log param [0,[0,[]]]) select 1];
	private _seen = _u getVariable ["seen",[]];
	private _sample = (_u getVariable ["sample",[]]) param [3,[]];
	private _closest = _u getVariable ["closest",1e6];
	private _open = _u getVariable ["open",-1];
	private _again = _u getVariable ["again",-1];
	private _endpoint = getPosATL _e vectorDiff _base;
	private _pairs = [
		["actorX",_endpoint select 0],["actorY",_endpoint select 1],
		["checks",_u getVariable ["calls",0]],["lastSight",_u getVariable ["stamp","na"]],
		["seen",parseNumber (_seen isNotEqualTo [])],["assigned",parseNumber (_u getVariable ["atLoss",false])],
		["fork",parseNumber (_u getVariable ["closed",false])],["drift",_u getVariable ["drift",0]],
		["capture",parseNumber (_sample isNotEqualTo [])],["requests",_u getVariable ["requests",0]],["issues",count _log],
		["scouts",_u getVariable ["scouts",0]],["expiry",_u getVariable ["expiry",0]],["planAt",_u getVariable ["plan","na"]],
		["lastMove",_u getVariable ["lastHiddenMove","na"]],["north",(getPosATL _u vectorDiff _base) select 1],
		["open",parseNumber (_open>=0)],["again",parseNumber (_again>=0)],["latency",["na",_again-_open] select (_again>=0)],
		["shots",parseNumber ((_u getVariable ["shot",false]) || (_e getVariable ["shot",false]))],
		["tickMaxMS",selectMax _tickMS]
	];
	if (_p isNotEqualTo []) then {
		_pairs append [["closest",_closest],["progress",parseNumber ((_base distance2D _p)-_closest>=0.4)],
			["visit",parseNumber (_closest<=2)],["visitAt",_u getVariable ["visitAt","na"]],
			["departed",parseNumber (_u getVariable ["departed",false])],["end",_u distance2D _p]];
		if (_log isNotEqualTo []) then {
			_pairs append [["issueAt",((_log select 0) select 0)-_t0],["lastIssueAt",((_log select (count _log - 1)) select 0)-_t0]];
		};
		if (_seen isNotEqualTo []) then { _pairs pushBack ["fromSeen",_p distance2D _seen] };
		if (_sample isNotEqualTo []) then { _pairs pushBack ["fromSample",_p distance2D _sample] };
	};
	if (_seen isNotEqualTo []) then { _pairs pushBack ["endSeen",_u distance2D _seen] };
	diag_log text format ["corner %1 %2 raw=%3 seen=%4 sample=%5 issues=%6 actual=%7 plan=%8",_name,_forEachIndex,
		_u targetKnowledge _e,_seen,_sample,_log,getPosATL _e,expectedDestination _u];
	[_name,_forEachIndex,_pairs] call BCB_emit;
} forEach _cases;
[_all] call BCT_cleanup;
