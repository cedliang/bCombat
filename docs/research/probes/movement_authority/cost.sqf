// Wall-clock scale only. Time a bounded unscheduled loop on a settled owner with no event traffic.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
private _team = [[3000,3200,0],[4,6] select MA_reverse] call MA_new;
call MA_ready;
private _u = _team select 0;
private _g = group _u;
private _goal = [3000,3800,0];
_g addWaypoint [_goal,0];
sleep 3;
private _tests = [
    ["empty",{ true }],
    ["dirty",{ _g setVariable ["MA_dirty",[diag_frameNo,"MOVE"]] }],
    ["command",{ currentCommand _u }],
    ["plan",{ [currentCommand _u,(expectedDestination _u) select [0,2]] }],
    ["snapshot",{ [_u] call bcombat_fnc_order_snapshot }],
    ["relationship",{
        [currentCommand _u,expectedDestination _u,group _u,leader _u,formLeader _u,formationLeader _u,
            count formationMembers _u,assignedTarget _u,getAttackTarget _u,[_g] call MA_wp]
    }],
    ["roster",{ (units _g) apply { [currentCommand _x,formLeader _x,formationLeader _x] } }],
    ["wide",{ [_u,_team] call MA_state }]
];
if (MA_reverse) then { reverse _tests };
for "_round" from 0 to 7 do {
    _tests pushBack (_tests deleteAt 0);
    {
        sleep 0.05;
        _x params ["_name","_code"];
        private _n = if (_name == "wide") then { 1024 } else {
            [8192,4096] select (_name in ["relationship","snapshot","roster"])
        };
        isNil {
            if (!local _u || { !local _g } || { currentCommand _u != "MOVE" }
                || { (_u distance2D _goal) < 100 } || { (expectedDestination _u) select 1 != "LEADER PLANNED" }) then {
                MA_bad = MA_bad + 1;
            };
            private _start = diag_tickTime;
            for "_j" from 1 to _n do { call _code };
            private _elapsed = diag_tickTime - _start;
            MA_rows pushBack ["cost",_name,_round,count _team,_n,_elapsed,diag_frameNo,diag_fps];
        };
    } forEach _tests;
};
call MA_finish
