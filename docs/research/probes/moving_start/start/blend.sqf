// What a stride does to a man already in motion: MOVE off, one playMoveNow, no steering. Four gaits by every animation
// a hop could start with. Used to design the prototype. Nothing here is a result of its own.
MS_targets = [
	"AmovPknlMrunSrasWrflDf", "AmovPknlMrunSrasWrflDfr", "AmovPknlMrunSrasWrflDr", "AmovPknlMrunSrasWrflDbr", "AmovPknlMrunSrasWrflDb",
	"AmovPercMrunSrasWrflDf", "AmovPercMrunSrasWrflDfr", "AmovPercMrunSrasWrflDr", "AmovPercMrunSrasWrflDbr", "AmovPercMrunSrasWrflDb",
	"AmovPknlMstpSrasWrflDnon", "AmovPercMstpSrasWrflDnon", "cap"
];
private _cases = [];
{ private _g = _x; { _cases pushBack [_g, _x]; } forEach MS_targets; } forEach ["walk", "run", "sprint", "crouch"];
MS_lanes = [];
for "_wave" from 0 to 5 do {
	private _lanes = [];
	{
		_x params ["_gait", "_target"];
		private _k = (_forEachIndex + 7 * _wave) mod count _cases;
		private _start = [1000 + 50 * _k, 2000, 0];
		_lanes pushBack createHashMapFromArray [["u", [_start, _gait] call MS_runner], ["gait", _gait], ["target", _target], ["phase", 0]];
	} forEach _cases;
	MS_lanes = _lanes;
	private _t = time;
	MS_eh = addMissionEventHandler ["EachFrame", {
		{
			private _rec = _x;
			private _u = _rec get "u";
			switch (_rec get "phase") do {
				case 0: {
					if (!([_u, _rec get "gait", _rec] call MS_steady)) exitWith {};
					_rec set ["phase", 1];
					_rec set ["anim0", animationState _u];
					[_u, _rec] call MS_traceStart;
					if (_rec get "target" == "cap") then { _u forceSpeed 0.01; } else {
						_u disableAI "MOVE";
						_u playMoveNow (_rec get "target");
						_u playMove (_rec get "target");
					};
				};
				case 1: {
					[_u, _rec] call MS_trace;
					if (time - (_rec get "t0") > 2.2) then { _rec set ["phase", 2]; };
				};
			};
		} forEach MS_lanes;
	}];
	waitUntil { sleep 0.25; time - _t > 22 || { (_lanes findIf { _x get "phase" < 2 }) < 0 } };
	removeMissionEventHandler ["EachFrame", MS_eh];
	{
		private _head = format ["%1-%2 %3 %4 %5", _wave, _forEachIndex, _x get "gait", _x get "target", _x getOrDefault ["anim0", animationState (_x get "u")]];
		if (_x get "phase" == 0) then { ["NOT %1 speed=%2", _head, (vectorMagnitude velocity (_x get "u")) toFixed 2] call MS_log; } else { ["B " + _head, _x get "path"] call MS_rows; };
	} forEach _lanes;
	[_lanes apply { _x get "u" }] call BCT_cleanup;
	sleep 1;
};
call MS_logNames;
true
