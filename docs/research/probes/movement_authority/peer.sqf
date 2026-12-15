// Family for the existing event probe's node transport. Every peer keeps its own journal.
params ["_op","_args"];
switch (_op) do {
    case "attach": {
        private _limit = diag_tickTime + 12;
        waitUntil {
            sleep 0.05;
            MA_rosters = _args apply { _x apply { objectFromNetId _x } };
            diag_tickTime > _limit || {
                MA_rosters findIf {
                    private _g = group (_x select 0);
                    isNull _g || { _x findIf { isNull _x || { group _x != _g } } >= 0 }
                } < 0
            }
        };
        if (diag_tickTime > _limit) exitWith { [false] };
        MA_snap = {
            params ["_team"];
            _team apply {
                private _e = expectedDestination _x;
                [netId _x,local _x,currentCommand _x,_e param [1,""],_e param [0,[]],
                    _team find (formationLeader _x),_team find (formLeader _x),stopped _x,unitReady _x,
                    getPosATL _x,_x getVariable ["MA_private",-1],
                    BCR_loaded && { [_x,"move"] call bcombat_fnc_owner_holds },
                    _x getVariable ["bcombat_init_done",false]]
            }
        };
        MA_readGroup = {
            params ["_kind","_n"];
            private _team = MA_rosters select _n;
            private _g = group (_team select 0);
            private _i = currentWaypoint _g;
            private _count = count waypoints _g;
            private _wp = if (_i >= 0 && _i < _count) then { waypointPosition [_g,_i] } else { [] };
            [_kind,[_n,local _g,_team find (leader _g),_i,_count,_wp,[_team] call MA_snap]] call BCR_emit;
        };
        MA_handlers = [];
        {
            private _n = _forEachIndex;
            private _g = group (_x select 0);
            _g setVariable ["MA_group",_n];
            private _id = _g addEventHandler ["CommandChanged",{
                params ["_g","_cmd"];
                private _n = _g getVariable "MA_group";
                ["command",[_n,_cmd,local _g,[MA_rosters select _n] call MA_snap]] call BCR_emit;
            }];
            MA_handlers pushBack [_g,"CommandChanged",_id];
            {
                private _eh = _x addEventHandler ["Local",{
                    params ["_u","_here"];
                    ["local",[netId _u,_here,local _u,local group _u,currentCommand _u,
                        _u getVariable ["MA_private",-1]]] call BCR_emit;
                }];
                MA_handlers pushBack [_x,"Local",_eh];
            } forEach _x;
        } forEach MA_rosters;
        ["ready",[MA_rosters apply { _x apply { netId _x } },
            getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),
            getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")]] call BCR_emit;
        if (BCR_loaded) then {
            bcombat_allow_direct_hop = false;
            bcombat_allow_initiative = false;
            bcombat_allow_halt_cover = false;
        };
        MA_recorder = [(MA_rosters select 0) select 1,150] execVM "manual.sqf";
        [MA_handlers findIf { (_x select 2) < 0 } < 0]
    };
    case "step": {
        _args params ["_epoch","_trial"];
        BCR_pair = _epoch;
        BCR_trial = _trial;
        ["begin"] call BCR_emit;
        [true]
    };
    case "sample": {
        _args params ["_here","_label","_groups"];
        private _limit = diag_tickTime + 10;
        private _valid = {
            _groups findIf {
                private _r = MA_rosters select _x;
                private _want = if (_x == 3) then { isServer } else { _here };
                private _g = group (_r select 0);
                local _g != _want || {
                    _r findIf { isNull _x || { !alive _x } || { local _x != _want } || { group _x != _g } } >= 0
                }
            } < 0
        };
        waitUntil { (call _valid) || { diag_tickTime > _limit } };
        { [_label,_x] call MA_readGroup } forEach _groups;
        [call _valid]
    };
    case "act": {
        _args params ["_slot","_action","_goal"];
        private _u = (MA_rosters select 0) select _slot;
        isNil {
            ["pre",0] call MA_readGroup;
            switch (_action) do {
                case "move": { _u doMove _goal };
                case "radioMove": { _u commandMove _goal };
                case "stop": { doStop _u };
                case "radioStop": { commandStop _u };
                case "follow": { _u doFollow leader _u };
            };
            ["post",0] call MA_readGroup;
        };
        [true]
    };
    case "prime": {
        _args params ["_which","_west","_turn","_stamp"];
        private _team = MA_rosters select _which;
        private _g = group (_team select 0);
        if (!local _g) exitWith { [false] };
        if (count waypoints _g < 2) then { _g addWaypoint [_turn,0] } else {
            [_g,1] setWaypointPosition [_turn,0];
        };
        { _x setVariable ["MA_private",_stamp] } forEach _team;
        (_team select 1) doMove _west;
        doStop (_team select 2);
        [true]
    };
    case "edit": {
        _args params ["_which","_turn"];
        private _g = group ((MA_rosters select _which) select 0);
        if (!local _g || { count waypoints _g < 2 }) exitWith { [false] };
        [_g,1] setWaypointPosition [_turn,0];
        [true]
    };
    case "hold": {
        private _u = (MA_rosters select 2) select 1;
        if (!local _u) exitWith { [false] };
        if (!BCR_loaded) exitWith { doStop _u; [true] };
        private _p = getPosATL _u vectorAdd [9,0,0];
        private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
            [[_p,objNull,2],objNull,"request"]] call bcombat_fnc_task_set;
        if (!_ok) exitWith { [false] };
        private _limit = diag_tickTime + 10;
        waitUntil {
            sleep 0.1;
            diag_tickTime > _limit || { currentCommand _u == "STOP"
                && { (([_u] call bcombat_fnc_cover_hold) param [3,-1]) >= 0 }
                && { !([_u] call bcombat_fnc_cover_moving) } }
        };
        if (diag_tickTime > _limit) exitWith { [false] };
        [_u,time+60,time+60] call bcombat_fnc_cover_hold_begin;
        ["hold",[_u distance2D _p,[_u,"move"] call bcombat_fnc_owner_holds]] call BCR_emit;
        [true]
    };
    case "detach": {
        private _recorded = missionNamespace getVariable ["BCMA_seq",-1];
        BCMA_stop = true;
        private _limit = diag_tickTime + 3;
        waitUntil { sleep 0.05; scriptDone MA_recorder || { diag_tickTime >= _limit } };
        ["detached",[_recorded,isNil "BCMA_subject",scriptDone MA_recorder]] call BCR_emit;
        { _x params ["_src","_kind","_eh"]; _src removeEventHandler [_kind,_eh] } forEach MA_handlers;
        [_recorded > 10 && { isNil "BCMA_subject" } && { scriptDone MA_recorder }]
    };
    default { [false] };
};
