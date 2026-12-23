// What this engine offers, asked of the engine itself: every script command whose name bears on firing, aiming or
// targets, with its operand types (supportInfo), and which candidate screens hide a man without stopping bullets.
private _all = supportInfo "";
{
	if ((toLowerANSI _x) regexMatch ".*(suppress|fire|shoot|dotarget|dowatch|commandtarget|commandwatch|aimed|aimpos|getattacktarget|selectweapon|lookat|glanceat|targetknowledge|gethidefrom).*") then {
		diag_log text format ["[UF] command %1", _x];
	};
} forEach _all;
// Screens: a man 100 m away, the object 3 m in front of him.
private _o = [2000, 2000, 0];
private _s = (createGroup [west, true]) createUnit ["B_Soldier_F", _o, [], 0, "CAN_COLLIDE"];
private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _o vectorAdd [0, 100, 0], [], 0, "CAN_COLLIDE"];
{ _x disableAI "ALL"; _x allowDamage false; _x switchMove "" } forEach [_s, _e];
_s setDir 0; _e setDir 180;
private _try = {
	params ["_name", "_objs"];
	sleep 1.5;
	private _from = eyePos _s;
	private _res = [];
	{
		_res pushBack ([[_s, "VIEW", _e] checkVisibility [_from, _x], [_s, "FIRE", _e] checkVisibility [_from, _x]] apply { _x toFixed 2 });
	} forEach [eyePos _e, aimPos _e, (getPosASL _e) vectorAdd [0, 0, 0.3]];
	diag_log text format ["[UF] screen name=%1 made=%2 view/fire at eyes, chest, shin=%3", _name, _objs apply { !isNull _x }, _res];
	{ deleteVehicle _x } forEach _objs;
};
["none", []] call _try;
{
	private _w = createVehicle [_x, _o vectorAdd [0, 97, 0], [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	[_x, [_w]] call _try;
} forEach ["Land_CncWall4_F", "Land_CncBarrier_F", "Land_BagFence_Long_F", "CamoNet_BLUFOR_F", "Land_Stone_4m_F", "Land_HBarrier_5_F", "Land_Mil_WallBig_4m_F"];
{
	private _w = createSimpleObject [_x, AGLToASL (_o vectorAdd [0, 97, 0])];
	[_x, [_w]] call _try;
} forEach [
	"a3\plants_f\Bush\b_ficusC2s_F.p3d", "a3\plants_f\Bush\b_ficusC1s_F.p3d", "a3\plants_f\Bush\b_arundoD2s_F.p3d", "a3\plants_f\Bush\b_neriumO2d_F.p3d",
	"a3\plants_f\Bush\b_ficusC2d_F.p3d", "a3\plants_f\Tree\t_FicusB2s_F.p3d"
];
private _smoke = [-5, -2, 1, 4] apply { createVehicle ["SmokeShell", _o vectorAdd [_x, 90, 0.2], [], 0, "CAN_COLLIDE"] };
{
	sleep _x;
	diag_log text format ["[UF] screen name=smoke after=%1 view=%2 fire=%3", _x, ([_s, "VIEW", _e] checkVisibility [eyePos _s, eyePos _e]) toFixed 2, ([_s, "FIRE", _e] checkVisibility [eyePos _s, eyePos _e]) toFixed 2];
} forEach [3, 5, 7, 10];
{ deleteVehicle _x } forEach (_smoke + [_s, _e]);
true
