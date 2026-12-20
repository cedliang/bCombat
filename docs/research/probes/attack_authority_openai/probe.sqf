if !(call BCR_clearStock) exitWith {false};
AA_cases = _case splitString "_";
if (AA_cases select 0 == "team") exitWith {call compile preprocessFileLineNumbers "team.sqf"};
if (AA_cases select 0 == "screen") exitWith {call compile preprocessFileLineNumbers "screen.sqf"};
if (AA_cases select 0 == "field") exitWith {call compile preprocessFileLineNumbers "field.sqf"};
if (AA_cases select 0 == "trip") exitWith {call compile preprocessFileLineNumbers "trip.sqf"};
AA_cases params ["_test","_color","_when"];
private _conditions = switch (_test) do {
    case "break": {["none","off","targetOff","allOff","clearBoth","cancel","watchNull","quiet"]};
    case "block": {["none","off","TARGET","halt","PATH","MOVE","force","quiet"]};
    case "induce": {["none","target","fire","watch","position","clear","suppress","sequence"]};
    case "locks": {["none","off","TARGET","AUTOTARGET","both","AUTOCOMBAT","PATH","MOVE"]};
    case "orders": {["none","opposite","stop","move","follow","leaderOff","FSM","assign"]};
    case "targets": {["none","target","fire","watch","position","clear","suppress","sequence"]};
    case "hidden": {["none","stop","move","follow","off","offMove","offStop","offFollow"]};
    case "modes": {["none","opposite","leaderMode","leaderOff","both","leaderBoth","BLUE","join"]};
};
AA_flags = ["TARGET","AUTOTARGET","AUTOCOMBAT","PATH","MOVE","FSM"];
AA_apply = {
    params ["_f","_e","_what","_pos","_color"];
    private _g = group _f;
    private _opp = ["RED","YELLOW"] select (_color=="RED");
    switch (_what) do {
        case "targetOff": {{_x disableAI "TARGET"} forEach units _g};
        case "allOff": {{_x disableAI "TARGET"} forEach units _g; _g enableAttack false};
        case "clearBoth": {_f disableAI "TARGET"; _f disableAI "AUTOTARGET"; _f doWatch objNull};
        case "cancel": {_f disableAI "TARGET"; _f doTarget objNull};
        case "watchNull": {_f disableAI "TARGET"; _f doWatch objNull};
        case "quiet": {_f setUnitCombatMode "YELLOW"; _f doTarget objNull};
        case "halt": {_f stop true};
        case "force": {_f forceSpeed 0};
        case "off": {_g enableAttack false};
        case "leaderOff": {leader _g disableAI "TARGET"};
        case "leaderBoth": {leader _g disableAI "TARGET"; leader _g disableAI "AUTOTARGET"};
        case "both": {_f disableAI "TARGET"; _f disableAI "AUTOTARGET"};
        case "opposite": {_f setUnitCombatMode _opp};
        case "leaderMode": {leader _g setUnitCombatMode _opp};
        case "BLUE": {_f setUnitCombatMode "BLUE"};
        case "join": {[_f] joinSilent grpNull};
        case "offMove": {_g enableAttack false; _f doMove _pos};
        case "offStop": {_g enableAttack false; doStop _f};
        case "offFollow": {_g enableAttack false; _f doFollow leader _g};
        case "move": {_f doMove _pos};
        case "follow": {_f doFollow leader _g};
        case "stop": {doStop _f};
        case "assign": {_f commandTarget _e};
        case "target": {_f doTarget _e};
        case "fire": {_f doFire _e};
        case "watch": {_f doWatch _e};
        case "position": {_f doWatch (getPosATL _e)};
        case "clear": {_f doWatch objNull};
        case "suppress": {_f doSuppressiveFire _e};
        case "sequence": {_f disableAI "AUTOTARGET"; _f doWatch _e; _f doTarget _e; _f doFire _e};
        default {if (_what in AA_flags) then {_f disableAI _what}};
    };
};
private _lanes = [];
private _clean = [];
{
    private _i = _forEachIndex;
    private _p = [750+3000*(_i mod 3),750+3000*floor (_i/3),0];
    private _g = createGroup [west,true];
    private _l = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
    private _f = _g createUnit ["B_Soldier_F",_p vectorAdd [5,-5,0],[],0,"NONE"];
    private _e = (createGroup [east,true]) createUnit ["O_Soldier_F",_p vectorAdd [5,115,0],[],0,"NONE"];
    {_x allowDamage false; _x allowFleeing 0; _x setDir 0;
        _x addEventHandler ["FiredMan",{private _u=_this select 0; _u setVariable ["aa_n",1+(_u getVariable ["aa_n",0])]}];
    } forEach [_l,_f,_e];
    _l disableAI "PATH";
    _e disableAI "MOVE";
    _e disableAI "FIREWEAPON";
    _e setUnitPos "UP";
    _g setBehaviour "COMBAT";
    _g setCombatMode _color;
    private _goal = _p vectorAdd [55,-5,0];
    if (_test=="induce") then {{_x disableAI "TARGET"} forEach units _g};
    if (_when=="early" || {_when=="blind"}) then {[_f,_e,_x,_goal,_color] call AA_apply};
    if (_when=="blind") then {_f disableAI "TARGET"; _f disableAI "AUTOTARGET"};
    if (_when=="late" && {_test=="hidden"}) then {doStop _f};
    _lanes pushBack [_l,_f,_e,_x,_goal,_p];
    _clean append [_l,_f,_e];
} forEach _conditions;
private _start = time;
private _stage = -1;
while {time-_start<_window} do {
    private _t = time-_start;
    private _s = [0,1,2,3,4] select ({_t>=_x} count [1,6,16,22]);
    {
        _x params ["_l","_f","_e","_what","_goal","_p"];
        if (_stage!=_s) then {
            switch (_s) do {
                case 1: {if (_when!="natural") then {group _f reveal [_e,4]}};
                case 2: {
                    if (_test=="block") then {
                        private _wall = createVehicle ["Land_CncWall4_F",_p vectorAdd [5,111,0],[],0,"CAN_COLLIDE"];
                        _wall setDir 0;
                        _clean pushBack _wall;
                        doStop _f;
                    };
                    if !(_when in ["early","blind"]) then {[_f,_e,_what,_goal,_color] call AA_apply}};
                case 3: {
                    if (_test!="hidden") then {
                        if (_what=="force") then {_f forceSpeed -1};
                        if (_what=="halt") then {_f stop false};
                        if (_what in ["off","allOff"]) then {group _f enableAttack true};
                        {if !(_f checkAIFeature _x) then {_f enableAI _x}} forEach AA_flags;
                    };
                };
                case 4: {_e allowDamage true; _e setDamage 1};
            };
        };
        {
            private _u=_x;
            ["sample",_t,_what,_forEachIndex,currentCommand _u,assignedTarget _u==_e,getAttackTarget _u==_e,
                _u knowsAbout _e,(_u targetKnowledge _e) select 2,_u getVariable ["aa_n",0],
                (getPosATL _u) vectorDiff _p,(expectedDestination _u select 0) vectorDiff _p,
                expectedDestination _u select 1,combatMode group _u,unitCombatMode _u,attackEnabled group _u,
                AA_flags apply {_u checkAIFeature _x},formationLeader _u==_u,behaviour _u,alive _e,
                !isNull getAttackTarget _u && {getAttackTarget _u!=_e},local _u] call BCR_log;
        } forEach [_l,_f];
    } forEach _lanes;
    _stage = _s;
    sleep 0.24;
};
[_clean] call BCT_cleanup;
["end",_case,_cycles] call BCR_log;
true
