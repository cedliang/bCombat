// What a wall ahead does to the lean. One soldier a lane at rest under a stop order, nobody to fire at, a cover SC_dists
// metres ahead of the middle of his body and both sides of it far away, with one of SC_weapons in his hands. He leans once by the
// transition, and a second after the leaned state shows it is written down how far his place and his eye have gone.
// SC_covers are tried with the first weapon alone.
//   Q <n> stance side cover weapon asked-m rep | the face as rays find it, at 0.5 m and at 1.2 m height (-1 none) | place: aside, ahead | eye:
//     aside, up | was the leaned state reached, s | weapon in hand, its length m
call compile preprocessFileLineNumbers "sc_tool.sqf";
if (isNil "SC_reps") then { SC_reps = 1; };
if (isNil "SC_dists") then { SC_dists = [0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.7]; };
if (isNil "SC_weapons") then { SC_weapons = ["arifle_MX_F", "hgun_PDW2000_F", "SMG_01_F", "arifle_MXC_F", "arifle_MXM_F", "LMG_Mk200_F", "LMG_Zafir_F", "srifle_LRR_F", "arifle_MX_F+muzzle_snds_H"]; };
if (isNil "SC_covers") then { SC_covers = ["Land_Wall_IndCnc_4_F", "Land_VR_Block_05_F", "Land_CncBarrier_F", "Land_BagFence_Long_F", "none"]; };
if (isNil "SC_stances") then { SC_stances = ["kneel", "stand"]; };
private _cells = [];
{
	private _stance = _x;
	{
		private _side = _x;
		{
			private _weapon = _x;
			private _covers = [[SC_covers select 0], SC_covers] select (_forEachIndex == 0);
			{ private _cover = _x; { private _d = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _side, _cover, _weapon, _d, _r]; }; } forEach SC_dists; } forEach _covers;
		} forEach SC_weapons;
	} forEach ["R", "L"];
} forEach SC_stances;
_cells = _cells select { ((_x select 5) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL leanwall cells=%1", count _cells] call SC_log;
// How long a weapon is: the longest side of its model.
SC_length = {
	params ["_class"];
	private _o = createSimpleObject [getText (configFile >> "CfgWeapons" >> _class >> "model"), [10, 10, 20]];
	(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx"];
	deleteVehicle _o;
	selectMax ((_mx vectorDiff _mn) apply { abs _x })
};
SC_lengths = createHashMap;
{ private _w = (_x splitString "+") select 0; SC_lengths set [_w, [_w] call SC_length]; } forEach SC_weapons;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance", "_side", "_cover", "_weapon", "_d"];
	private _u = [_at, 0, _stance] call SC_soldier;
	(_weapon splitString "+") params ["_w", ["_muzzle", ""]];
	if (_w != primaryWeapon _u) then {
		removeAllWeapons _u;
		private _mags = getArray (configFile >> "CfgWeapons" >> _w >> "magazines");
		_u addMagazines [_mags select 0, 3];
		_u addWeapon _w;
		_u selectWeapon _w;
	};
	if (_muzzle != "") then { _u addPrimaryWeaponItem _muzzle; };
	SC_units pushBack _u;
	if (_cover != "none") then {
		private _t = createVehicle [_cover, _at vectorAdd [0, 6, 0], [], 0, "CAN_COLLIDE"];
		(boundingBoxReal [_t, "Geometry"]) params ["_mn", "_mx"];
		// Its longer side across his way.
		private _across = ((_mx select 0) - (_mn select 0)) >= ((_mx select 1) - (_mn select 1));
		_t setDir ([90, 0] select _across);
		private _half = [((_mx select 0) - (_mn select 0)) / 2, ((_mx select 1) - (_mn select 1)) / 2] select _across;
		_t setPosATL (_at vectorAdd [0, _d + _half, 0]);
		_t enableSimulationGlobal false;
		SC_things pushBack _t;
	};
	createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time], ["reached", -1]]
};
private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_side"];
	switch (_rec get "phase") do {
		case 0: {
			if (([_u] call SCT_stance) != _stance || { vectorMagnitude velocity _u > 0.01 }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 14) then { _rec set ["done", true]; };
			};
			if (time - (_rec get "since") < 1.2) exitWith {};
			private _p = getPosASL _u;
			_rec set ["face", [0.5, 1.2] apply {
				private _a = _p vectorAdd [0, 0, _x];
				private _hits = lineIntersectsSurfaces [_a, _a vectorAdd [0, 4, 0], _u, objNull, true, 1, "GEOM", "FIRE"];
				if (_hits isEqualTo []) then { -1 } else { ((_hits select 0) select 0) distance _a }
			}];
			_rec set ["p0", _p];
			_rec set ["e0", eyePos _u];
			_rec set ["t1", time];
			if !([_u, _side] call SCT_lean_in) exitWith { _rec set ["done", true]; };
			_rec set ["phase", 1];
		};
		case 1: {
			if ((_rec get "reached") < 0) then {
				if (toLowerANSI (animationState _u) == (((SCT_leans get _stance) get _side) select 1)) then { _rec set ["reached", time - (_rec get "t1")]; _rec set ["at", time]; };
				if (time - (_rec get "t1") > 4) then { _rec set ["at", time]; _rec set ["phase", 2]; };
			} else { _rec set ["phase", 2]; };
		};
		case 2: {
			if (time - (_rec get "at") < 1) exitWith {};
			private _s = [-1, 1] select (_side == "R");
			private _d = (getPosASL _u) vectorDiff (_rec get "p0");
			private _e = (eyePos _u) vectorDiff (_rec get "e0");
			_rec set ["moved", [_s * (_d select 0), _d select 1, _s * (_e select 0), _e select 2]];
			_rec set ["done", true];
		};
	};
};
private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_side", "_cover", "_weapon", "_d", "_rep"];
	if (isNil { _rec get "moved" }) exitWith { ["NOT %1 %2 in %3", _rec get "n", _rec get "cell", animationState _u] call SC_log; };
	["Q %1 %2 %3 %4 %5 %6 %7 | %8 | %9 | %10 | %11", _rec get "n", _stance, _side, _cover, _weapon, _d, _rep, ((_rec get "face") apply { _x toFixed 2 }) joinString " ",
		((_rec get "moved") apply { _x toFixed 3 }) joinString " ", (_rec get "reached") toFixed 2, format ["%1 %2", currentWeapon _u, (SC_lengths getOrDefault [currentWeapon _u, -1]) toFixed 2]] call SC_log;
};
[_cells, 96, 20, 12, _make, _tick, _report, 25, SC_origin] call SC_waves;
true
