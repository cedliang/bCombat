// Follow physical positions every frame. Only this wall object counts as a hit.
// A short segment can enter the surface a few frames before crossing its centre.
BCR_wallHit = {
    params ["_a","_b","_u","_wall"];
    private _hits = lineIntersectsSurfaces [_a,_b,_u,objNull,true,-1,"GEOM","NONE"];
    _hits findIf { _x select 2 == _wall || { _x select 3 == _wall } } >= 0
};
BCR_sweeps = [];
BCR_tracks = _lanes apply {
    private _u = _x select 0;
    private _arm = _x select 6;
    private _wall = _u getVariable "BCR_block";
    private _p = getPosASL _wall;
    private _a = _p vectorAdd [-2,0,1];
    private _b = _p vectorAdd [2,0,1];
    BCR_sweeps pushBack ["calibration",_arm,[_a,_b,_u,_wall] call BCR_wallHit,
        [_b,_a,_u,_wall] call BCR_wallHit,alive _wall,damage _wall];
    [_u,_wall,_arm,_sign,getPosASL _u,_native,0,0,0,-6,time,0]
};
BCR_sweepId = addMissionEventHandler ["EachFrame", {
    {
        _x params ["_u","_wall","_arm","_dir","_old","_unloaded","_frames","_checks","_step","_furthest","_prev","_gap"];
        private _now = getPosASL _u;
        private _p = getPosASL _wall;
        private _from = _dir * ((_old select 0) - (_p select 0));
        private _to = _dir * ((_now select 0) - (_p select 0));
        _x set [4,_now];
        _x set [6,_frames + 1];
        _x set [9,_furthest max _to];
        _x set [10,time];
        _x set [11,_gap max (time - _prev)];
        if ((_from min _to) <= 1.5 && { (_from max _to) >= -1.5 } && { _old distance2D _now > 0.001 }) then {
            _x set [7,_checks + 1];
            // Both positions are ASL vectors. Compare the actual segment to the logged endpoints on slopes too.
            private _length = vectorMagnitude (_now vectorDiff _old);
            _x set [8,_step max _length];
            private _a = _old vectorAdd [0,0,1];
            private _b = _now vectorAdd [0,0,1];
            private _clip = [_a,_b,_u,_wall] call BCR_wallHit || { [_b,_a,_u,_wall] call BCR_wallHit };
            private _cross = _from < 0 && { _to >= 0 };
            if (_clip || { _cross }) then {
                private _f = if (_cross) then { -_from / (_to - _from) } else { 0 };
                private _q = _a vectorAdd ((_b vectorDiff _a) vectorMultiply _f);
                _q set [0,_p select 0];
                private _solid = [_q vectorAdd [-2,0,0],_q vectorAdd [2,0,0],_u,_wall] call BCR_wallHit;
                BCR_sweeps pushBack ["sweep",_arm,time,diag_frameNo,_old vectorDiff _p,_now vectorDiff _p,
                    _clip,_cross,_solid,damage _wall,alive _wall,alive _u,currentCommand _u,stance _u,
                    !_unloaded && { [_u] call bcombat_fnc_hop_active },animationState _u,_length,
                    _u checkAIFeature "PATH",_u checkAIFeature "MOVE",behaviour _u];
            };
        };
    } forEach BCR_tracks;
}];
