// Do the two states seen under a native watch turn the body when played alone?
BF_ready = "amovpercmstpsraswrfldnon";
BF_dry = [];
for "_i" from 0 to 63 do {
    private _pos = [3000 + 30 * (_i mod 16),3000 + 120 * floor (_i / 16),0];
    private _u = [west,_pos] call BCT_spawnUnit;
    _u setPosATL _pos;
    (group _u) setFormDir 0;
    _u setDir 0;
    (group _u) setBehaviour "COMBAT";
    _u disableAI "PATH";
    _u setUnitPos "UP";
    private _state = [BF_ready + "_turnl",BF_ready + "_turnr",BF_ready,"watch"] select (_i mod 4);
    BF_dry pushBack createHashMapFromArray [
        ["unit",_u],["pos",_pos],["state",_state],["local",true],["motion",-1],["peak",0],
        ["start",-1],["exit",-1],["info",[]],["distance",0],["sector",-1]
    ];
};
sleep 1.25;
BF_drySample = {
    {
        private _u = _x get "unit";
        private _dt = time - BF_dryStart;
        private _dir = ((getDir _u + 540) mod 360) - 180;
        if (!local _u) then { _x set ["local",false] };
        _x set ["distance",(_x get "distance") max (_u distance2D (_x get "pos"))];
        if (abs _dir > abs (_x get "peak")) then { _x set ["peak",_dir] };
        if (abs _dir >= 3 && {_x get "motion" < 0}) then { _x set ["motion",_dt] };
        private _goal = [90,-90] select (_x get "state" == BF_ready + "_turnl");
        if (abs (_goal - _dir) <= 35 && {_x get "sector" < 0}) then { _x set ["sector",_dt] };
        if (animationState _u == _x get "state") then {
            if (_x get "start" < 0) then {
                _x set ["start",_dt];
                _x set ["info",getUnitMovesInfo _u];
            };
        } else {
            if (_x get "start" >= 0 && {_x get "exit" < 0}) then { _x set ["exit",_dt] };
        };
    } forEach BF_dry;
};
private _eh = -1;
isNil {
    BF_dryStart = time;
    {
        private _u = _x get "unit";
        _x set ["initial",[getDir _u,stance _u,animationState _u]];
        if (_x get "state" == "watch") then {
            _u doWatch ((_x get "pos") vectorAdd [80,0,1.5]);
        } else {
            _u switchMove (_x get "state");
        };
    } forEach BF_dry;
    call BF_drySample;
    _eh = addMissionEventHandler ["EachFrame",{call BF_drySample}];
};
waitUntil { time - BF_dryStart >= 2 };
isNil {
    removeMissionEventHandler ["EachFrame",_eh];
    {
        private _u = _x get "unit";
        _x set ["before",[time - BF_dryStart,getDir _u,animationState _u]];
        if (_x get "state" == "watch") then { _u doWatch objNull } else { _u switchMove BF_ready };
    } forEach BF_dry;
};
sleep 0.6;
{
    private _u = _x get "unit";
    ["direct",_forEachIndex,_x get "state",_x get "initial",_x get "start",_x get "exit",_x get "info",
        _x get "peak",_x get "motion",_x get "sector",_x get "distance",_x get "before",_x get "local" && {local _u},
        getDir _u,animationState _u,stance _u] call BF_log;
} forEach BF_dry;
[BF_dry apply {_x get "unit"}] call BCT_cleanup;
