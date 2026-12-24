// The effective config, including inherited properties. Keep forward rifle states,
// their named connectors and the explicit edges whose ends both lie in this set.
private _states = configFile >> "CfgMovesMaleSdr" >> "States";
private _all = ("true" configClasses _states) apply { toLower configName _x };
private _nodes = [];
{
    private _name = _x;
    if ((_name select [0,4]) in ["amov","aovr"] && { (_name select [4,4]) in ["perc","pknl","ppne"] }
        && { (_name select [12,4]) in ["sras","slow"] } && { (_name select [16,4]) == "wrfl" }
        && { ((_name splitString "_") select 0) select [20] in ["df","dnon"] }) then {
        private _tokens = _name splitString "_";
        if ((count _tokens < 3 || { (_tokens select 2) in ["2","end"] }) && { count _tokens == 1 || { (_tokens select 1) == "injured" || { (_tokens select 1) select [0,4] == "amov"
            && { (_tokens select 1) select [16,4] == "wrfl" } && { (_tokens select 1) select [20] in ["df","dnon"] } } } }) then {
            _nodes pushBack _name;
        };
    };
} forEach _all;
["catalog",count _all,count _nodes] call BF_log;
{
    private _src = _x;
    private _c = _states >> _src;
    ["node",_src,getNumber (_c >> "speed"),getNumber (_c >> "looped"),getText (_c >> "actions")] call BF_log;
    {
        private _field = _x;
        private _data = getArray (_c >> _field);
        {
            if (_x isEqualType "" && { (toLower _x) in _nodes }) then {
                ["link",_src,_field,toLower _x] call BF_log;
            };
        } forEach _data;
    } forEach ["connectTo","interpolateTo","interpolateWith","interpolateFrom","connectFrom"];
} forEach _nodes;

private _men = [];
for "_i" from 0 to 15 do {
    private _u = (createGroup west) createUnit ["B_Soldier_F",[3000 + 20*_i,3000,0],[],0,"NONE"];
    _u disableAI "MOVE";
    _men pushBack _u;
};
sleep 1;
{
    private _target = _x;
    private _samples = [];
    isNil {
        {
            _samples pushBack [[_x] call BF_clock,[],true];
            _x switchMove _target;
        } forEach _men;
    };
    private _until = time + 0.32;
    waitUntil {
        isNil {
            {
                private _obs = _samples select _forEachIndex;
                [_x,_obs select 0] call BF_clock;
                if (!local _x) then { _obs set [2,false] };
                if (animationState _x == _target && { (_obs select 1) isEqualTo [] }) then {
                    _obs set [1,getUnitMovesInfo _x];
                };
            } forEach _men;
        };
        time >= _until
    };
    {
        _x params ["_mark","_info","_mine"];
        ["sample",_target,_forEachIndex,_mine,_info] call BF_log;
    } forEach _samples;
} forEach _nodes;
{ private _g = group _x; deleteVehicle _x; deleteGroup _g } forEach _men;
