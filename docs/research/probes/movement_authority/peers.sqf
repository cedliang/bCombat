private _teams = [[1500,2600,0],[3400,3100,0],[4700,4000,0],[6000,3100,0]] apply { [_x,3] call MA_new };
private _groups = _teams apply { group (_x select 0) };
private _ids = _teams apply { _x apply { netId _x } };
call MA_ready;
call compile preprocessFileLineNumbers "node.sqf";
["boot",[_mode,"peer"]] call _execute;
["attach",_ids] call _execute;
private _snap = {
    params ["_owner","_label",["_which",[0,1,2,3]]];
    { [_x,"sample",[_x == _owner,_label,_which]] call _rpc } forEach _both;
};
private _mobile = _groups select [0,3];
private _owners = [clientOwner,_peer,clientOwner];
private _sign = [1,-1] select MA_reverse;
private _a = [1500 - 175 * _sign,2680,0];
private _b = [1500 + 175 * _sign,2680,0];
{
    if (_broken) exitWith {};
    private _from = _x;
    private _epoch = _forEachIndex + 1;
    private _other = (_both - [_from]) select 0;
    ["step",[_epoch,0]] call _execute;
    [_from,"entry"] call _snap;
    private _steps = [
        [1,"move",_from,_a],[1,"move",_from,_a],[1,"radioMove",_from,_b],
        [1,"stop",_from,_b],[1,"radioStop",_from,_b],[1,"follow",_from,_a],
        [2,"move",_from,_a],[1,"move",_other,_b],[1,"radioMove",_other,_a],
        [1,"move",_from,_b],[1,"stop",_other,_b],[1,"radioStop",_other,_a]
    ];
    if (_epoch == 3) then { _steps resize 4 };
    {
        if (_broken) exitWith {};
        _x params ["_subject","_op","_issuer","_goal"];
        private _trial = _forEachIndex + 1;
        ["step",[_epoch,_trial]] call _execute;
        MA_rows pushBack ["order",_epoch,_trial,_from,_issuer,_subject,_op,_goal];
        [_issuer,"act",[_subject,_op,_goal]] call _rpc;
        sleep 0.7;
        [_from,"settled",[0]] call _snap;
    } forEach _steps;
    if (_broken) exitWith {};
    if (_epoch < 3) then {
        ["step",[_epoch,20]] call _execute;
        if (_epoch == 1) then { [_from,"hold"] call _rpc };
        private _target = _owners select _epoch;
        private _west = [-250 * _sign,80,0];
        private _north = [0,450,0];
        private _east = [280 * _sign,80,0];
        private _bases = [[3400,3100,0],[6000,3100,0]];
        {
            private _origin = _bases select _forEachIndex;
            private _machine = [_from,clientOwner] select (_x == 3);
            private _leg = _origin vectorAdd _west;
            private _goal = _origin vectorAdd _north;
            MA_rows pushBack ["trip",_epoch,_x,_from,_target,_leg,_goal,_origin vectorAdd _east];
            [_machine,"prime",[_x,_leg,_goal,_epoch]] call _rpc;
        } forEach [1,3];
        sleep 1.5;
        [_from,"before"] call _snap;
        ["step",[_epoch,21]] call _execute;
        { _x setGroupOwner _target } forEach _mobile;
        private _ok = [{
            _mobile findIf { groupOwner _x != _target || { (units _x) findIf { owner _x != _target } >= 0 } } < 0
        },12,0.05] call BCT_waitUntil;
        [_ok,"all mobile groups on requested peer"] call BCT_assertTrue;
        if (!_ok) exitWith { _broken = true };
        [_target,"after"] call _snap;
        sleep 6;
        [_target,"later"] call _snap;
        ["step",[_epoch,22]] call _execute;
        {
            private _machine = [_target,clientOwner] select (_x == 3);
            [_machine,"edit",[_x,(_bases select _forEachIndex) vectorAdd _east]] call _rpc;
        } forEach [1,3];
        sleep 7;
        [_target,"turned"] call _snap;
    };
    call _collect;
} forEach _owners;
["detach"] call _execute;
call _collect;
if (!_broken) then {
    {
        private _reply = [_x,"finish"] call _rpc;
        MA_rows pushBack ["peerEnd",_x,_reply param [1,-1]];
    } forEach _both;
};
BCR_ack = nil;
if (_broken) exitWith { false };
call MA_finish
