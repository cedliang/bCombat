// Mission-only extra outdoor points in wall coordinates. The caller supplies the usual
// terrain, occupation, travel, reservation, protection, approach and scoring checks.
private _axis = [1,0] select (_dx >= _dy);
private _long = [_cx,_cy] select _axis;
private _across = [_cy,_cx] select _axis;
private _threat = _obj worldToModel (ASLToAGL _threatASL);
private _end = [-1,1] select ((_threat select _axis) < _long);
private _side = [-1,1] select ((_threat select (1-_axis)) < _across);
private _offsets = [[0.85,-0.5],[1.25,-0.5],[1.25,0.5],[1.75,0.5]];
// The second pass samples more of the space beyond the same end using the wall's thickness.
if (_trial in ["endTurn","clearTurn"]) then {
    // Two distances beyond the end and two offsets from the far face.
    private _depthStep = _unit getVariable ["BCR_depth",0];
    private _depths = [0.40 + _depthStep,0.12 + _depthStep];
    if (!isNil { _unit getVariable "BCR_depth" }) then {
        (_unit getVariable "BCR_checks") pushBack [time,"depth",_depths];
    };
    {
        private _location = 1 + 2 * _x / (_minDim max 0.05);
        _offsets append [[0.70,_location],[1.20,_location]];
    } forEach _depths;
    if (_unit getVariable ["BCR_spread",false]) then {
        // Replace just the second proposal eligible for a turn. No extra check.
        private _alternative = [0.70,0.90];
        _offsets set [5,[_alternative select 0, 1 + 2 * (_alternative select 1) / (_minDim max 0.05)]];
        (_unit getVariable "BCR_checks") pushBack [time,"spacing",_alternative];
    };
};
if (_trial == "span") then {
    _offsets append [[1.25,1],[1.75,1],[2.25,1],[2.25,2]];
};
{
    _x params ["_extra","_fraction"];
    private _pos = [_cx,_cy,_bMin select 2];
    _pos set [_axis,_long + _end * (0.5 * _maxDim + _extra)];
    _pos set [1-_axis,_across + _side * (0.5 * _minDim * _fraction)];
    private _point = _obj modelToWorldWorld _pos;
    _point set [2,getTerrainHeightASL _point];
    _candidatePoints pushBack _point;
} forEach _offsets;
if (_trial in ["ray","step"]) then {
    // Continue the perceived line through the end of the wall. Try two depths and
    // allow for stopping short along the approach. All usual filters still apply.
    private _edge = [_cx,_cy,_bMin select 2];
    _edge set [_axis,_long + _end * 0.5 * _maxDim];
    private _tip = _obj modelToWorldWorld _edge;
    private _away = _tip vectorDiff _threatASL;
    _away set [2,0];
    _away = vectorNormalized _away;
    private _extraPoints = [];
    {
        private _inside = _tip vectorAdd (_away vectorMultiply _x);
        private _forward = _inside vectorDiff _unitASL;
        _forward set [2,0];
        _forward = vectorNormalized _forward;
        {
            private _point = _inside vectorAdd (_forward vectorMultiply _x);
            _point set [2,getTerrainHeightASL _point];
            _extraPoints pushBack _point;
        } forEach [0.25,0.50];
    } forEach [1.40,1.95];
    _candidatePoints append _extraPoints;
    (_unit getVariable "BCR_checks") pushBack [time,"projected",_extraPoints,[0.50,0.30] select (_trial == "step")];
};
if (_trial in ["margin","span","ray","step","endTurn","clearTurn"]) then {
    (_unit getVariable "BCR_checks") pushBack [time,"submitted",count _candidatePoints - _n];
};
