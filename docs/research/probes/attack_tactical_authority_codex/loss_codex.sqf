// At 20 s withdraw to the far side of a new obstruction. Four lanes
// keep their original near screen. Four lose it. Reopen at 43 s.
case 2: {
    private _near = _slot < 4;
    if (!_near) then {deleteVehicle _wall};
    private _destination = _p vectorAdd [10,110,0];
    private _offset = ((getPosATL _u) vectorDiff _p);
    private _centre = (_offset select 0) + (10-(_offset select 0)) * (32-(_offset select 1)) / (110-(_offset select 1));
    private _block = [];
    for "_j" from -1 to 1 do {
        private _at = _p vectorAdd [_centre+4*_j,32,0];
        private _w = createVehicle ["Land_CncWall4_F",_at,[],0,"CAN_COLLIDE"];
        _w setPosATL _at;
        _block pushBack _w;
    };
    _e setPosATL _destination;
    _u setVariable ["CD_block",_block];
    _clean append _block;
    CD_walls append _block;
    [_u,"withdraw",[_near],true] call CD_event;
};
case 3: {
    {deleteVehicle _x} forEach (_u getVariable "CD_block");
    deleteVehicle _wall;
    [_u,"open",[],true] call CD_event;
};
