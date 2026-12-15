// Select road stretches with a clear view, nearby outdoor walls and room to spawn.
// No actors or scores. Use the same survey before looking at any response.
if (worldName != "Altis") exitWith { false };
{
    private _centre = _x;
    private _id = _forEachIndex;
    private _locations = nearestLocations [_centre,["NameCityCapital","NameCity","NameVillage"],700];
    private _place = if (_locations isEqualTo []) then { "" } else { text (_locations select 0) };
    private _sites = [];
    private _count = 0;
    for "_dx" from -120 to 120 step 8 do {
        for "_dy" from -120 to 120 step 8 do {
            private _start = _centre vectorAdd [_dx,_dy,0];
            if (!isOnRoad _start || { surfaceIsWater _start }) then { continue };
            private _base = AGLToASL _start;
            if !([_base] call bcombat_fnc_cover_pos_clear) then { continue };
            _count = _count + 1;
            private _walls = nearestTerrainObjects [_start,["WALL","FENCE"],12,true];
            if (_walls isEqualTo []) then { continue };
            private _houses = (nearestObjects [_start,["House"],35]) select { ((_x buildingPos 0) select 0) != 0 };
            if (count _houses < 2) then { continue };
            private _best = [];
            private _length = 0;
            for "_bearing" from 0 to 345 step 15 do {
                private _v = [sin _bearing,cos _bearing,0];
                {
                    if (_x <= _length) exitWith {};
                    private _end = _start vectorAdd (_v vectorMultiply _x);
                    if (surfaceIsWater _end || { !isOnRoad _end }) then { continue };
                    private _to = AGLToASL _end;
                    if !([_to] call bcombat_fnc_cover_pos_clear) then { continue };
                    if ((lineIntersectsSurfaces [_base vectorAdd [0,0,1],_to vectorAdd [0,0,1.6],objNull,objNull,true,1,"FIRE","GEOM"]) isNotEqualTo []) then { continue };
                    _length = _x;
                    _best = [_end,_bearing];
                } forEach [105,80,55,35];
            };
            if (_length > 0) then {
                _sites pushBack [_length,count _walls,count _houses,_start,_best select 0,_best select 1,typeOf (_walls select 0)];
            };
        };
    };
    _sites sort false;
    RC_rows pushBack ["area",_id,_place,_centre,_count,count _sites];
    { RC_rows pushBack ["site",_id,_x] } forEach (_sites select [0,40]);
} forEach [[12560,14360,0],[13980,18740,0],[3660,13130,0],[25680,21300,0]];
true
