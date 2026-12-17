// Isolate a return command from shooting, AI mods and the choice to move.
if (_mode != "native" || {!(_case in ["plain","partner"])} || {_window != 26}) exitWith {false};
if !(call BCR_clearStock) exitWith {false};
private _units = [];
private _lanes = [];
private _rows = [];
private _paths = ["control","point","stopPoint","stopFollow","walkPoint","walkFollow","latePoint","lateFollow"];
if (_cycles % 2 == 0) then { reverse _paths };
{
    private _kind = _x;
    {
        private _i = count _lanes;
        private _origin = [1650 + 900 * (_i mod 4),1750 + 900 * floor (_i / 4),0];
        private _group = createGroup [west,true];
        private _team = [];
        {
            private _pos = _origin vectorAdd _x;
            private _actor = _group createUnit ["B_Soldier_F",_pos,[],0,"NONE"];
            _actor setPosATL _pos;
            _actor setDir 0;
            _team pushBack _actor;
        } forEach [[0,0,0],[5,-5,0],[-5,-5,0]];
        _group setBehaviour "AWARE";
        _units append _team;
        _lanes pushBack [_kind,_x,_group,_team select 0,_team select 1,_origin,
            _origin vectorAdd [0,510,0],_origin vectorAdd [-400,55,0]];
    } forEach _paths;
} forEach ["script","waypoint","private","new"];
sleep 1;
private _zero = time;
{
    private _at = _x;
    waitUntil { time >= _zero + _at };
    isNil {
        {
            _x params ["_kind","_path","_group","_leader","_mate","_origin","_north","_west"];
            private _walk = _path in ["walkPoint","walkFollow","latePoint","lateFollow"];
            private _delayed = _path in ["latePoint","lateFollow"];
            private _wp = [_group,currentWaypoint _group];
            // The recorded state always precedes this instant's command.
            private _plan = expectedDestination _leader;
            private _p = _plan param [0,[]];
            _rows pushBack [_kind,_path,_at,time-_zero,getPosATL _leader vectorDiff _origin,
                currentCommand _leader,_plan param [1,""],
                if (count _p >= 2) then {[_p distance2D _north,_p distance2D _west]} else {[]},
                currentWaypoint _group,count waypoints _group,waypointType _wp,
                local _leader && {local _group} && {alive _leader} && {leader _group == _leader}];
            switch (_at) do {
                case 0: {
                    switch (_kind) do {
                        case "script": {_group move _north};
                        case "waypoint": {(_group addWaypoint [_north,0]) setWaypointType "MOVE"};
                        case "private": {_leader doMove _north};
                        case "new": { if (_path != "control") then {_leader doMove _north} };
                    };
                };
                case 4: { if (_walk) then {_leader doMove (_origin vectorAdd [30,25,0])} };
                case 6: { if !(_path in ["control","point"]) then {doStop _leader} };
                case 8: {
                    // In the new-waypoint case, point isolates one personal order with no stop.
                    if (_path in ["stopPoint","walkPoint"] || {_path == "point" && {_kind != "new"}}) then {_leader doMove _north};
                    if (_path in ["stopFollow","walkFollow"]) then {_leader doFollow _leader};
                };
                case 9: { if (_case == "partner") then {_mate doMove (_origin vectorAdd [300,-55,0])} };
                case 10: {
                    // No later group order in the private control. The leader still owes north.
                    if (_kind == "script") then {_group move _west};
                    if (_kind == "waypoint") then {_wp setWaypointPosition [_west,0]};
                    if (_kind == "new") then {_group setCurrentWaypoint (_group addWaypoint [_west,0])};
                };
                case 12: {
                    if (_delayed) then {
                        if (_path == "latePoint") then {_leader doMove _north} else {_leader doFollow _leader};
                    };
                };
            };
        } forEach _lanes;
    };
} forEach [0,4,6,8,9,10,12,14,26];
[_units] call BCT_cleanup;
{ _x call BCR_log } forEach _rows;
["end",count _rows] call BCR_log;
true
