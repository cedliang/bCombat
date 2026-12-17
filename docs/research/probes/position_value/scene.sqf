// Per lane, leave acquisition to Arma. A single blind member has a witness.
// Keep the two changes and the return of fire on the original pressure clock.
PV_witness = {
    params ["_u","_id","_base"];
    private _at = _base vectorAdd [9,-6.35,0];
    private _w = (group _u) createUnit ["B_Soldier_F",_at,[],0,"NONE"];
    [_w] call BCB_prepPassive;
    _w setPosATL _at;
    _w setDir 0;
    _w disableAI "PATH";
    _w disableAI "FIREWEAPON";
    [_w,_id] call BCB_watchTrialUnit;
    CP_men pushBack _w;
    PV_ally = _w;
};

PV_change = {
    params ["_phase","_role","_enemy","_base"];
    private _first = _phase=="oppose";
    switch (_role) do {
        case "opposed";
        case "auto": {
            if (_first) then {
                (group _enemy) setCombatMode "YELLOW";
                _enemy setUnitCombatMode "YELLOW";
            } else {
                _enemy disableAI "FIREWEAPON";
                (group _enemy) setCombatMode "BLUE";
                _enemy setUnitCombatMode "BLUE";
            };
        };
        case "shutter": {
            if (_first) then {
                private _at = _base vectorAdd [0,71,0];
                PV_screen = createVehicle ["Land_CncWall4_F",ASLToATL _at,[],0,"CAN_COLLIDE"];
                PV_screen setDir 0;
                PV_screen setPosASL _at;
            } else {
                deleteVehicle PV_screen;
            };
        };
        case "turn": {
            _enemy setPosASL (_base vectorAdd ([[8,70,0],[-18,70,0]] select _first));
        };
    };
};

CP_finePose = {
    params ["_id","_u","_t"];
    CP_rows pushBack ["sense",_id,_t,[_u] call PV_read];
    private _lane = CP_lanes select _id;
    CP_rows pushBack ["physical",_id,_t,[_u,_lane select 1,_lane select 2] call PV_localWall];
    if (((CP_design select _id) select 0)=="report") then {
        CP_rows pushBack ["witness",_id,_t,[PV_ally] call PV_read];
    };
};

// The screen stays until 34 s. Move the contact behind the inner wall
// after 16 s of closure in half the missions. No reaction to measured sight.
PV_shadow = CP_design findIf { (_x select 10)=="hidden" };
PV_clock = {
    params ["_t"];
    if (PV_shadow < 0 || {_t<28}) exitWith {};
    (CP_lanes select PV_shadow) params ["","_enemy","","_base"];
    _enemy setPosASL (_base vectorAdd [-18,70,0]);
    CP_rows pushBack ["hidden",PV_shadow,_t];
    PV_shadow = -1;
};

// Mark the genuine caller. Log the returned score before any travel
// veto, and the return from Halt separately. Never run a second search.
PV_halt = bcombat_fnc_halt_try;
bcombat_fnc_halt_try = {
    private _pvHalt = [];
    private _pvReturn = _this call PV_halt;
    if (_pvHalt isNotEqualTo []) then {
        CP_rows pushBack (["offer"]+_pvHalt+[time-CP_zero,_pvReturn]);
    };
    _pvReturn
};

PV_result = {
    private _pvWinner = _this call CP_find;
    if (CP_live && {!isNil "_pvHalt"}) then {
        ((_this select 0) getVariable ["CP_trial",[-1,true]]) params ["_id","_east"];
        if (!_east) then {
            private _result = [];
            if (!isNil "_pvWinner") then {
                _pvWinner params ["_goal","","","_info"];
                private _base = (CP_lanes select _id) select 3;
                private _terms = _info get "terms";
                _result = [_goal vectorDiff ASLToAGL _base,_info get "class",_info get "height",
                    _info get "score",_info get "engage",_info get "engageStatus",_info get "routeStatus",
                    ["base","bonus","travel","exposure","direction","vertical","slot","path","engage"] apply {_terms get _x}];
            };
            _pvHalt append [_id,time-CP_zero,_result];
        };
    };
    if (isNil "_pvWinner") exitWith {nil};
    _pvWinner
};
