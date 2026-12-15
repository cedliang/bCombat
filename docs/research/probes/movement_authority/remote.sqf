// Stable groups, distinct remote inputs. Compare untouched, pre-existing point and unassigned actors.
private _teams = [];
private _lanes = [];
{
    private _owner = _x;
    {
        private _prior = _x;
        {
            private _i = count _lanes;
            private _p = [1600 + 810 * (_i mod 5),1900 + 700 * floor (_i/5),0];
            private _team = [_p,3] call MA_new;
            _teams pushBack _team;
            private _old = _p vectorAdd [[-180,180] select MA_reverse,0,0];
            private _north = _p vectorAdd [0,200,0];
            private _south = _p vectorAdd [0,-200,0];
            private _row = [_i,_owner,_prior,_x,_old,_north,_south];
            _lanes pushBack _row;
            MA_rows pushBack (["input"] + _row);
        } forEach ["control","move","radioMove","stop","radioStop"];
    } forEach [false,true];
} forEach _both;
call MA_ready;
{
    if ((_lanes select _forEachIndex select 1) == _peer) then { (group (_x select 0)) setGroupOwner _peer };
} forEach _teams;
[[{
    _lanes findIf {
        private _id = _x select 1;
        private _team = _teams select (_x select 0);
        groupOwner group (_team select 0) != _id || { _team findIf { owner _x != _id } >= 0 }
    } < 0
},12,0.05] call BCT_waitUntil,"groups reached peers"] call BCT_assertTrue;
call compile preprocessFileLineNumbers "node.sqf";
["boot",[_mode,"repnode"]] call _execute;
["attach",_teams apply { _x apply { netId _x } }] call _execute;
["sites",_lanes] call _execute;
sleep 1;
["step",[1,1]] call _execute;
["batch",["seed"]] call _execute;
sleep 3.5;
["read",["before"]] call _execute;
call _collect;
["step",[1,2]] call _execute;
["batch",["replica"]] call _execute;
sleep 0.8;
["read",["early"]] call _execute;
sleep 6.5;
["read",["late"]] call _execute;
call _collect;
["step",[1,3]] call _execute;
["batch",["owner"]] call _execute;
sleep 7;
["read",["direct"]] call _execute;
call _collect;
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
{ (group (_x select 0)) setGroupOwner clientOwner } forEach (_teams select [10]);
[[{ MA_actors findIf { !local _x } < 0 },10,0.05] call BCT_waitUntil,"return groups for cleanup"] call BCT_assertTrue;
call MA_finish
