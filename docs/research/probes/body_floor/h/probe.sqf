// Can the MX discharge during the crouched forward stride? No aim commands.
// A separate trigger range has no enemies. Then fresh lanes face one inert enemy at 50 m.
["settings",BF_mod,missionNamespace getVariable ["bcombat_enable",false],
    missionNamespace getVariable ["bcombat_degradation_distance",-1],allPlayers apply {getPosATL _x}] call BF_log;
BF_run = "amovpknlmrunsraswrfldf";
BF_ready = "amovpknlmstpsraswrfldnon";
BF_tac = "amovpknlmtacsraswrfldf";
{
    private _c = configFile >> "CfgMovesMaleSdr" >> "States" >> _x;
    ["state",_x,getNumber (_c >> "disableWeapons"),getNumber (_c >> "disableWeaponsLong")] call BF_log;
} forEach [BF_ready,BF_run,BF_tac,"amovpercmrunsraswrfldf","amovpercmtacsraswrfldf"];
BF_locks = {
    params ["_u"];
    ["MOVE","TARGET","AUTOTARGET","FIREWEAPON"] apply { _u checkAIFeature _x }
};
private _contact = [["native","auto","order","tacAuto","tacOrder"],["still","auto","order"]] select BF_mod;
private _range = [["static","duplicate","trigger","tacTrigger"],["static","duplicate","trigger"]] select BF_mod;
for "_wave" from -1 to (ceil (16 * count _contact / 9) - 1) do {
    BF_lanes = [];
    private _units = [];
    private _dry = _wave < 0;
    private _cases = [_contact,_range] select _dry;
    for "_j" from 0 to ([8,16 * count _range - 1] select _dry) do {
        private _id = _wave*9 + _j;
        if (_dry) then { _id = 100 + _j };
        if (!_dry && {_id >= 16 * count _cases}) exitWith {};
        private _method = _cases select (([_id,_j] select _dry) mod count _cases);
        private _drive = !(_method in ["native","still","static","duplicate"]);
        private _stride = [BF_run,BF_tac] select (_method find "tac" == 0);
        private _at = [200 + 3000 * (_j mod 3) + 850 * (_wave mod 3),
            200 + 3000 * floor (_j/3) + 850 * floor (_wave/3),0];
        if (_dry) then { _at = [2472 + 3000 * floor (_j/32) + 5 * (_j mod 32),2530,0] };
        isNil {
            private _u = [west,_at] call BCT_spawnUnit;
            _units pushBack _u;
            _u allowDamage false;
            _u disableAI "MOVE";
            _u disableAI "FIREWEAPON";
            _u setUnitPos "MIDDLE";
            _u setDir 0;
            (group _u) setCombatMode "YELLOW";
            private _e = objNull;
            if (!_dry) then {
                _e = [east,_at vectorAdd [0,50,0]] call BCT_spawnUnit;
                _units pushBack _e;
                _e allowDamage false;
                _e disableAI "ALL";
                _e setUnitPos "UP";
                (group _u) reveal [_e,4];
            };
            private _shots = [];
            _u setVariable ["shots",_shots];
            _u addEventHandler ["FiredMan",{
                params ["_u","_weapon","_muzzle","_mode","_ammo","","_bullet"];
                private _hop = _u getVariable ["bcombat_hop",createHashMap];
                (_u getVariable "shots") pushBack [time,animationState _u,stance _u,getDir _u,getPosASL _u,
                    velocity _u,_weapon,_mode,_ammo,vectorMagnitude velocity _bullet,[_u] call BF_locks,
                    _hop getOrDefault ["result","none"],_hop getOrDefault ["braked",false],local _u];
            }];
            BF_lanes pushBack [_id,_method,_u,_e,_shots,_drive,_stride];
        };
    };
    sleep 1.1;
    isNil {
        {
            _x params ["_id","_method","_u","_e","","_drive","_stride"];
            _u switchMove BF_ready;
            if (_drive || {_method == "native"}) then { _u enableAI "MOVE" };
            private _goal = (getPosATL _u) vectorAdd [0,11,0];
            private _init = [local _u,stance _u,animationState _u,getDir _u,unitCombatMode _u,currentWeapon _u,
                _u ammo currentWeapon _u,[_u] call BF_locks,_u getVariable ["bcombat_init_done",false]];
            if (!isNull _e) then {
                _init append [_u knowsAbout _e,_u distance2D _e,[_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]];
            };
            private _plan = createHashMap;
            if (_drive && BF_mod) then { _plan = [_u,_goal,"crouch"] call bcombat_fnc_hop_probe };
            private _hop = createHashMap;
            private _mark = [_u] call BF_clock;
            if (_method == "native") then { _u doMove _goal };
            if (_drive) then {
                if (BF_mod) then {
                    _hop = [_u,_plan] call bcombat_fnc_hop_start;
                } else {
                    _u disableAI "MOVE";
                    _u playMoveNow _stride;
                    _u playMove _stride;
                    _u playMove _stride;
                };
            };
            // Track the actual run, motion, local ownership, foreign targeting and brake.
            _x append [_mark,_init,_hop,[],[],[true,false,-1,-1,0,-1,false]];
        } forEach BF_lanes;
        BF_begin = [diag_frameNo,diag_tickTime,time];
        BF_each = addMissionEventHandler ["EachFrame",{
            {
                _x params ["","_method","_u","_e","","_drive","_stride","_mark","","_hop","_cue","_track","_stats"];
                private _dt = time - (_mark select 0);
                [_u,_mark] call BF_clock;
                private _gain = (getPosASL _u select 1) - (_mark select 1 select 1);
                private _run = animationState _u == _stride;
                _track pushBack [time,_gain];
                if (!local _u || {!alive _u} || {!isNull _e && {!local _e || {!alive _e}}}) then { _stats set [0,false] };
                if (!isNull assignedTarget _u && {assignedTarget _u != _e}) then { _stats set [1,true] };
                if (_run && {velocity _u select 1 > 1}) then {
                    if (_stats select 2 < 0) then { _stats set [2,_dt] };
                    _stats set [3,_dt];
                };
                _stats set [4,_gain max (_stats select 4)];
                if (_dt >= 0.85 && {_cue isEqualTo []}) then {
                    _u enableAI "FIREWEAPON";
                    _cue append [time,_dt,animationState _u,_gain,velocity _u select 1,[_u] call BF_locks,
                        currentCommand _u,assignedTarget _u == _e,currentMuzzle _u,currentWeaponMode _u];
                    if (_method in ["order","tacOrder"]) then { _u doFire _e };
                    if (isNull _e) then { _u forceWeaponFire [currentMuzzle _u,"Single"] };
                };
                if (_dt >= 0.85 && {_run} && {velocity _u select 1 > 1} && {_gain >= 0.5}) then { _stats set [6,true] };
                if (!BF_mod && {_drive} && {_stats select 5 < 0} && {_gain >= 10.37 || {_dt >= 4.2}}) then {
                    _u playMoveNow BF_ready;
                    _stats set [5,_dt];
                };
            } forEach BF_lanes;
        }];
    };
    waitUntil { time - (BF_begin select 2) >= 5.25 };
    isNil {
        removeMissionEventHandler ["EachFrame",BF_each];
        ["wave",_wave,diag_frameNo - (BF_begin select 0),diag_tickTime - (BF_begin select 1),time - (BF_begin select 2)] call BF_log;
        {
            _x params ["_id","_method","_u","_e","_shots","_drive","_stride","_mark","_init","_hop","_cue","_track","_stats"];
            private _end = [animationState _u,stance _u,getDir _u,velocity _u select 1,getPosASL _u,[_u] call BF_locks,
                _hop getOrDefault ["result",""],currentCommand _u,_u ammo primaryWeapon _u];
            ["lane",_id,_method,_init,_mark,_cue,_stats,_end,count _shots,_stride] call BF_log;
            {
                private _t = _x select 0;
                private _y = (_x select 4 select 1) - (_mark select 1 select 1);
                // Consecutive frames may repeat exactly between distant AI updates.
                private _i = _track findIf { _x select 0 >= _t - 0.32 };
                private _j = _track findIf { _x select 0 >= _t + 0.32 };
                private _before = if (_i < 0) then {-1} else {_y - (_track select _i select 1)};
                private _after = if (_j < 0) then {-1} else {(_track select _j select 1) - _y};
                ["shot",_id,_t - (_cue select 0),_y,_before,_after,_x] call BF_log;
            } forEach _shots;
            if (!BF_mod && {_drive}) then { _u enableAI "MOVE" };
        } forEach BF_lanes;
    };
    [_units] call BCT_cleanup;
};
