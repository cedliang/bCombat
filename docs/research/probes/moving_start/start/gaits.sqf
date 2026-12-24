// Design aid: which orders hold a man at a steady gait, and how an upright run can end crouched. No result of its own.
private _ways = [
	["limited", { params ["_u"]; (group _u) setSpeedMode "LIMITED"; }],
	["normal", { params ["_u"]; }],
	["full", { params ["_u"]; (group _u) setSpeedMode "FULL"; }],
	["cap 1.4", { params ["_u"]; _u forceSpeed 1.4; }],
	["cap 3", { params ["_u"]; _u forceSpeed 3; }],
	["cap 4", { params ["_u"]; _u forceSpeed 4; }],
	["cap 4.2", { params ["_u"]; _u forceSpeed 4.2; }],
	["crouched", { params ["_u"]; _u setUnitPos "MIDDLE"; }],
	["crouched, cap 3", { params ["_u"]; _u setUnitPos "MIDDLE"; _u forceSpeed 3; }],
	["weak crouch", { params ["_u"]; _u setUnitPosWeak "MIDDLE"; }]
];
private _all = [];
{
	_x params ["_name", "_code"];
	{
		private _u = [[1000 + 60 * count _all, 2000, 0], "run"] call MS_runner;
		(group _u) setBehaviour _x;
		[_u] call _code;
		_u setVariable ["MS_way", format ["%1 %2", _x, _name]];
		_u setVariable ["MS_seen", []];
		_all pushBack _u;
	} forEach ["AWARE", "COMBAT"];
} forEach _ways;
for "_s" from 0 to 23 do {
	sleep 0.5;
	{ (_x getVariable "MS_seen") pushBack (format ["%1:%2:%3", (vectorMagnitude velocity _x) toFixed 1, (toLowerANSI animationState _x) select [4], (getDir _x) toFixed 0]); } forEach _all;
};
{ ["GAIT %1", _x getVariable "MS_way"] call MS_log; ["G " + (str _forEachIndex), _x getVariable "MS_seen"] call MS_rows; } forEach _all;
[_all] call BCT_cleanup;

// The ends of an upright run: what is asked in the frame, and what follows it.
MS_ends = [
	["crouched stop", ["AmovPknlMstpSrasWrflDnon"], 0],
	["upright stop, crouched stop queued", ["AmovPercMstpSrasWrflDnon", "AmovPknlMstpSrasWrflDnon"], 0],
	["crouched run 0.3 s, crouched stop", ["AmovPknlMrunSrasWrflDf"], 0.3],
	["crouched run 0.5 s, crouched stop", ["AmovPknlMrunSrasWrflDf"], 0.5],
	["upright stop, AUTO", ["AmovPercMstpSrasWrflDnon"], 0]
];
for "_wave" from 0 to 1 do {
	MS_lanes = [];
	{
		for "_r" from 0 to 5 do {
			private _start = [1000 + 60 * count MS_lanes, 2600, 0];
			MS_lanes pushBack createHashMapFromArray [["u", [_start, "run"] call MS_runner], ["end", _x], ["phase", 0]];
		};
	} forEach MS_ends;
	private _t = time;
	MS_eh = addMissionEventHandler ["EachFrame", {
		{
			private _rec = _x;
			private _u = _rec get "u";
			(_rec get "end") params ["", "_moves", "_later"];
			switch (_rec get "phase") do {
				case 0: {
					if (vectorMagnitude velocity _u < 3) exitWith {};
					_rec set ["phase", 1];
					_rec set ["go", time];
					_u disableAI "MOVE";
					_u setDir 0;
					_u playMoveNow "AmovPercMrunSrasWrflDf";
					for "_i" from 0 to 3 do { _u playMove "AmovPercMrunSrasWrflDf"; };
				};
				case 1: {
					if (time - (_rec get "go") < 1.5) exitWith {};
					_rec set ["phase", 2];
					[_u, _rec] call MS_traceStart;
					{ if (_forEachIndex == 0) then { _u playMoveNow _x } else { _u playMove _x }; } forEach _moves;
				};
				case 2: {
					[_u, _rec] call MS_trace;
					if (_later > 0 && { time - (_rec get "t0") >= _later } && { isNil { _rec get "did" } }) then { _rec set ["did", true]; _u playMoveNow "AmovPknlMstpSrasWrflDnon"; };
					if (time - (_rec get "t0") > 2.2) then { _rec set ["phase", 3]; };
				};
			};
		} forEach MS_lanes;
	}];
	waitUntil { sleep 0.25; time - _t > 15 || { (MS_lanes findIf { _x get "phase" < 3 }) < 0 } };
	removeMissionEventHandler ["EachFrame", MS_eh];
	{ ["B " + format ["e%1-%2 run %3 run", _wave, _forEachIndex, ((_x get "end") select 0) splitString " ," joinString "_"], _x getOrDefault ["path", []]] call MS_rows; } forEach MS_lanes;
	[MS_lanes apply { _x get "u" }] call BCT_cleanup;
	sleep 0.5;
};
call MS_logNames;
true
