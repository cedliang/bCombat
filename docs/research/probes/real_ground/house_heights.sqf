// How high over the ground do the houses of the map stand?
{ private _c = _x; private _z = (nearestObjects [[worldSize/2,worldSize/2],[_c],worldSize]) apply { getPosATL _x select 2 }; _z sort true; private _n = count _z;
(format ["H %1 n=%2 min %3 quarter %4 median %5 quarter %6 max %7 | within 5 cm of 0: %8", _c, _n, (_z select 0) toFixed 2, (_z select floor (_n/4)) toFixed 2, (_z select floor (_n/2)) toFixed 2, (_z select floor (3*_n/4)) toFixed 2, (_z select (_n-1)) toFixed 2, {abs _x < 0.05} count _z]) call RG_log } forEach ["Land_i_House_Small_01_V1_F","Land_i_House_Small_01_V2_F","Land_i_House_Big_01_V1_F","Land_i_House_Big_01_V2_F","Land_i_Stone_Shed_V1_F","Land_i_Stone_HouseSmall_V1_F"];
true
