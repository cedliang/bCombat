// YELLOW counterexample search. No scripted recognition or fire on either side.
AA_cases params ["","_duty"];
private _clean = [];
private _lanes = [];
for "_i" from 0 to 7 do {
    private _p = [700+3000*(_i mod 3),700+3000*floor (_i/3),0];
    private _name = ["base","off","small","one","lead","members","stop","red"] select ((_i + 3*(_cycles-1)) mod 8);
    private _g = createGroup [west,true];
    for "_j" from 0 to ([11,3] select (_name=="small")) do {
        private _gap = 5*ceil (_j/2);
        private _pos = _p vectorAdd [[-_gap,_gap] select ((_j mod 2)==1),-_gap,0];
        private _u = _g createUnit ["B_Soldier_F",_pos,[],0,"NONE"];
        _u allowDamage false;
        _u allowFleeing 0;
        _u setDir 0;
        _u addEventHandler ["FiredMan",{
            private _u = _this select 0;
            _u setVariable ["AA_count",1+(_u getVariable ["AA_count",0])];
        }];
        if ((_name=="lead" && {_j==0}) || {_name=="members" && {_j>0}}) then {_u disableAI "TARGET"};
    };
    _g setBehaviour "AWARE";
    _g setCombatMode (["YELLOW","RED"] select (_name=="red"));
    if (_name=="off") then {_g enableAttack false};
    if (_duty=="route") then {(_g addWaypoint [_p vectorAdd [0,510,0],0]) setWaypointType "MOVE"};
    if (_name=="stop") then {doStop ((units _g) select 1)};
    _lanes pushBack [_name,units _g,_p,[]];
    _clean append units _g;
};
{
    _x params ["_name","_team","_p","_red"];
    {
        private _e = (createGroup [east,true]) createUnit ["O_Soldier_F",_p vectorAdd [_x,120,0],[],0,"NONE"];
        _e setDir 180;
        _e disableAI "PATH";
        _e allowDamage false;
        _e allowFleeing 0;
        group _e setBehaviour "COMBAT";
        _red pushBack _e;
        _clean pushBack _e;
    } forEach ([[-26,0,26],[0]] select (_name=="one"));
} forEach _lanes;
private _start = time;
while {time-_start<_window} do {
    private _t = time-_start;
    {
        _x params ["_name","_team","_p","_red"];
        {
            private _u = _x;
            private _g = group _u;
            private _a = assignedTarget _u;
            private _f = getAttackTarget _u;
            ["team",_t,_name,_forEachIndex,currentCommand _u,_red find _a,_red find _f,
                _team find formationLeader _u,_team find formLeader _u,_u getVariable ["AA_count",0],
                (getPosATL _u) vectorDiff _p,combatMode _g,unitCombatMode _u,attackEnabled _g,
                _u checkAIFeature "TARGET",local _u,(!isNull _a && {!(_a in _red)}) || {!isNull _f && {!(_f in _red)}}] call BCR_log;
        } forEach _team;
    } forEach _lanes;
    sleep .35;
};
[_clean] call BCT_cleanup;
["end",_case,_cycles] call BCR_log;
true
