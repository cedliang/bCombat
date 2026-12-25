// First contact of a walking squad of six with three ambushers, on nine fields at once, one wave a mission. The scene is that of
// the first-contact arms (branch claude/contact_posture). Every squad is bCombat's; its arm decides one thing per soldier:
//   R1, R2  the reference: bcombat_fnc_cover_unled reads false for him, so he runs what the base runs
//   L       the leaderless cover, at the value of bcombat_leaderless_cover given to the mission
// With _safe no leader can be hurt. LLF_ran counts how often a soldier of L was treated as leaderless.
// One line per event: D death, K ambusher killed, W a time without a living leader, C cover log, H what became of a noted hold,
// X seconds in an ambusher's view.
params ["_mission", "_range", "_mode", "_window", "_arms", "_value", ["_safe", false]];
private _walk = 8;
private _bearing = 35;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_cover = true;
bcombat_allowed_groups = [grpNull];
bcombat_leaderless_cover = _value;
LLF_unled = bcombat_fnc_cover_unled;
LLF_ran = 0;
bcombat_fnc_cover_unled = {
	private _r = ((_this select 0) getVariable ["LLF_new", false]) && { _this call LLF_unled };
	if (_r) then { LLF_ran = LLF_ran + 1; };
	_r
};
LLF_fields = [];
LLF_say = {
	params ["_tag", "_f", "_text"];
	diag_log text format ["[LLF] %1 %2 %3 %4 %5", _tag, LLF_mission, _f get "l", _f get "arm", _text];
};
LLF_mission = _mission;
LLF_log = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	_this call LLF_log;
	params ["_u", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];
	private _id = _u getVariable "LLF_id";
	if (_activity != "cover" || { isNil "_id" }) exitWith {};
	private _f = LLF_fields select (_id select 0);
	if (_f get "t0" < 0) exitWith {};
	private _led = alive leader _u;
	["C", _f, format ["%1 %2 led=%3 lead=%4 cmd=%5 speed=%6 | %7 | %8 | %9", (time - (_f get "t0")) toFixed 2, _id select 1, _led, _u == leader _u, currentCommand _u,
		(vectorMagnitude velocity _u) toFixed 1, _phase, _outcome, _reason]] call LLF_say;
	if (_phase != "holding") exitWith {};
	{
		[{
			params ["_u", "_f", "_id", "_at", "_led", "_t", "_after"];
			["H", _f, format ["%1 %2 led=%3 after=%4 alive=%5 off=%6 claim=%7 ledNow=%8 cap=%9 cmd=%10", _t toFixed 2, _id select 1, _led, _after, alive _u,
				(_u distance2D _at) toFixed 1, [_u, "move"] call bcombat_fnc_owner_holds, alive leader _u, getForcedSpeed _u, currentCommand _u]] call LLF_say;
		}, [_u, _f, _id, getPosATL _u, _led, time - (_f get "t0"), _x], _x] call CBA_fnc_waitAndExecute;
	} forEach [1, 5];
};

for "_l" from 0 to 8 do {
	private _arm = _arms select ((_mission + _l) mod (count _arms));
	private _pos0 = [900 + 2900 * (_l mod 3) + 60 * (_mission mod 4), 900 + 2900 * floor (_l / 3), 0];
	private _g = createGroup [west, true];
	bcombat_allowed_groups pushBack _g;
	private _f = createHashMapFromArray [["l", _l], ["arm", _arm], ["pos0", _pos0], ["g", _g], ["amb", []], ["t0", -1], ["next", 0], ["last", -1],
		["seen", 0], ["seenGap", 0], ["gap", -1], ["gapEnd", -99]];
	private _team = [];
	{
		private _p = _pos0 vectorAdd _x;
		private _u = _g createUnit [["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"], _p, [], 0, "NONE"];
		_u setVariable ["LLF_id", [_l, _forEachIndex]];
		_u setVariable ["LLF_new", _arm select [0, 1] == "L"];
		_u setPosATL _p;
		_u setDir 0;
		_u allowDamage false;
		_u allowFleeing 0;
		_u addEventHandler ["Killed", {
			private _id = (_this select 0) getVariable "LLF_id";
			private _f = LLF_fields select (_id select 0);
			["D", _f, format ["%1 %2 lead=%3", (time - (_f get "t0")) toFixed 2, _id select 1, leader (_f get "g") == _this select 0]] call LLF_say;
		}];
		_team pushBack _u;
	} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]];
	_f set ["team", _team];
	_g setBehaviour "AWARE";
	_g setCombatMode _mode;
	_g setFormation "WEDGE";
	LLF_fields pushBack _f;
	sleep 0.05;
};
sleep 1.5;
{ if !([(_x get "team") select 0] call bcombat_fnc_is_active) then { ["a squad is not bCombat's"] call BCT_fail; }; } forEach LLF_fields;
private _start = time;
{ ((_x get "g") addWaypoint [(_x get "pos0") vectorAdd [0, 1400, 0], 0]) setWaypointType "MOVE"; } forEach LLF_fields;
sleep (_walk - 5);
{ _x set ["spot", (leader (_x get "g")) getPos [_range, _bearing]]; } forEach LLF_fields;
sleep (_start + _walk - time);
private _frame0 = diag_frameNo;
private _tick0 = diag_tickTime;
{
	private _f = _x;
	isNil {
		private _team = _f get "team";
		private _spot = _f get "spot";
		{
			(createVehicle ["Land_CncBarrier_F", (_x getPos [6, _bearing]) getPos [1.5, _bearing + 90], [], 0, "CAN_COLLIDE"]) setDir _bearing;
		} forEach _team;
		private _ag = createGroup [east, true];
		for "_k" from 0 to 2 do {
			private _p = _spot getPos [6 * (_k - 1), _bearing + 90];
			private _u = _ag createUnit ["BCT_O_Soldier_F", _p, [], 0, "NONE"];
			_u setVariable ["LLF_field", _f get "l"];
			_u addEventHandler ["Killed", {
				private _f = LLF_fields select ((_this select 0) getVariable "LLF_field");
				["K", _f, (time - (_f get "t0")) toFixed 2] call LLF_say;
			}];
			_u allowFleeing 0;
			_u disableAI "PATH";
			_u setPosATL [_p select 0, _p select 1, 0];
			_u setDir (_bearing + 180);
			_u setSkill 0.3;
			_u setSkill ["aimingAccuracy", 0.15];
			{ _u reveal [_x, 4] } forEach _team;
			(_f get "amb") pushBack _u;
		};
		_ag setBehaviour "COMBAT";
		_ag setCombatMode "RED";
		{ _x allowDamage !(_safe && { _x == leader _x }) } forEach _team;
		_f set ["t0", time];
		_f set ["last", time];
	};
	sleep 0.06;
} forEach LLF_fields;
// The times without a leader every frame, the views of one field a frame.
LLF_gapClose = {
	params ["_f"];
	["W", _f, format ["%1 %2 %3 %4", ((_f get "gap") - (_f get "t0")) toFixed 2, (time - (_f get "t0")) toFixed 2, _f get "gapLiving", alive leader (_f get "g")]] call LLF_say;
	_f set ["gap", -1];
	_f set ["gapEnd", time];
};
LLF_tick = {
	{
		private _f = _x;
		private _living = { alive _x } count (_f get "team");
		private _led = alive leader (_f get "g");
		if (!_led && { _living > 0 } && { _f get "gap" < 0 }) then { _f set ["gap", time]; _f set ["gapLiving", _living]; };
		if ((_led || { _living == 0 }) && { _f get "gap" >= 0 }) then { [_f] call LLF_gapClose; };
	} forEach LLF_fields;
	// The most overdue field first.
	private _due = -1;
	private _late = 0.25;
	{ if (time - (_x get "last") > _late) then { _due = _forEachIndex; _late = time - (_x get "last"); }; } forEach LLF_fields;
	if (_due < 0) exitWith {};
	private _f = LLF_fields select _due;
	private _dt = time - (_f get "last");
	_f set ["last", time];
	private _amb = (_f get "amb") select { alive _x };
	private _seen = {
		private _u = _x;
		alive _u && { _amb findIf { ([_x, "VIEW", _u] checkVisibility [eyePos _x, aimPos _u]) > 0.5 } >= 0 }
	} count (_f get "team");
	_f set ["seen", (_f get "seen") + _seen * _dt];
	if (_f get "gap" >= 0 || { time - (_f get "gapEnd") < 5 }) then { _f set ["seenGap", (_f get "seenGap") + _seen * _dt]; };
};
private _pfh = [{ call LLF_tick; }, 0] call CBA_fnc_addPerFrameHandler;
sleep _window;
[_pfh] call CBA_fnc_removePerFrameHandler;
{
	if (_x get "gap" >= 0) then { [_x] call LLF_gapClose; };
	["X", _x, format ["%1 %2 living=%3 ambushers=%4", (_x get "seen") toFixed 1, (_x get "seenGap") toFixed 1, { alive _x } count (_x get "team"), { alive _x } count (_x get "amb")]] call LLF_say;
} forEach LLF_fields;
diag_log text format ["[LLF] PERF %1 fps=%2 leaderless=%3", _mission, ((diag_frameNo - _frame0) / (diag_tickTime - _tick0)) toFixed 1, LLF_ran];
true
