// Isolated AI-led groups, harmless contacts. Only engine assignment can start ATTACK.
MA_attack = { currentCommand _this in ["ATTACK","ATTACKFIRE","ATTACK AND FIRE"] };
MA_fights = {
    params ["_far"];
    MA_sites = [];
    MA_walls = [];
    if (MA_loaded) then {
        bcombat_allowed_sides = [west];
        bcombat_allow_initiative = false;
        bcombat_allow_halt_cover = false;
        bcombat_allow_smoke_grenades = false;
        bcombat_allow_direct_hop = false;
        bcombat_cover_mode = 1;
        bcombat_danger_max_distance = -1;
    };
    for "_i" from 0 to 8 do {
        private _base = [950 + 3000 * (_i mod 3),1000 + 3000 * floor (_i/3),0];
        private _team = [_base,4,"COMBAT"] call MA_new;
        private _g = group (_team select 0);
        private _distance = [90,430] select _far;
        if (_case == "march") then { _distance = 220 };
        private _screen = false;
        if (_case == "calibrate") then {
            _distance = [90,220,430] select (_i mod 3);
            _screen = _i >= 3;
        };
        (leader _g) disableAI "PATH";
        { _x disableAI "FIREWEAPON" } forEach _team;
        _g setCombatMode "RED";
        if (_case in ["prior","unwind"] || { _case == "calibrate" && { _i >= 6 } }) then {
            { doStop _x } forEach (_team select [1]);
        };
        MA_rows pushBack ["seed",_i,_team apply {currentCommand _x},_team apply {_team find (formationLeader _x)},_screen];
        if (_screen) then {
            {
                private _wall = createVehicle ["Land_CncWall4_F",_base vectorAdd [4 + _x,_distance - 4,0],[],0,"CAN_COLLIDE"];
                MA_walls pushBack _wall;
            } forEach [-4,0,4];
        };
        private _e = [east,_base vectorAdd [4,_distance,0]] call BCT_spawnUnit;
        _e allowDamage false;
        _e disableAI "MOVE";
        _e disableAI "FIREWEAPON";
        _e setUnitPos "UP";
        MA_sites pushBack [_i,_team,_e,_base,_distance];
    };
    call MA_ready;
    MA_actors append MA_walls;
    isNil {
        {
            _x params ["_i","_team","_enemy","_base","_distance"];
            MA_rows pushBack ["site",_i,_team apply {netId _x},netId _enemy,_base,_distance,time];
            { _x reveal [_enemy,4] } forEach _team;
        } forEach MA_sites;
    };
};
MA_attackers = {
    params ["_team","_enemy"];
    (_team select [1]) select { _x call MA_attack && { assignedTarget _x == _enemy || { getAttackTarget _x == _enemy } } }
};
MA_isolated = {
    params ["_team","_enemy"];
    if (_team findIf {
        !local _x || { !alive _x } || { group _x != group (_team select 0) } ||
        { !(assignedTarget _x in [_enemy,objNull]) } || { !(getAttackTarget _x in [_enemy,objNull]) } ||
        { _x checkAIFeature "FIREWEAPON" }
    } >= 0) then { MA_bad = MA_bad + 1 };
};
