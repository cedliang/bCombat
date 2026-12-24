// What the things a lane can be built from, and some houses and rocks, are to a ray: their size, and for a ray that runs
// at their middle from each of four sides at four heights, where it is stopped and which way the face it met looks.
// SC_classes are the classes; SC_like adds every class whose model's path holds one of its words.
//   O class | Geometry box: x y z min, x y z max | does it exist
//   H class height | for the sides N E S W and the detail GEOM VIEW FIRE: metres from the middle to the face, and by how many
//     degrees the face's normal is off the ray. "-" where the ray passed.
if (isNil "SC_classes") then {
	SC_classes = ["Land_Cargo20_grey_F", "Land_Cargo20_military_green_F", "Land_Cargo40_grey_F", "Land_Cargo10_grey_F", "Land_VR_Block_01_F", "Land_VR_Block_02_F",
		"Land_VR_Block_03_F", "Land_VR_Block_04_F", "Land_VR_Block_05_F", "Land_VR_CoverObject_01_stand_F", "Land_VR_CoverObject_01_standHigh_F",
		"Land_VR_CoverObject_01_kneel_F", "Land_VR_CoverObject_01_kneelHigh_F", "Land_VR_CoverObject_01_kneelLow_F", "Land_VR_Shape_01_cube_1m_F",
		"CargoNet_01_box_F", "Land_PaperBox_closed_F", "Land_Pallet_MilBoxes_F", "Land_WoodenCrate_01_stack_x5_F", "Land_WoodenCrate_01_stack_x3_F", "Land_CncWall4_F", "Land_CncWall1_F",
		"Land_Mil_WallBig_4m_F", "Land_Wall_IndCnc_4_F", "Land_CncBarrierMedium4_F", "Land_HBarrier_5_F", "Land_HBarrierWall4_F", "Land_HBarrier_Big_F", "Land_BagFence_Long_F",
		"Land_Stone_8m_F", "Land_City_8m_F", "Land_City2_8m_F", "Land_Wall_Tin_4", "Land_i_Stone_Shed_V1_F", "Land_i_Garage_V1_F", "Land_i_House_Small_01_V1_F",
		"Land_i_House_Small_02_V1_F", "Land_i_House_Big_01_V1_F", "Land_i_Shop_01_V1_F", "Land_Cargo_House_V1_F", "Land_Cargo_HQ_V1_F", "Land_Slum_House02_F",
		"Land_Metal_Shed_F", "Land_u_Addon_02_V1_F", "Land_i_Stone_HouseSmall_V1_F", "Land_i_Addon_03_V1_F", "Land_Shed_Small_F", "Land_Unfinished_Building_01_F",
		"Land_Offices_01_V1_F", "Land_Kiosk_blueking_F", "Land_FuelStation_Build_F", "Land_Chapel_Small_V1_F"];
};
if (isNil "SC_like") then { SC_like = ["rocks_f\sharp", "rocks_f\blunt", "rocks_f\limestone"]; };
{
	private _word = _x;
	private _found = (format ["getNumber (_x >> 'scope') >= 1 && { '%1' in toLowerANSI getText (_x >> 'model') }", _word]) configClasses (configFile >> "CfgVehicles");
	{ SC_classes pushBackUnique (configName _x); } forEach _found;
} forEach SC_like;
["PANEL shapes classes=%1", count SC_classes] call SC_log;
private _at = [1000, 1000, 0];
{
	private _class = _x;
	if !(isClass (configFile >> "CfgVehicles" >> _class)) then { ["O %1 | - | missing", _class] call SC_log; continue; };
	private _o = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
	_o setDir 0;
	_o setPosATL _at;
	sleep 0.3;
	(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx"];
	["O %1 | %2 %3 %4 %5 %6 %7 | %8", _class, (_mn select 0) toFixed 2, (_mn select 1) toFixed 2, (_mn select 2) toFixed 2, (_mx select 0) toFixed 2, (_mx select 1) toFixed 2, (_mx select 2) toFixed 2,
		getText (configFile >> "CfgVehicles" >> _class >> "model")] call SC_log;
	private _mid = getPosASL _o;
	{
		private _h = _x;
		private _row = [];
		{
			private _dir = _x;
			private _from = _mid vectorAdd [25 * sin _dir, 25 * cos _dir, _h];
			private _to = _mid vectorAdd [-25 * sin _dir, -25 * cos _dir, _h];
			{
				private _hits = lineIntersectsSurfaces [_from, _to, objNull, objNull, true, 1, _x, "NONE"];
				_hits = _hits select { (_x select 2) == _o };
				if (_hits isEqualTo []) then { _row pushBack "-"; } else {
					(_hits select 0) params ["_p", "_n"];
					private _ray = vectorNormalized (_to vectorDiff _from);
					_row pushBack (format ["%1/%2", ((_p distance2D _mid) * (if (((_p vectorDiff _mid) vectorDotProduct _ray) < 0) then { 1 } else { -1 })) toFixed 2, round (acos (((_n vectorDotProduct _ray) * -1) min 1 max -1))]);
				};
			} forEach ["GEOM", "VIEW", "FIRE"];
		} forEach [0, 90, 180, 270];
		["H %1 %2 | %3", _class, _h, _row joinString " "] call SC_log;
	} forEach [0.3, 0.9, 1.4, 1.8];
	deleteVehicle _o;
	sleep 0.1;
} forEach SC_classes;
true
