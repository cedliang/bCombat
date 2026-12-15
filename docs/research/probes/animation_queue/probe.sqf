// Calibration without addons. Three independent local soldiers, no opponents.
if !(call BCR_clearStock) exitWith { false };
call compile preprocessFileLineNumbers "frames.sqf";
private _subjects = [];
private _units = [];
for "_arm" from 0 to 2 do {
    private _origin = [2000 + 100 * _arm,2000,0];
    private _unit = [west,_origin] call BCT_spawnUnit;
    _unit setDir 0;
    _subjects pushBack [_unit,_arm,_origin,objNull];
    _units pushBack _unit;
};
sleep 2;
_subjects call AQ_start;
private _begin = time;
sleep 1;
private _walker = _units select 1;
private _actor = _units select 2;
isNil {
    AQ_rows pushBack ["start",time,diag_frameNo,_begin];
    _walker doMove [2100,2014,0];
    AQ_rows pushBack ["command",1,time,diag_frameNo,"doMove",getAnimationsQueue _walker];
    {
        _actor playMove _x;
        AQ_rows pushBack ["command",2,time,diag_frameNo,_x,getAnimationsQueue _actor];
    } forEach ["AmovPknlMstpSrasWrflDnon","AmovPpneMstpSrasWrflDnon","AmovPercMstpSrasWrflDnon"];
};
waitUntil { time - _begin >= _window };
call AQ_finish;
[{ local _x && { alive _x } } count _units == 3,"local controls"] call BCT_assertTrue;
[_units] call BCT_cleanup;
{ _x call BCR_log } forEach AQ_rows;
true
