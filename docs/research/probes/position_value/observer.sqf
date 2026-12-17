// Observer only. Clip the last eight metres so the distant shutter does not
// displace the near wall as first hit. Never a decision input.
PV_localWall = {
    params ["_unit","_enemy","_wall"];
    if (isNull _enemy || {isNull _wall}) exitWith {-1};
    private _from = eyePos _enemy;
    private _mask = 0;
    {
        private _p = [_unit,_x] call CP_landmark;
        private _near = _p vectorAdd ((vectorNormalized (_from vectorDiff _p)) vectorMultiply 8);
        private _hits = lineIntersectsSurfaces [_near,_p,_unit,_enemy,true,1,"FIRE","GEOM"];
        if (_hits isNotEqualTo [] && {_wall in ((_hits select 0) select [2,2])}) then {
            _mask = _mask + 2^_forEachIndex;
        };
    } forEach ["pelvis","spine2","spine3"];
    _mask
};
