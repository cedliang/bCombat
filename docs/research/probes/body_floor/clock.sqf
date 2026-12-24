// One local record per command. Update it by reference, once per simulation frame.
BF_clock = {
    params ["_u", ["_mark", []]];
    if (_mark isEqualTo []) exitWith { [time, getPosASL _u, -1, -1] };
    private _metres = (getPosASL _u) distance2D (_mark select 1);
    private _dt = time - (_mark select 0);
    if (_metres >= 0.5 && { _mark select 2 < 0 }) then { _mark set [2, _dt] };
    if (_metres >= 2 && { _mark select 3 < 0 }) then { _mark set [3, _dt] };
    _mark
};
BF_log = { diag_log text format ["BODY_FLOOR %1", _this] };
