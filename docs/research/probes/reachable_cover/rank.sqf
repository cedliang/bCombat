// Inserted before per-object reduction. Only reactive pools supply _rcArm.
private _rcOriginal = count _candidatePoints;
private _rcTurns = 0;
private _rcExpand = _rcArm in ["C","D","E","F","H","S"];
private _rcCheap = _rcArm in ["G","K","M","N","P","J"];
private _rcNormal = [];
private _rcBackup = [];
private _rcAdded = false;

private _rcEligible = _isElongated && { _hasAnchor && { _allowHard && { _maxTravel > 0 } } }
    && { _unitASL distance2D (getPosASL _obj) < 12 };
if (_rcEligible && { _rcCheap }) then {
    // Spend the one-object allowance only on a potential trip around this end.
    // A turn from an existing run needs evidence this estimate cannot supply.
    private _axis = [1,0] select (_dx >= _dy);
    private _long = [_cx,_cy] select _axis;
    private _across = [_cy,_cx] select _axis;
    private _threat = _obj worldToModel (ASLToAGL _threatASL);
    private _end = [-1,1] select ((_threat select _axis) < _long);
    private _side = [-1,1] select ((_threat select (1 - _axis)) < _across);
    private _here = _obj worldToModel (ASLToAGL _unitASL);
    _rcEligible = (_rcState select 1) > 0 && { bcombat_allow_direct_hop }
        && { vectorMagnitude velocity _unit < bcombat_hop_moving_speed }
        && { ((_here select (1 - _axis)) - _across) * _side < -0.5 * _minDim }
        && { abs ((_here select _axis) - _long) <= 0.5 * _maxDim }
        && { (([_unit] call bcombat_fnc_hop_eligibility) select 0) == "" };
    if (_rcEligible) then {
        _rcState set [1,0];
        private _origin = _obj modelToWorldWorld [0,0,0];
        private _dir = [0,0,0];
        _dir set [1 - _axis,-_side];
        _rcNormal = (_obj modelToWorldWorld _dir) vectorDiff _origin;
        _rcNormal set [2,0];
        _rcNormal = (vectorNormalized _rcNormal) vectorMultiply ([0.50,0.30] select (_rcArm == "M"));
        {
            private _pos = [_cx,_cy,_bMin select 2];
            _pos set [_axis,_long + _end * (0.5 * _maxDim + 0.70)];
            _pos set [1 - _axis,_across + _side * (0.5 * _minDim + _x)];
            private _point = _obj modelToWorldWorld _pos;
            _point set [2,getTerrainHeightASL _point];
            _candidatePoints pushBack _point;
        } forEach [0.40,0.90,0.12];
    };
};
if (_rcEligible && { _rcExpand }) then {
    private _axis = [1,0] select (_dx >= _dy);
    private _long = [_cx,_cy] select _axis;
    private _across = [_cy,_cx] select _axis;
    private _threat = _obj worldToModel (ASLToAGL _threatASL);
    private _end = [-1,1] select ((_threat select _axis) < _long);
    private _side = [-1,1] select ((_threat select (1 - _axis)) < _across);
    private _offsets = [[0.85,-0.5],[1.25,-0.5],[1.25,0.5],[1.75,0.5]];
    {
        private _location = 1 + 2 * _x / (_minDim max 0.05);
        _offsets append [[0.70,_location],[1.20,_location]];
    } forEach [0.40,0.12];
    if (_rcArm == "S") then { _offsets set [5,[0.70,1 + 1.8 / (_minDim max 0.05)]] };
    {
        _x params ["_extra","_fraction"];
        private _pos = [_cx,_cy,_bMin select 2];
        _pos set [_axis,_long + _end * (0.5 * _maxDim + _extra)];
        _pos set [1 - _axis,_across + _side * (0.5 * _minDim * _fraction)];
        private _point = _obj modelToWorldWorld _pos;
        _point set [2,getTerrainHeightASL _point];
        _candidatePoints pushBack _point;
    } forEach _offsets;
};
// At each scored point
private _rcIndex = _forEachIndex - _rcOriginal;
private _rcKeep = _rcIndex < 0;
private _rcChange = 0;
private _rcPlanMs = 0; private _rcBoxMs = 0; private _rcMarginMs = 0; // timer
private _rcShort = []; private _rcLegs = 0; // timer
private _rcCorner = false;
private _rcBlocked = false;
private _rcWhy = "unmeasured";
if (_rcEligible && { _class == "hard" && { _heightClass == "full" } }
    && { _rcExpand || { _rcArm == "B" && { _approachBonus > 0 } } }) then {
    _rcCorner = _rcIndex >= 4 && { _rcTurns < 2 };
    if (_rcCorner) then { _rcTurns = _rcTurns + 1 };
    private _rcTick = diag_tickTime; // timer
    private _rcPlan = [_unit,_candAGL,"",12,_rcCorner] call RC_dry;
    _rcWhy = _rcPlan get "why";
    _rcPlanMs = (diag_tickTime - _rcTick)*1000; // timer
    _rcLegs = count (_rcPlan getOrDefault ["path",[]]); // timer
    if (_rcArm in ["B","D","E","F","H","S"] && { _rcIndex < 0 } && { _approachBonus > 0 }
        && { _rcWhy in ["obstacle","low obstacle"] }) then {
        _rcTick = diag_tickTime; // timer
        private _approach = _candASL vectorAdd (vectorNormalized (_unitASL vectorDiff _candASL));
        _approach set [2,getTerrainHeightASL _approach];
        _rcBlocked = !([_unit,_approach,_candASL,0.4] call bcombat_fnc_hop_boxes_clear);
        if (_rcBlocked) then { _rcChange = -_approachBonus };
        _rcBoxMs = (diag_tickTime - _rcTick)*1000; // timer
    };
    if (_rcExpand && { _rcWhy == "" }) then {
        _rcTick = diag_tickTime; // timer
        private _legs = _rcPlan get "path";
        private _back = if (count _legs == 2) then { _legs select 0 } else { _unitASL };
        private _short = _candASL vectorAdd ((vectorNormalized (_back vectorDiff _candASL)) vectorMultiply 0.50);
        _short set [2,getTerrainHeightASL _short];
        _rcShort = _short vectorDiff _candASL; // timer
        if (_rcArm == "F" || { [_short,0.60,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected &&
            { [_short,1.35,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected } }) then {
            _rcChange = switch (_rcArm) do {
                case "E": { 0 };
                case "H": { bcombat_cover_approach_bonus - _approachBonus };
                default { bcombat_cover_approach_bonus };
            };
            _rcKeep = true;
        } else { _rcWhy = "exposed short" };
        _rcMarginMs = (diag_tickTime - _rcTick)*1000; // timer
    };
};
if (_rcEligible && { _class == "hard" && { _heightClass == "full" } }) then {
    if ((_rcCheap || { _rcArm == "I" }) && { _rcArm != "N" } && { _rcIndex < 0 } && { _approachBonus > 0 }) then {
        private _rcTick = diag_tickTime; // timer
        private _approach = _candASL vectorAdd (vectorNormalized (_unitASL vectorDiff _candASL));
        _approach set [2,getTerrainHeightASL _approach];
        if (_rcCheap) then {
            (boundingBoxReal [_obj,"Geometry"]) params ["_mn","_mx"];
            _rcBlocked = !([_unit,_approach,_candASL,0,[[_obj,_mn,_mx,-1e4,1e4]],true] call bcombat_fnc_hop_boxes_clear);
            _rcWhy = "footprint";
        } else {
            _rcBlocked = !([_unit,_approach,_candASL,0.4] call bcombat_fnc_hop_boxes_clear);
            _rcWhy = "box only";
        };
        if (_rcBlocked) then { _rcChange = -_approachBonus };
        _rcBoxMs = (diag_tickTime - _rcTick)*1000; // timer
    };
    if (_rcCheap && { _rcIndex >= 0 } && { _candASL distance2D _unitASL <= 12 }) then {
        // Estimate the final half metre perpendicular to the long face.
        private _rcTick = diag_tickTime; // timer
        private _short = _candASL vectorAdd _rcNormal;
        _short set [2,getTerrainHeightASL _short];
        _rcShort = _short vectorDiff _candASL; // timer
        if ([_short,0.60,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected &&
            { [_short,1.35,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected }) then {
            _rcWhy = "estimate";
            private _value = bcombat_cover_approach_bonus * ([1,0.5] select (_rcArm == "P"));
            _rcChange = (_value - _approachBonus) max 0;
            _rcKeep = true;
            _rcAdded = true;
        } else { _rcWhy = "estimate exposed" };
        _rcMarginMs = (diag_tickTime - _rcTick)*1000; // timer
    };
};
if (_rcCheap && { _rcEligible } && { _rcIndex < 0 } && { _score > (_rcBackup param [4,0]) }) then {
    private _m = createHashMapFromArray [
        ["class",_class],["height",_heightClass],["threatASL",_threatASL],
        ["score",_score],["parts",+_parts],["rcIndex",_rcIndex]
    ];
    _rcBackup = [_candAGL,_obj,2,_m,_score];
};
// Record score
if (!_rcKeep) then { continue };
_parts pushBack _rcChange;
_score = _score + _rcChange;
