// The recogniser checked with bodies. detect.sqf asks the corners it finds with rays much like its own. Here a kneeling soldier is
// stood at the anchor and at the place out (by setPosASL: the scene builds a picture, nobody is moved in play), and the threat's
// eye casts the 63 rays of SCO_cells at him. One lane is one of SC_classes under one of SC_threats bearings, with the threat 60 m
// from its middle; up to two corners are taken, one with the open side on each hand. The threat is then moved from where the recogniser
// was told it is, across the line and along it, to see how much of an error in the believed place a corner forgives.
//   O <n> class bearing side kind | cells at the anchor | cells there with the threat at each of SC_moved (across, along) | cells at the
//     place out | how freely his eye there, and a point at his muzzle's height, see the threat's middle | degrees off his facing then
//     | leaned out from the anchor: does the recogniser say that he sees the threat (1 or 0), how freely his eye does, cells he shows,
//     how far his place and his eye went towards the open side, m, metres to the nearest solid thing ahead of him, the standoff
// At the end T: what a call of SCC_find costs in milliseconds, by diag_codePerformance, in front of a wall and in the open.
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_classes") then {
	SC_classes = ["Land_Cargo20_grey_F", "Land_VR_Block_05_F", "Land_Wall_IndCnc_4_F", "Land_CncWall4_F", "Land_City_8m_F", "Land_Stone_8m_F", "Land_HBarrier_5_F", "Land_HBarrierWall4_F",
		"Land_i_Stone_Shed_V1_F", "Land_i_Garage_V1_F", "Land_i_House_Small_01_V1_F", "Land_i_House_Small_02_V1_F", "Land_i_House_Big_01_V1_F", "Land_i_Shop_01_V1_F",
		"Land_Slum_House02_F", "Land_Metal_Shed_F", "Land_u_Addon_02_V1_F", "Land_i_Stone_HouseSmall_V1_F", "Land_Kiosk_blueking_F", "Land_Chapel_Small_V1_F",
		"Land_Unfinished_Building_01_F", "Land_SharpStone_01", "Land_SharpStone_02", "Land_BluntStone_02", "Land_SharpRock_apart", "Land_BluntRock_apart",
		"Land_WoodenCrate_01_stack_x5_F", "CargoNet_01_box_F"];
};
if (isNil "SC_threats") then { SC_threats = [0, 45, 90, 135, 180, 225, 270, 315]; };
if (isNil "SC_moved") then { SC_moved = [[1, 0], [-1, 0], [2, 0], [-2, 0], [4, 0], [-4, 0], [8, 0], [-8, 0], [0, -20], [0, 20]]; };
if (isNil "SC_stance") then { SC_stance = "kneel"; };
private _cells = [];
{ private _class = _x; { _cells pushBack [_class, _x]; } forEach SC_threats; } forEach SC_classes;
["PANEL bodies cells=%1 stance=%2 moved=%3", count _cells, SC_stance, SC_moved] call SC_log;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_class", "_bearing"];
	private _o = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
	_o setDir 0;
	_o setPosATL _at;
	SC_things pushBack _o;
	private _men = [-1, 1] apply { private _u = [_at vectorAdd [_x * 3, -30, 0], 0, SC_stance] call SC_soldier; { _u disableAI _x; } forEach ["TARGET", "AUTOTARGET", "FSM", "PATH"]; SC_units pushBack _u; _u };
	private _threat = _at vectorAdd [60 * sin _bearing, 60 * cos _bearing, 0];
	_threat set [2, getTerrainHeightASL _threat];
	createHashMapFromArray [["u", _men select 0], ["men", _men], ["n", _n], ["cell", _cell], ["o", _o], ["threat", _threat], ["phase", 0], ["born", time], ["turn", diag_frameNo + 60 + (_n mod 60) * 3], ["found", []]]
};
SC_bodyCells = { params ["_u", "_threat"]; ([_u, _threat vectorAdd [0, 0, 1.6]] call SCO_cells) select 0 };
private _tick = {
	params ["_rec"];
	private _men = _rec get "men";
	private _threat = _rec get "threat";
	if (diag_frameNo < (_rec get "turn")) exitWith {};
	switch (_rec get "phase") do {
		// Asked from places round the outline, 0.8 m off it and 1.5 m apart, until a corner on each hand is found.
		case 0: {
			if ((_men findIf { ([_x] call SCT_stance) != SC_stance }) >= 0) exitWith { if (time - (_rec get "born") > 20) then { _rec set ["done", true]; }; };
			private _o = _rec get "o";
			(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx"];
			private _ring = [];
			for "_px" from ((_mn select 0) - 0.8) to ((_mx select 0) + 0.8) step 1.5 do { _ring pushBack [_px, (_mn select 1) - 0.8]; _ring pushBack [_px, (_mx select 1) + 0.8]; };
			for "_py" from ((_mn select 1) + 0.7) to ((_mx select 1) - 0.7) step 1.5 do { _ring pushBack [(_mn select 0) - 0.8, _py]; _ring pushBack [(_mx select 0) + 0.8, _py]; };
			private _found = _rec get "found";
			{
				private _place = _o modelToWorldWorld [_x select 0, _x select 1, 0];
				_place set [2, getTerrainHeightASL _place];
				{ private _c = _x; if ((_c get "why") == "" && { (_found findIf { (_x get "side") == (_c get "side") }) < 0 }) then { _found pushBack _c; }; } forEach ([_men select 0, _place, _threat, SC_stance] call SCC_find);
				if (count _found >= 2) exitWith {};
			} forEach _ring;
			if (_found isEqualTo []) exitWith { _rec set ["done", true]; };
			{ private _u = _men select _forEachIndex; _u setPosASL (_x get "anchor"); _u setDir (_x get "facing"); _u doWatch (ASLToAGL (_threat vectorAdd [0, 0, 1.2])); } forEach _found;
			_rec set ["phase", 1];
			_rec set ["at", time];
		};
		case 1: {
			if (time - (_rec get "at") < 1.5) exitWith {};
			private _fwd = vectorNormalized ((_threat vectorDiff (getPosASL (_rec get "o"))) vectorMultiply 1);
			private _right = [_fwd select 1, -(_fwd select 0), 0];
			{
				private _u = _men select _forEachIndex;
				_x set ["hidden", [_u, _threat] call SC_bodyCells];
				_x set ["moved", SC_moved apply { [_u, _threat vectorAdd (_right vectorMultiply (_x select 0)) vectorAdd (_fwd vectorMultiply (_x select 1))] call SC_bodyCells }];
				_u setDir (_x get "facing");
				private _side = _right vectorMultiply (_x get "side");
				_x set ["rest", [(getPosASL _u) vectorDotProduct _side, (eyePos _u) vectorDotProduct _side, _side]];
				_u playMoveNow (((SCT_leans get SC_stance) get (["L", "R"] select ((_x get "side") > 0))) select 0);
			} forEach (_rec get "found");
			_rec set ["phase", 3];
			_rec set ["at", time];
		};
		// Leaned out from the anchor, then stood at the place out.
		case 3: {
			if (time - (_rec get "at") < 1.5) exitWith {};
			{
				private _u = _men select _forEachIndex;
				_x set ["leaned", [[0, 1] select (_x get "lean"), ([_u, "VIEW"] checkVisibility [eyePos _u, _threat vectorAdd [0, 0, 1.2]]) toFixed 2, [_u, _threat] call SC_bodyCells,
					(((getPosASL _u) vectorDotProduct ((_x get "rest") select 2)) - ((_x get "rest") select 0)) toFixed 2, (((eyePos _u) vectorDotProduct ((_x get "rest") select 2)) - ((_x get "rest") select 1)) toFixed 2,
					(_x get "ahead") toFixed 2, _x get "face"]];
				_u playMoveNow (SCT_stops get SC_stance);
			} forEach (_rec get "found");
			_rec set ["phase", 4];
			_rec set ["at", time];
		};
		// The way back from a lean carries him along, so he is moved when it is over.
		case 4: {
			if (time - (_rec get "at") < 2.5) exitWith {};
			{ private _u = _men select _forEachIndex; _u setPosASL (_x get "out"); _u setDir (_x get "facing"); } forEach (_rec get "found");
			_rec set ["phase", 2];
			_rec set ["at", time];
		};
		case 2: {
			if (time - (_rec get "at") < 1.5) exitWith {};
			// He is to face the threat, as the tool would have him: where his eye lies beside his body depends on it.
			if (((_rec get "found") findIf { private _u = _men select ((_rec get "found") find _x); abs ([getDir _u, _x get "facing"] call SCT_angle) > 3 }) >= 0 && { time - (_rec get "at") < 6 }) exitWith {
				{ private _u = _men select _forEachIndex; _u setDir (_x get "facing"); } forEach (_rec get "found");
			};
			{
				private _u = _men select _forEachIndex;
				_x set ["off", [getDir _u, _x get "facing"] call SCT_angle];
				_x set ["shown", [_u, _threat] call SC_bodyCells];
				private _muzzle = (getPosASL _u) vectorAdd [0, 0, (SCC_body get SC_stance) select 2];
				_x set ["sees", [eyePos _u, _muzzle] apply { [_u, "VIEW"] checkVisibility [_x, _threat vectorAdd [0, 0, 1.2]] }];
			} forEach (_rec get "found");
			_rec set ["done", true];
		};
	};
};
private _report = {
	params ["_rec"];
	(_rec get "cell") params ["_class", "_bearing"];
	if ((_rec get "found") isEqualTo [] || { (_rec get "phase") != 2 }) exitWith { ["O %1 %2 %3 none", _rec get "n", _class, _bearing] call SC_log; };
	{
		["O %1 %2 %3 %4 %5 | %6 | %7 | %8 | %9 | %10 | %11", _rec get "n", _class, _bearing, _x get "side", _x get "kind", _x get "hidden", (_x get "moved") joinString " ", _x get "shown", ((_x get "sees") apply { _x toFixed 2 }) joinString " ", (_x get "off") toFixed 1, (_x get "leaned") joinString " "] call SC_log;
	} forEach (_rec get "found");
};
[_cells, 56, 170, 16, _make, _tick, _report, 40, [600, 600, 0]] call SC_waves;

// What a call costs.
private _lane = ["corner", [1000, 1000, 0], 1] call SCL_build;
SC_u = [[1010, 960, 0], 0, "kneel"] call SC_soldier;
SC_units pushBack SC_u;
sleep 2;
SC_place = [_lane, -0.6, -1.1] call SCL_at;
SC_threat = [_lane, "N", 40] call SCL_threat;
{
	_x params ["_name", "_code"];
	private _r = diag_codePerformance [_code, 0, 500];
	["T %1 %2 ms, %3 calls", _name, (_r select 0) toFixed 3, _r select 1] call SC_log;
} forEach [
	["find-at-a-corner", { [SC_u, SC_place, SC_threat, "kneel"] call SCC_find }],
	["find-in-the-open", { [SC_u, [1200, 1000, 0], [1200, 1040, 0], "kneel"] call SCC_find }],
	["covered-at-the-anchor", { [SC_place, SC_threat, (SCC_body get "kneel") select 0, SC_u] call SCC_covered }],
	["one-ray", { [SC_place, SC_threat, SC_u] call SCC_hit }]
];
true
