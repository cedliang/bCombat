// Does a soldier fire during a driven step, by his own decision?
// One rifleman a lane and an enemy 60 m ahead whom he finds himself: nothing is revealed to him, nobody tells him to fire.
// The enemy stands, cannot be hurt and does nothing. Once the soldier has fired four rounds and stands in the stop of his
// stance he is driven: MOVE off, the stride asked for and queued once more behind itself, the stop three seconds later.
// TARGET and AUTOTARGET stay his. How he is driven, the last word of a cell:
//   "off"   MOVE off, the stride and the same queued once behind it, the stop after 3 s
//   "on"    the same with MOVE left on
//   "long"  MOVE off, the stride queued three times behind itself, the stop after 8 s: does he fire in a later cycle?
//   "switch"  as "off", and the stop by switchMove: is he ready to fire sooner?
//   "action"  MOVE off, the stride asked for as the walk's own action (WalkL, WalkR, WalkB) again and again
//   "trigger" as "off", and while the stride plays his trigger is pulled (forceWeaponFire) three times a second whenever his
//             own barrel lies within SC_near degrees of the enemy he sees. He aims; only the finger is the script's
//   "walk"    MOVE left on, no animation: a moveTo 4 m to the stride's side under his STOP, with forceWalk. Arma moves him
// Controls, in the place of the stride: "none" is not driven and kept where he is with PATH off, "moveoff" has MOVE off
// from the moment the others are driven and no animation.
// Records, read by read.py:
//   F <n> stance anim rep drive | seconds until his fourth round | stop asked s | end right ahead turn | weapon, rounds left
//   B <n> his barrel's angle off the enemy, deg, every 0.1 s: t,deg
//   R <n> rows, one a round: t from the order, the number of the animation he was in, 1 if the round struck the enemy
//   P <n> the trace, as in survey.sqf
if (isNil "SC_reps") then { SC_reps = 6; };
if (isNil "SC_range") then { SC_range = 60; };
if (isNil "SC_class") then { SC_class = "B_Soldier_F"; };
if (isNil "SC_drives") then { SC_drives = ["off"]; };
if (isNil "SC_near") then { SC_near = 1.5; };
if (isNil "SC_strides") then {
	SC_strides = [
		["stand", ["none", "moveoff", "AmovPercMwlkSrasWrflDl", "AmovPercMwlkSrasWrflDr", "AmovPercMwlkSrasWrflDb", "AmovPercMtacSrasWrflDl", "AmovPercMtacSrasWrflDr", "AmovPercMtacSrasWrflDb", "AmovPercMrunSrasWrflDl", "AmovPercMrunSrasWrflDb"]],
		["kneel", ["none", "moveoff", "AmovPknlMwlkSrasWrflDl", "AmovPknlMwlkSrasWrflDr", "AmovPknlMwlkSrasWrflDb", "AmovPknlMtacSrasWrflDl", "AmovPknlMtacSrasWrflDr", "AmovPknlMtacSrasWrflDb", "AmovPknlMrunSrasWrflDl", "AmovPknlMrunSrasWrflDb"]],
		["prone", ["none", "moveoff", "AmovPpneMrunSlowWrflDl", "AmovPpneMrunSlowWrflDr", "AmovPpneMrunSlowWrflDb", "AmovPpneMsprSlowWrflDl"]]
	];
};
private _cells = [];
{
	_x params ["_stance", "_anims"];
	{
		private _a = _x;
		{ private _d = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _a, _r, _d]; }; } forEach ([SC_drives, ["off"]] select (_a in ["none", "moveoff"]));
	} forEach _anims;
} forEach SC_strides;
_cells = _cells select { ((_x select 2) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL fire cells=%1 reps=%2 range=%3 class=%4", count _cells, SC_reps, SC_range, SC_class] call SC_log;

SC_fired = {
	params ["_u"];
	private _rec = _u getVariable "SC_rec";
	if (isNil "_rec") exitWith {};
	private _anim = toLowerANSI (animationState _u);
	private _n = SC_names getOrDefaultCall [_anim, { count SC_names }, true];
	private _shot = [time, _n, 0];
	(_rec get "shots") pushBack _shot;
	// A full magazine after every round: no trial is cut by a reload.
	_u setAmmo [_this select 1, 30];
	private _round = _this select 6;
	if (!isNull _round) then { _round setVariable ["SC_shot", _shot]; };
};
SC_struck = {
	params ["_target", "_shooter", "_round"];
	private _shot = _round getVariable "SC_shot";
	if (!isNil "_shot") then { _shot set [2, 1]; };
};

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance", "_anim", "_rep", "_drive"];
	private _u = [_at, 0, _stance, "RED", SC_class] call SC_soldier;
	if (_anim == "none") then { _u disableAI "PATH"; };
	private _e = [east, _at vectorAdd [0, SC_range, 0]] call BCT_spawnUnit;
	_e setPosATL (_at vectorAdd [0, SC_range, 0]);
	_e setDir 180;
	_e allowDamage false;
	_e setUnitPos "UP";
	{ _e disableAI _x; } forEach ["MOVE", "TARGET", "AUTOTARGET", "FSM", "PATH", "COVER", "SUPPRESSION"];
	(group _e) setCombatMode "BLUE";
	_e setCaptive false;
	SC_units append [_u, _e];
	private _rec = createHashMapFromArray [["u", _u], ["e", _e], ["n", _n], ["cell", _cell], ["phase", 0], ["born", time], ["shots", []],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["wait", random 0.4]];
	_u setVariable ["SC_rec", _rec];
	_u addEventHandler ["Fired", { _this call SC_fired }];
	_e addEventHandler ["HitPart", { (_this select 0) call SC_struck }];
	_rec
};

// How far his barrel points off the enemy's middle, in degrees.
SC_off = {
	params ["_u", "_e"];
	private _w = _u weaponDirection (currentWeapon _u);
	if (_w isEqualTo [0, 0, 0]) exitWith { 180 };
	acos (((vectorNormalized _w) vectorDotProduct (vectorNormalized ((aimPos _e) vectorDiff (eyePos _u)))) min 1 max -1)
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["", "_anim", "", "_drive"];
	private _stopAt = [3, 8] select (_drive == "long");
	if ((_rec get "phase") > 0 && { time - (_rec getOrDefault ["barrelAt", 0]) >= 0.1 }) then {
		_rec set ["barrelAt", time];
		(_rec getOrDefault ["barrel", [], true]) pushBack (format ["%1,%2", (time - (_rec get "t0")) toFixed 2, ([_u, _rec get "e"] call SC_off) toFixed 1]);
	};
	switch (_rec get "phase") do {
		case 0: {
			if (count (_rec get "shots") < 4) exitWith {
				if (time - (_rec get "born") > 40) then { _rec set ["done", true]; _rec set ["failed", "never fired four rounds"]; };
			};
			if (isNil { _rec get "ready" }) then { _rec set ["ready", time]; };
			if (time - (_rec get "ready") < 1 + (_rec get "wait")) exitWith {};
			if (toLowerANSI (animationState _u) != (_rec get "stop")) exitWith {
				if (time - (_rec get "ready") > 15) then { _rec set ["done", true]; _rec set ["failed", "fires from " + animationState _u]; };
			};
			_rec set ["engaged", (_rec get "ready") - (_rec get "born")];
			[_u, _rec] call SC_traceStart;
			if (_anim != "none" && { !(_drive in ["on", "walk"]) }) then { _u disableAI "MOVE"; };
			if !(_anim in ["none", "moveoff"]) then {
				private _way = _anim select [count _anim - 1];
				switch (_drive) do {
					case "action": { _rec set ["action", "Walk" + toUpperANSI _way]; _u playActionNow (_rec get "action"); };
					case "walk": {
						private _side = (getDir _u) + ([-90, 90, 180] select (["l", "r", "b"] find _way));
						_u forceWalk true;
						_u moveTo (ASLToATL ((getPosASL _u) vectorAdd [4 * sin _side, 4 * cos _side, 0]));
					};
					default {
						_u playMoveNow _anim;
						_u playMove _anim;
						if (_drive == "long") then { _u playMove _anim; _u playMove _anim; };
					};
				};
			};
			_rec set ["phase", 1];
		};
		case 1: {
			[_u, _rec] call SC_trace;
			if (_drive == "action" && { toLowerANSI (animationState _u) == (_rec get "stop") } && { time - (_rec getOrDefault ["asked", -9]) > 0.5 }) then { _rec set ["asked", time]; _u playActionNow (_rec get "action"); };
			if (_drive == "trigger" && { toLowerANSI (animationState _u) == toLowerANSI _anim } && { time - (_rec getOrDefault ["pulled", -9]) > 0.33 } && { ([_u, _rec get "e"] call SC_off) < SC_near }) then {
				_rec set ["pulled", time];
				_u forceWeaponFire [currentMuzzle _u, "Single"];
			};
			if (time - (_rec get "t0") >= _stopAt) then {
				if !(_anim in ["none", "moveoff"]) then {
					switch (_drive) do {
						case "switch": { _u switchMove (_rec get "stop"); };
						case "walk": { doStop _u; _u forceWalk false; };
						default { _u playMoveNow (_rec get "stop"); };
					};
				};
				_rec set ["brake", time - (_rec get "t0")];
				_rec set ["phase", 2];
			};
		};
		case 2: {
			[_u, _rec] call SC_trace;
			if (time - (_rec get "t0") >= _stopAt + 3.5) then { _u enableAI "MOVE"; _rec set ["done", true]; };
		};
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_anim", "_rep", "_drive"];
	if (isNil { _rec get "t0" }) exitWith { ["NOT %1 %2 %3 %4 %5 shots=%6 knows=%7", _rec get "n", _stance, _anim, _rep, _rec getOrDefault ["failed", "unfinished in " + animationState _u], count (_rec get "shots"), _u knowsAbout (_rec get "e")] call SC_log; };
	private _rel = [_u, _rec] call SC_rel;
	["F %1 %2 %3 %4 %9 | %5 | %6 | %7 | %8", _rec get "n", _stance, _anim, _rep, (_rec get "engaged") toFixed 1, (_rec getOrDefault ["brake", -1]) toFixed 3,
		format ["%1 %2 %3", (_rel select 0) toFixed 2, (_rel select 1) toFixed 2, ([getDir _u, _rec get "dir0"] call SC_angle) toFixed 1],
		format ["%1 %2 %3", currentWeapon _u, _u ammo (currentWeapon _u), (_rec getOrDefault ["maxStep", 0]) toFixed 3], _drive] call SC_log;
	private _t0 = _rec get "t0";
	[format ["R %1", _rec get "n"], (_rec get "shots") apply { format ["%1,%2,%3", ((_x select 0) - _t0) toFixed 2, _x select 1, _x select 2] }] call SC_rows;
	[format ["P %1", _rec get "n"], _rec get "path"] call SC_rows;
	[format ["B %1", _rec get "n"], _rec getOrDefault ["barrel", []], 40] call SC_rows;
};

// 300 m between lanes: a soldier is to fight his own enemy and no other lane's.
[_cells, 96, 300, 24, _make, _tick, _report, 60, [500, 500, 0]] call SC_waves;
call SC_logNames;
true
