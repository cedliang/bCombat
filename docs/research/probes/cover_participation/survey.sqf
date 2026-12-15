// Characterise screen silhouettes and server-side pose landmarks before placing actors.
private _objects = [];
{
    private _p = [2800+_forEachIndex*25,3000,0];
    if !(isClass (configFile >> "CfgVehicles" >> _x)) then {
        CP_rows pushBack ["absent",_x];
        continue
    };
    private _w = createVehicle [_x,_p,[],0,"CAN_COLLIDE"];
    _w setDir 0;
    _w setPosATL _p;
    _objects pushBack _w;
} forEach ["Land_CncWall4_F","Land_CncBarrier_F","Land_CncBarrierMedium4_F","Land_BagFence_Long_F",
    "Land_BagFence_End_F","Land_HBarrier_3_F","Land_HBarrier_5_F","Land_HBarrierWall4_F",
    "Land_Stone_8m_F","Land_Stone_4m_F","Land_Mil_WallBig_4m_F","Land_Wall_IndCnc_4_F",
    "Land_BagFence_Round_F","Land_BagBunker_Small_F","Land_CncShelter_F","Land_BagFence_01_long_green_F"];
private _men = [];
{
    private _p = [3100+_forEachIndex*12, 2900,0];
    private _g = createGroup [west,true];
    private _u = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
    _u setDir 0;
    _g setBehaviour "COMBAT";
    _u setUnitPos _x;
    _u disableAI "PATH";
    _men pushBack _u;
} forEach ["UP","MIDDLE","DOWN"];
sleep 4;
{
    private _u = _x;
    private _p = getPosASL _u;
    CP_rows pushBack ["body",unitPos _u,stance _u,animationState _u,eyePos _u vectorDiff _p,
                     aimPos _u vectorDiff _p,getLeaning _u];
    {
        private _lod = _x;
        private _xyz = [];
        {
            private _pos = _u selectionPosition [_x,_lod];
            _xyz pushBack ((_u modelToWorldWorld _pos) vectorDiff _p);
        } forEach ["pelvis","spine","spine1","spine2","spine3","neck","head","leftshoulder",
            "rightshoulder","leftfoot","rightfoot","body","chest"];
        CP_rows pushBack ["landmarks",unitPos _u,_lod,_xyz];
    } forEach ["FireGeometry","HitPoints","Memory",1];
} forEach _men;
{
    private _wall = _x;
    private _origin = getPosASL _wall;
    private _box = boundingBoxReal [_wall,"FireGeometry"];
    CP_rows pushBack ["wall",typeOf _wall,_box,boundingBoxReal [_wall,"Geometry"]];
    {
        private _h = _x;
        private _xs = [];
        for "_i" from -50 to 50 do {
            private _offset = _i * 0.10;
            private _hits = lineIntersectsSurfaces [_origin vectorAdd [_offset,-4,_h],
                _origin vectorAdd [_offset,4,_h],objNull,objNull,true,1,"FIRE","GEOM"];
            if (_hits findIf { _x select 2 == _wall || { _x select 3 == _wall } } >= 0) then {
                _xs pushBack _i;
            };
        };
        CP_rows pushBack ["slice",typeOf _wall,_h,_xs];
    } forEach [0.35,0.60,0.8,0.9,1,1.1,1.2,1.3,1.35,1.4,1.5,1.6,1.7];
} forEach _objects;
{
    private _base = configFile >> _x >> "Actions";
    {
        private _act = _base >> _x;
        if (isClass _act) then {
            CP_rows pushBack ["actions",configName _act,["AdjustL","AdjustR","AdjustF","AdjustB","Default",
                "Stop","WalkL","WalkR"] apply {getText (_act >> _x)}];
        };
    } forEach ["RifleStandActions","RifleKneelActions"];
} forEach ["CfgMovesBasic","CfgMovesMaleSdr"];
[_men+_objects] call BCT_cleanup;
true
