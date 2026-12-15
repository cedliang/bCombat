// Read the same groups on both peers. Never send an order from an observer callback.
// The transport and node journal follow ../events/probe.sqf, with its unmodified node.sqf.
if (!_hc) exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
MA_append = { MA_rows pushBack _this };
private _peer = owner HC1;
private _serial = 0;
private _broken = false;
private _rpc = {
    params ["_machine", "_op", ["_args", []]];
    if (_broken) exitWith { [false] };
    private _response = [false];
    private _start = diag_tickTime;
    if (_machine == clientOwner) then {
        _response = [_op, _args] call BCR_node;
    } else {
        _serial = _serial + 1;
        BCR_ack = [];
        [[_serial, _op, _args], {
            params ["_serial", "_op", "_args"];
            if (_op == "boot") then { call compile preprocessFileLineNumbers "node.sqf" };
            private _out = [_op, _args] call BCR_node;
            BCR_ack = [_serial, clientOwner, _out, diag_tickTime, time];
            publicVariableServer "BCR_ack";
        }] remoteExec ["spawn", _machine];
        private _ok = [{ (BCR_ack param [0, -1]) == _serial }, 24, 0.02] call BCT_waitUntil;
        if (_ok && { (BCR_ack select 1) == _machine }) then {
            _response = BCR_ack select 2;
            ["ack", _serial, _machine, _op, _start, BCR_ack select 3, diag_tickTime, BCR_ack select 4, time] call MA_append;
        };
    };
    if (isNil "_response" || { !(_response param [0, false]) }) exitWith {
        _broken = true;
        [false, format ["event peer %1 failed %2 at request %3", _machine, _op, _serial]] call BCT_assertTrue;
        [false]
    };
    _response
};
private _both = [clientOwner, _peer];
private _collect = {
    {
        private _reply = [_x, "drain"] call _rpc;
        { _x call MA_append } forEach (_reply param [1, []]);
    } forEach _both;
};
private _execute = {
    params ["_op", ["_args", []]];
    { [_x, _op, _args] call _rpc } forEach _both;
    !_broken
};
