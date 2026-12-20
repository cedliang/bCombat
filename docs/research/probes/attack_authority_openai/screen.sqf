// Unloaded, no third party scripts. Paired squads encounter an occluder after contact.
AA_cases params ["","_color","_variant"];
private _configs = switch (_variant) do {
    case "return": {["idle","idleBack","move","moveBack","stop","stopBack","join","joinBack"]};
    case "cross": {["base","off","lock","yellow","follow","late","cancel","offLate"]};
    case "cause": {["base","move","far","stop","hold","fire","target","watch"]};
    case "buried": {["base","stop","follow","move","late","clear","lock","offLate"]};
};
private _lanes = [];
private _clean = [];
for "_i" from 0 to 7 do {
    private _name = _configs select ((_i + 3*(_cycles-1)) mod 8);
    private _p = [700+3000*(_i mod 3),700+3000*floor (_i/3),0];
    private _g = createGroup [west,true];
    private _team = [];
    for "_j" from 0 to 3 do {
        private _offset = [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0]] select _j;
        if (_name=="far" && {_j==1}) then {_offset = [45,-5,0]};
        private _u = _g createUnit ["B_Soldier_F",_p vectorAdd _offset,[],0,"NONE"];
        _u allowDamage false;
        _u allowFleeing 0;
        _u setDir 0;
        _u addEventHandler ["FiredMan",{
            private _u = _this select 0;
            _u setVariable ["AA_count",1+(_u getVariable ["AA_count",0])];
        }];
        if (_name=="lock") then {_u disableAI "TARGET"};
        _team pushBack _u;
    };
    _clean append _team;
    private _l = leader _g;
    private _f = _team select 1;
    _g setBehaviour "COMBAT";
    _g setCombatMode _color;
    if (_variant!="cause") then {_l disableAI "PATH"};
    if (_variant in ["buried","return"]) then {doStop _f};
    if (_name=="off") then {_g enableAttack false};
    if (_variant=="cause") then {
        if (_name=="stop") then {doStop _f};
        if (_name in ["move","hold"]) then {
            private _wp = _g addWaypoint [_p vectorAdd [0,200,0],0];
            _wp setWaypointType (toUpper _name);
        };
    };
    _lanes pushBack [_name,_team,_p,objNull,[]];
};
sleep 2;
{
    _x params ["_name","_team","_p"];
    if (_name=="yellow") then {{_x setUnitCombatMode "YELLOW"} forEach _team};
    private _e = (createGroup [east,true]) createUnit ["O_Soldier_F",_p vectorAdd [5,90,0],[],0,"NONE"];
    _e disableAI "MOVE";
    _e disableAI "FIREWEAPON";
    _e setUnitPos "UP";
    _e allowDamage false;
    _x set [3,_e];
    _clean pushBack _e;
    group (_team select 0) reveal [_e,4];
    if (_variant=="return") then {(_team select 1) doFire _e};
} forEach _lanes;
private _start = time;
private _stage = -1;
while {time-_start<_window} do {
    private _t = time-_start;
    private _s = { _t>=_x } count ([[4,12,36,46],[4,12,17,23]] select (_variant=="return"));
    {
        _x params ["_name","_team","_p","_e","_walls"];
        private _f = _team select 1;
        if (_stage!=_s) then {
            switch (_s) do {
                case 1: {
                    if (_name=="fire") then {_f doFire _e};
                    if (_name=="watch") then {_f doWatch _e};
                    if (_name=="target") then {_f doTarget _e};
                };
                case 2: {
                    if (_name=="offLate") then {group _f enableAttack false};
                    if (_name=="late") then {_f setUnitCombatMode "YELLOW"};
                    if (_name=="cancel") then {_f disableAI "TARGET"; _f doWatch objNull};
                    if (_name=="follow") then {_f doFollow leader _f};
                    if (_variant in ["buried","return"]) then {
                        if (_name=="stopBack") then {doStop _f};
                        if (_name=="moveBack") then {_f doMove (_p vectorAdd [65,-5,0])};
                        if (_name in ["join","joinBack"]) then {_f doFollow leader _f};
                        if (_name=="stop") then {doStop _f};
                        if (_name=="move") then {_f doMove (_p vectorAdd [65,-5,0])};
                        if (_name=="clear") then {_f doWatch objNull};
                    } else {
                        for "_k" from -2 to 2 do {
                            private _pos = _p vectorAdd [5+4*_k,23,0];
                            private _wall = createVehicle ["Land_CncWall4_F",_pos,[],0,"CAN_COLLIDE"];
                            _wall setDir 0;
                            _wall setPosATL _pos;
                            _walls pushBack _wall;
                        };
                    };
                };
                case 3: {
                    if (_variant=="return" && {"Back" in _name}) then {_f doFollow leader _f};
                    {deleteVehicle _x} forEach _walls
                };
                case 4: {_e allowDamage true; _e setDamage 1};
            };
        };
        {
            private _u = _x;
            private _g = group _u;
            ["screen",_t,_name,_forEachIndex,currentCommand _u,assignedTarget _u==_e,getAttackTarget _u==_e,
                _u knowsAbout _e,(_u targetKnowledge _e select 2)-_start,_u getVariable ["AA_count",0],
                (getPosATL _u) vectorDiff _p,(expectedDestination _u select 0) vectorDiff _p,
                expectedDestination _u select 1,combatMode _g,unitCombatMode _u,attackEnabled _g,
                _u checkAIFeature "TARGET",formationLeader _u==_u,behaviour _u,alive _e,
                !isNull getAttackTarget _u && {getAttackTarget _u!=_e},local _u,
                [_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e],currentWaypoint _g,
                waypointType [_g,currentWaypoint _g],_u distance2D _e] call BCR_log;
        } forEach _team;
    } forEach _lanes;
    _stage = _s;
    sleep 0.24;
};
[_clean] call BCT_cleanup;
["end",_case,_cycles] call BCR_log;
true
