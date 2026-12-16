// Read only the actor and its perceived target. No lane, intervention, observer or assignment inputs.
// Changes in eye, spine3 and pelvis are rounded medians from the neutral kneeling trials.
// The forecast is logged before the mission offers its assigned action. It cannot issue a command.
CP_opening = {
    params ["_u"];
    private _enemy = [_u,_u findNearestEnemy _u] call bcombat_fnc_initiative_target;
    if (isNull _enemy) exitWith {["no target"]};
    private _raw = _u targetKnowledge _enemy;
    ([_u,_enemy] call bcombat_fnc_get_threat_anchor) params ["_known","_anchor","_error"];
    private _age = if (_raw select 2>0) then {time-(_raw select 2)} else {-1};
    if (!_known || {!(_raw select 1)} || {_age<0} || {_age>=30}) exitWith {["no personal anchor",_age,_error]};
    if ((animationState _u)!="amovpknlmstpsraswrfldnon") exitWith {["other pose",_age,_error]};
    private _base = getPosASL _u;
    private _eye = eyePos _u;
    private _torso = ["pelvis","spine2","spine3"] apply {
        _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"])
    };
    private _dir = getDir _u;
    private _world = {
        params ["_xLocal","_yLocal","_zLocal"];
        [_xLocal*cos _dir + _yLocal*sin _dir,_yLocal*cos _dir - _xLocal*sin _dir,_zLocal]
    };
    private _view = [_u,"VIEW",_enemy];
    private _options = [
        ["stay",[0,0,0],[0,0,0],[0,0,0]],
        ["up",[.008,-.109,.21],[.02,-.059,.172],[.003,.034,.139]],
        ["rise",[.072,0,.481],[.077,.015,.44],[.029,.017,.43]],
        ["edge",[.419,-.063,-.076],[.402,-.065,-.07],[.175,-.059,.009]],
        ["nudge",[.169,-.05,0],[.169,-.05,0],[.169,-.05,0]]
    ] apply {
        _x params ["_name","_eyes","_top","_bottom"];
        private _point = _eye vectorAdd (_eyes call _world);
        private _lo = _bottom call _world;
        private _hi = _top call _world;
        private _steps = [_lo,(_lo vectorAdd _hi) vectorMultiply .5,_hi];
        private _blocked = 0;
        {
            private _at = _x vectorAdd (_steps select _forEachIndex);
            private _near = _at vectorAdd ((vectorNormalized (_anchor vectorDiff _at)) vectorMultiply 5);
            if (lineIntersectsSurfaces [_near,_at,_u,_enemy,true,1,"FIRE","GEOM"] isNotEqualTo []) then {
                _blocked = _blocked+1;
            };
        } forEach _torso;
        [_name,_blocked,_view checkVisibility [_point,_anchor],
            _view checkVisibility [_point vectorAdd [0,0,-.10],_anchor]]
    };
    private _nominal = [_u,_base,_anchor,_enemy,[_u] call bcombat_fnc_cover_peek_stances,-1]
        call bcombat_fnc_cover_spot_engage_stance;
    ["ok",_age,_error,_dir,_anchor vectorDiff _base,_nominal,_options,
        [_age,_error,_base distance2D _anchor] call bcombat_fnc_precise_fix,
        ([_u,_raw,time] call bcombat_fnc_sight_fix) isNotEqualTo []]
};
