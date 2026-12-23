// What a stopped man accepts while his leader is dead and the engine has named no other. bCombat is off.
// Each squad: a leader, the man under test in a doStop, two free mates. The leader dies, a second later the man gets one
// order, and he is watched until the engine has named a new leader and 6 s beyond, 90 s at the most. Then he gets a
// doFollow to the new leader, the hand-back bCombat gives.
//   quiet    AWARE, nobody else about
//   combat   COMBAT, an enemy 120 m off whom they know, nobody may fire
//   apart    as combat, the leader 150 m from his men, behind a wall
// Orders: see _orders. "free" is a man in formation, never stopped.
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
private _was = bcombat_enable;
bcombat_enable = false;
private _orders = [
	["nothing", {}],
	["doFollow dead leader", { params ["_u", "_l"]; _u doFollow _l; }],
	["doFollow mate", { params ["_u", "", "_m"]; _u doFollow _m; }],
	["doFollow himself", { params ["_u"]; _u doFollow _u; }],
	["commandFollow mate", { params ["_u", "", "_m"]; _u commandFollow _m; }],
	["doMove", { params ["_u", "", "", "_to"]; _u doMove _to; }],
	["commandMove", { params ["_u", "", "", "_to"]; _u commandMove _to; }],
	["moveTo", { params ["_u", "", "", "_to"]; _u moveTo _to; }],
	["setDestination", { params ["_u", "", "", "_to"]; _u setDestination [_to, "LEADER PLANNED", true]; }],
	["free, doMove", { params ["_u", "", "", "_to"]; _u doMove _to; }],
	["free, doStop", { params ["_u"]; doStop _u; }],
	["free, moveTo", { params ["_u", "", "", "_to"]; _u moveTo _to; }],
	["free, PATH off", { params ["_u"]; _u disableAI "PATH"; }],
	["free, forceSpeed 0", { params ["_u"]; _u forceSpeed 0; }]
];
CM_deadLanes = [];
{
	private _scene = _x;
	private _all = [];
	private _lanes = [];
	{
		_x params ["_order", "_code"];
		for "_r" from 0 to 2 do {
			private _at = _base vectorAdd [400 * _r - 400, 260 * _forEachIndex, 0];
			private _g = createGroup [west, true];
			private _far = _scene == "apart";
			private _make = {
				private _u = _g createUnit ["B_Soldier_F", _this, [], 0, "CAN_COLLIDE"];
				_u setPosATL _this;
				_u allowFleeing 0;
				_all pushBack _u;
				_u
			};
			private _l = (_at vectorAdd [0, [10, 150] select _far, 0]) call _make;
			_g selectLeader _l;
			private _u = _at call _make;
			private _m = (_at vectorAdd [6, 0, 0]) call _make;
			(_at vectorAdd [-6, 0, 0]) call _make;
			_g setCombatMode "BLUE";
			_g setBehaviour (["COMBAT", "AWARE"] select (_scene == "quiet"));
			{ _x disableAI "PATH"; } forEach [_l];
			if (_scene != "quiet") then {
				private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _at vectorAdd [120, 60, 0], [], 0, "CAN_COLLIDE"];
				_e allowDamage false;
				_e disableAI "PATH";
				(group _e) setCombatMode "BLUE";
				_g reveal [_e, 4];
				_all pushBack _e;
			};
			if (_far) then {
				private _w = createVehicle ["Land_CncWall4_F", _at vectorAdd [0, 146, 0], [], 0, "CAN_COLLIDE"];
				_all pushBack _w;
			};
			_lanes pushBack createHashMapFromArray [["order", _order], ["code", _code], ["g", _g], ["l", _l], ["u", _u], ["m", _m], ["to", _at vectorAdd [0, -25, 0]],
				["took", ""], ["first", -1], ["moved", 0], ["named", -1], ["after", -1], ["mates", 0]];
		};
	} forEach _orders;
	sleep 8;
	isNil { { if ((_x get "order") select [0, 4] != "free") then { doStop (_x get "u"); }; } forEach _lanes; };
	sleep 4;
	private _t0 = 0;
	isNil {
		_t0 = time;
		{ (_x get "l") setDamage 1; } forEach _lanes;
	};
	sleep 1;
	isNil {
		{
			_x set ["was", currentCommand (_x get "u")];
			_x set ["from", getPosATL (_x get "u")];
			_x set ["matesFrom", getPosATL (_x get "m")];
			if (alive leader (_x get "g")) then { _x set ["early", true]; };
			[_x get "u", _x get "l", _x get "m", _x get "to"] call (_x get "code");
			_x set ["now", currentCommand (_x get "u")];
		} forEach _lanes;
	};
	private _ordered = time;
	private _end = time + 90;
	waitUntil {
		sleep 0.1;
		{
			private _u = _x get "u";
			private _d = _u distance2D (_x get "from");
			if ((_x get "named") < 0) then {
				_x set ["moved", _d max (_x get "moved")];
				_x set ["mates", ((_x get "m") distance2D (_x get "matesFrom")) max (_x get "mates")];
				if (time - _ordered > 0.5 && { (_x get "took") == "" }) then { _x set ["took", currentCommand _u + "."]; };
				if (_d > 1 && { (_x get "first") < 0 }) then { _x set ["first", time - _ordered]; };
				if (alive leader (_x get "g")) then { _x set ["named", time - _t0]; _x set ["then", currentCommand _u]; _x set ["at", getPosATL _u]; };
			} else {
				if (time - _t0 - (_x get "named") < 6) then { _x set ["after", _u distance2D (_x get "at")]; };
			};
		} forEach _lanes;
		time > _end || { _lanes findIf { (_x get "named") < 0 || { time - _t0 - (_x get "named") < 6 } } < 0 }
	};
	isNil { { private _u = _x get "u"; _x set ["fresh", getPosATL _u]; _u doFollow leader (_x get "g"); _x set ["back", currentCommand _u]; } forEach _lanes; };
	sleep 3;
	{
		["%1 | %2 | command before %3, at once %4, after 0.5 s %5 | before the promotion: moved %6 m, first step after %7 s, mate moved %8 m | new leader after %9 s%10%11",
			_scene, _x get "order", _x get "was", _x get "now", _x get "took", (_x get "moved") toFixed 1, (_x get "first") toFixed 1, (_x get "mates") toFixed 1,
			(_x get "named") toFixed 1, format [", command then %1, moved %2 m in the next 6 s%3", _x getOrDefault ["then", "-"], (_x get "after") toFixed 1, ["", ", named before the order"] select ("early" in _x)], format ["; doFollow then: %1, after 3 s %2", _x get "back", currentCommand (_x get "u")]] call CM_say;
	} forEach _lanes;
	{ deleteVehicle _x; } forEach _all;
	sleep 3;
} forEach ["quiet", "combat", "apart"];
["fps %1", diag_fps toFixed 0] call CM_say;
bcombat_enable = _was;
["dead_leader"] call CM_reply;
