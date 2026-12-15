// Use the actual SQF command table to separate callable entries from binary strings.
private _list = supportInfo "";
["entries", count _list] call BCR_log;
{
    private _entry = toLower _x;
    if (["command","leader","assign","follow","group","waypoint","formation","destination","attack",
        "order","ready","move","stopped","path","unitstate","behaviour","plan","fsm","task","radio",
        "isforced","speed","curator","unitpos","target","replan"] findIf { _x in _entry } >= 0) then {
        ["api", _x] call BCR_log;
    };
} forEach _list;
private _g = createGroup [west,true];
private _a = _g createUnit ["B_Soldier_F",[2400,3400,0],[],0,"NONE"];
private _b = _g createUnit ["B_Soldier_F",[2405,3395,0],[],0,"NONE"];
{
    private _id = _g addEventHandler [_x,{
        ["event",_thisEvent,diag_frameNo,_this apply {typeName _x}] call BCR_log;
    }];
    ["handler",_x,_id] call BCR_log;
} forEach ["LeaderChanged","CommandChanged","FormationChanged","WaypointComplete"];
_a addEventHandler ["PathCalculated", {
    ["path",diag_frameNo,_this apply {typeName _x},count (_this select 1)] call BCR_log;
}];
sleep 0.5;
_g setFormation "LINE";
_g addWaypoint [[2400,3410,0],0];
sleep 7;
_g selectLeader _b;
sleep 1;
[[_a,_b]] call BCT_cleanup;
["end",_case] call BCR_log;
true
