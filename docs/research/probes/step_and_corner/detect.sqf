// Recognising a corner by rays: corner.sqf's SCC_find on the four lanes, and round houses, walls and rocks.
// Nobody moves. One soldier stands by as the body the rays leave out.
//   C kind mirror threat stance | the place asked from, in the lane's frame | corners found | for each: side, kind, what is
//     missing or ok, anchor x y, out x y, room m, angle deg, rays | of 5 by 3 or 4 places of a body at the anchor those the
//     threat can reach, does the place out see the threat | ms the call took
//   B class | the threat's bearing | places asked from | places with a corner | corners (anchors more than 0.4 m apart)
//     | of them corner, end, edge | their angles | corners whose anchor the threat can reach, corners whose place out does
//     not see | ms a call: median, worst | rays a call: median
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_range") then { SC_range = 40; };
if (isNil "SC_classes") then {
	SC_classes = ["Land_Cargo20_grey_F", "Land_VR_Block_05_F", "Land_Wall_IndCnc_4_F", "Land_CncWall4_F", "Land_City_8m_F", "Land_Stone_8m_F", "Land_HBarrier_5_F", "Land_HBarrierWall4_F",
		"Land_i_Stone_Shed_V1_F", "Land_i_Garage_V1_F", "Land_i_House_Small_01_V1_F", "Land_i_House_Small_02_V1_F", "Land_i_House_Big_01_V1_F", "Land_i_Shop_01_V1_F",
		"Land_Cargo_House_V1_F", "Land_Slum_House02_F", "Land_Metal_Shed_F", "Land_u_Addon_02_V1_F", "Land_i_Stone_HouseSmall_V1_F", "Land_Kiosk_blueking_F", "Land_Chapel_Small_V1_F",
		"Land_Unfinished_Building_01_F", "Land_SharpStone_01", "Land_SharpStone_02", "Land_BluntStone_01", "Land_BluntStone_02", "Land_SharpRock_apart", "Land_BluntRock_apart",
		"Land_WoodenCrate_01_stack_x5_F", "CargoNet_01_box_F"];
};
private _u = [[900, 900, 0], 0, "kneel"] call SC_soldier;
SC_units pushBack _u;
private _fmt = { params ["_lane", "_p"]; if (_p isEqualTo []) then { "- -" } else { private _r = [_lane, _p] call SCL_rel; format ["%1 %2", (_r select 0) toFixed 2, (_r select 1) toFixed 2] } };

// --- the lanes
private _n = 0;
{
	_x params ["_kind", "_threats"];
	{
		private _mirror = _x;
		private _lane = [_kind, [1000 + 150 * _n, 1000, 0], _mirror] call SCL_build;
		_n = _n + 1;
		SC_things append (_lane get "things");
		sleep 0.2;
		{
			private _name = _x;
			private _threat = [_lane, _name, SC_range] call SCL_threat;
			{
				private _stance = _x;
				// Unscheduled, a stance at a time: a scheduled script is given three milliseconds of a frame.
				isNil {
				{
					private _lx = _x;
					{
						private _ly = _x;
						// The grid is laid out for a threat to the north; for the others it is turned with the threat.
						private _place = switch (_name) do {
							case "E": { [_lane, 0.1 + _ly, -2.5 - _lx] call SCL_at };
							case "W": { [_lane, 0.6 - _ly, -0.3 - _lx - 0.6] call SCL_at };
							default { [_lane, _lx, _ly] call SCL_at };
						};
						private _t = diag_tickTime;
						private _found = [_u, _place, _threat, _stance] call SCC_find;
						private _ms = (diag_tickTime - _t) * 1000;
						private _rows = _found apply {
							private _check = if ((_x getOrDefault ["anchor", []]) isEqualTo []) then { [-1, false] } else { [_u, _x, _threat, _stance] call SCC_check };
							format ["%1 %2 [%3] %4 %5 %6 %7 %8 | %9 %10", _x get "side", _x getOrDefault ["kind", "-"], [_x get "why", "ok"] select ((_x get "why") == ""),
								[_lane, _x getOrDefault ["anchor", []]] call _fmt, [_lane, _x getOrDefault ["out", []]] call _fmt, (_x getOrDefault ["room", -1]) toFixed 1,
								round (_x getOrDefault ["angle", -1]), _x getOrDefault ["rays", -1], _check select 0, _check select 1]
						};
						["C %1 %2 %3 %4 | %5 | %6 | %7 | %8", _kind, _mirror, _name, _stance, [_lane, _place] call _fmt, count _found, _rows joinString " ; ", _ms toFixed 2] call SC_log;
					} forEach [-0.5, -0.9, -1.5, -2.2];
				} forEach [-1.5, -1.0, -0.6, -0.3, 0.0, 0.3];
				};
			} forEach ["kneel", "stand"];
		} forEach _threats;
	} forEach [1, -1];
} forEach [["corner", ["N"]], ["crate", ["N", "E"]], ["jog", ["W"]], ["wall", ["N"]], ["open", ["N"]]];

// --- houses, walls and rocks
{
	private _class = _x;
	if !(isClass (configFile >> "CfgVehicles" >> _class)) then { continue; };
	private _at = [1000 + 60 * _forEachIndex, 1300, 0];
	private _o = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
	_o setDir 0;
	_o setPosATL _at;
	SC_things pushBack _o;
	sleep 0.3;
	(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx"];
	// Places 0.8 m outside the box, a metre apart along its outline.
	private _ring = [];
	private _x0 = (_mn select 0) - 0.8;
	private _x1 = (_mx select 0) + 0.8;
	private _y0 = (_mn select 1) - 0.8;
	private _y1 = (_mx select 1) + 0.8;
	for "_px" from _x0 to _x1 step 1 do { _ring pushBack [_px, _y0]; _ring pushBack [_px, _y1]; };
	for "_py" from (_y0 + 1) to (_y1 - 1) step 1 do { _ring pushBack [_x0, _py]; _ring pushBack [_x1, _py]; };
	{
		private _bearing = _x;
		private _threat = (getPosASL _o) vectorAdd [60 * sin _bearing, 60 * cos _bearing, 0];
		_threat set [2, getTerrainHeightASL _threat];
		private _with = 0;
		private _anchors = [];
		private _kinds = [0, 0, 0];
		private _angles = [];
		private _bad = [0, 0];
		private _times = [];
		private _costs = [];
		isNil {
		{
			private _place = _o modelToWorldWorld [_x select 0, _x select 1, 0];
			_place set [2, getTerrainHeightASL _place];
			private _t = diag_tickTime;
			private _r0 = SCC_rays;
			private _found = ([_u, _place, _threat, "kneel"] call SCC_find) select { (_x get "why") == "" };
			_times pushBack ((diag_tickTime - _t) * 1000);
			_costs pushBack (SCC_rays - _r0);
			if (_found isNotEqualTo []) then { _with = _with + 1; };
			{
				private _cand = _x;
				private _anchor = _cand get "anchor";
				if ((_anchors findIf { (_x distance2D _anchor) < 0.4 }) < 0) then {
					_anchors pushBack _anchor;
					private _k = ["corner", "end", "edge"] find (_cand get "kind");
					_kinds set [_k, (_kinds select _k) + 1];
					_angles pushBack (round (_cand get "angle"));
					([_u, _cand, _threat, "kneel"] call SCC_check) params ["_seen", "_line"];
					if (_seen > 0) then { _bad set [0, (_bad select 0) + 1]; };
					if (!_line) then { _bad set [1, (_bad select 1) + 1]; };
				};
			} forEach _found;
		} forEach _ring;
		};
		_times sort true;
		_costs sort true;
		["B %1 | %2 | %3 | %4 | %5 | %6 | %7 | %8 | %9 %10 | %11", _class, _bearing, count _ring, _with, count _anchors, _kinds joinString " ", _angles joinString " ", _bad joinString " ",
			(_times select (floor ((count _times) / 2))) toFixed 2, (_times select -1) toFixed 2, _costs select (floor ((count _costs) / 2))] call SC_log;
	} forEach [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330];
} forEach SC_classes;
true
