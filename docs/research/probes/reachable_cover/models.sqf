// Inventory physical wall controls entirely in the disposable VR mission.
private _kinds = [
    "Land_CncWall4_F","Land_Stone_8m_F","Land_Mil_WallBig_4m_F","Land_Mil_WallBig_2m_F",
    "Land_HBarrier_5_F","Land_HBarrierWall4_F","Land_CncWall1_F","Land_BagFence_Long_F",
    "Land_Wall_IndCnc_4_F","Land_ConcreteWall_01_m_4m_F","Land_SlumWall_01_s_4m_F",
    "Land_Stone_4m_F","Land_Net_Fence_4m_F","Land_TinWall_4m_F","Land_Castle_01_wall_10m_F",
    "Land_HBarrier_3_F","Land_i_Stone_Shed_V1_F"
];
private _objects = [];
{
    private _p = [3000+_forEachIndex*50,3100,0];
    if !(isClass (configFile >> "CfgVehicles" >> _x)) then {
        RC_rows pushBack ["absent",_x];
        continue
    };
    private _w = createVehicle [_x,_p,[],0,"CAN_COLLIDE"];
    _w setDir 90;
    _w setPosATL _p;
    _objects pushBack _w;
} forEach _kinds;
sleep 3;
{
    private _wall = _x;
    private _p = getPosASL _wall;
    private _planes = [];
    {
        private _h = _x;
        _planes pushBack ([-1.5,-0.65,0,0.65,1.5] apply {
            private _hits = lineIntersectsSurfaces [_p vectorAdd [-3,_x,_h],_p vectorAdd [3,_x,_h],objNull,objNull,true,1,"GEOM"];
            _hits findIf { _x select 2 == _wall || { _x select 3 == _wall } } >= 0
        });
    } forEach [0.60,1,1.35];
    RC_rows pushBack ["model",typeOf _wall,boundingBoxReal [_wall,"FireGeometry"],boundingBoxReal [_wall,"Geometry"],_planes];
} forEach _objects;
[_objects] call BCT_cleanup;
true
