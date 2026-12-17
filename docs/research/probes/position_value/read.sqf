// Observation only. One knowledge read, own body and permitted perception.
// Neither the scene, the observer nor any outcome is available to this calculation.
PV_read = {
    params ["_unit", ["_target",objNull]];
    if (isNull _target) then { _target = _unit findNearestEnemy _unit };
    if (isNull _target) exitWith { [] };
    private _raw = _unit targetKnowledge _target;
    _raw params ["_group","_personal","_seen","_danger","_side","_error","","_ignored"];
    private _fix = [_unit,_raw,time] call bcombat_fnc_sight_fix;
    private _knowledge = [_raw,time] call bcombat_fnc_knowledge_from_raw;
    ([_unit,_knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_ok","_point"];
    private _age = { if (_this>0) then {time-_this} else {-1} };
    private _source = [netId _target,_group,_personal,_seen call _age,_danger call _age,
        _error,_fix isNotEqualTo [],_ignored,str _side,
        (_unit getVariable ["bcombat_fire_time",-1]) call _age,
        (_unit getVariable ["bcombat_suppression_time",-1]) call _age];
    if (!_ok || {_ignored} || {_side==sideUnknown} || {side _unit getFriend _side>=.6}) exitWith { [_source,[]] };
    private _base = getPosASL _unit;
    private _ray = {
        ([_point,_this,_unit,_target] call bcombat_fnc_hard_occlusion_hit) params ["_hit","_pos"];
        if (!_hit) exitWith {-1};
        _this distance2D _pos
    };
    private _floor = (_base vectorAdd [0,0,.6]) call _ray;
    private _full = (_base vectorAdd [0,0,1.35]) call _ray;
    private _body = ["pelvis","spine2","spine3","leftshoulder","rightshoulder"] apply {
        (_unit modelToWorldWorld (_unit selectionPosition [_x,["HitPoints","Memory"] select (_x in ["leftshoulder","rightshoulder"])])) call _ray
    };
    private _view = [_unit,"VIEW",_target] checkVisibility [eyePos _unit,_point];
    private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
    private _nominal = [_unit,_base,_point,_target,_stances,-1] call bcombat_fnc_cover_spot_engage_stance;
    [_source,[_point vectorDiff _base,_floor,_full,_body,_view,_nominal,_stances apply {_x select 0},
        [_unit] call bcombat_fnc_may_open_fire && {!([_unit] call bcombat_fnc_fire_locked_by_mission)}]]
};
