// Soft release probe: is there a command that lifts a doStop but leaves a doMove alone?
//
// If there were, the end of a cover hold could give it under the engine's ATTACK without asking what lies below.
// Ten pairs, bCombat off, no enemy: a subordinate gets a doStop or a doMove 150 m off, and 3 s later one of the ways.
// Logged: his command and formation leader before, one frame, 0.5 s and 4 s after it, and how far he went in 4 s.
private _savedSides = +bcombat_allowed_sides;
bcombat_allowed_sides = [resistance];
private _cleanup = [];
private _ways = [
	["none", {}],
	["stop false", { _this stop false; }],
	["stop true, stop false", { _this stop true; _this stop false; }],
	["doWatch", { _this doWatch objNull; }],
	["setDestination formation", { _this setDestination [getPosATL leader _this, "FORMATION PLANNED", true]; }],
	["moveTo here", { _this moveTo getPosATL _this; }],
	["PATH off and on", { _this disableAI "PATH"; _this enableAI "PATH"; }],
	["join again", { [_this] joinSilent group _this; }],
	["formation task", { _this setFormationTask "" }],
	["doFollow", { _this doFollow leader _this; }]
];
private _scripts = [];
{
	_x params ["_name", "_code"];
	private _i = _forEachIndex;
	{
		private _base = [900 + 350 * _i, 60 + 900 * _forEachIndex, 0];
		private _grp = createGroup [west, true];
		private _l = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [40, 0, 0], [], 0, "NONE"];
		_l disableAI "PATH";
		_cleanup append [_u, _l, _grp];
		_scripts pushBack ([_u, _name, _code, _x] spawn {
			params ["_u", "_name", "_code", "_order"];
			sleep 4;
			private _read = { [currentCommand _u, formationLeader _u == _u, stopped _u] };
			if (_order == "STOP") then { doStop _u; } else { _u doMove (_u getPos [150, 90]); };
			sleep 3;
			private _was = call _read;
			private _p = getPosATL _u;
			isNil { _u call _code; };
			private _at = call _read;
			sleep 0.001;
			private _frame = call _read;
			sleep 0.5;
			private _soon = call _read;
			sleep 3.5;
			diag_log text format ["[soft] %1", str [_order, _name, _was, _at, _frame, _soon, call _read, (_u distance2D _p) toFixed 1]];
		});
	} forEach ["STOP", "MOVE"];
} forEach _ways;
waitUntil { sleep 0.5; _scripts findIf { !scriptDone _x } < 0 };
[_cleanup] call BCT_cleanup;
bcombat_allowed_sides = _savedSides;
[true, "soft release probe ran"] call BCT_assertTrue;
