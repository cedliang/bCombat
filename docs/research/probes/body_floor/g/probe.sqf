// One issued point and one body. Enemy visibility begins at issue in live lanes.
// The point is fixed by the range, never read from a soldier.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _waves = 6;
private _copies = 16;
if (BF_mod) then {
    ["settings",bcombat_enable,bcombat_degradation_distance] call BF_log;
    call BCB_beginIsolationCheck;
};
BF_turnError = { abs (((_this + 540) mod 360) - 180) };
BF_turnSample = {
    private _dt = time - BF_turnStart;
    {
        private _u = _x get "unit";
        private _e = _x get "enemy";
        if (!local _u || {!isNull _e && {!local _e}}) then { _x set ["local",false] };
        if (_x get "shot" >= 0) then { continue };
        private _err = (getDir _u) call BF_turnError;
        if (_err <= 35 && {_x get "sector" < 0}) then {
            _x set ["sector",_dt];
            _x set ["atSector",_err];
            _x set ["sectorState",animationState _u];
        };
        if (animationState _u != ((_x get "initial") select 2) && {_x get "change" == ""}) then {
            _x set ["change",animationState _u];
        };
        if (_err <= 10 && {_x get "body" < 0}) then {
            _x set ["body",_dt];
            _x set ["bodyState",animationState _u];
            _x set ["atBody",getDir _u];
        };
        if (_x get "eye" < 0) then {
            private _v = eyeDirection _u;
            if ((((_v select 0) atan2 (_v select 1)) call BF_turnError) <= 10) then { _x set ["eye",_dt] };
        };
        private _angle = _x get "angle";
        if (_angle > 0) then {
            if (_err <= _angle - 3 && {_x get "start" < 0}) then {
                _x set ["start",_dt];
                _x set ["atStart",_err];
            };
        };
        if (!isNull _e && {_x get "seen" < 0}) then {
            (_u targetKnowledge _e) params ["","_personal","_seen"];
            if (_personal && {_seen >= BF_turnStart}) then {
                _x set ["seen",_dt];
                _x set ["stamp",_seen - BF_turnStart];
            };
        };
        if (stance _u != "STAND") then { _x set ["stand",false] };
        _x set ["maxDist", (_x get "maxDist") max (_u distance2D (_x get "pos"))];
    } forEach BF_turnLanes;
    if (BF_mod) then { BF_turnActors call BCB_sampleTrialTargets };
};
for "_wave" from -1 to (_waves - 1) do {
    BF_turnLanes = [];
    BF_turnActors = [];
    private _live = _wave >= 0;
    private _n = [_copies * 4,9] select _live;
    for "_i" from 0 to (_n - 1) do {
        private _angle = if (_live) then { [0,90,180] select ((_i + _wave + floor (_i / 3)) mod 3) } else { [0,90,180,90] select (_i mod 4) };
        private _watch = _live || {_i mod 4 != 3};
        private _pos = if (_live) then {
            [200 + 3010 * (_i mod 3) + 860 * (_wave mod 3),200 + 3010 * floor (_i / 3) + 870 * floor (_wave / 3),0]
        } else {
            [600 + 70 * (_i mod 16),1400 + 150 * floor (_i / 16),0]
        };
        private _point = _pos vectorAdd [0,80,1.5];
        private _u = [west,_pos] call BCT_spawnUnit;
        _u setPosATL _pos;
        _u setDir (360 - _angle);
        (group _u) setFormDir (360 - _angle);
        (group _u) setBehaviour "COMBAT";
        (group _u) setCombatMode "YELLOW";
        _u setUnitPos "UP";
        _u disableAI "PATH";
        private _e = objNull;
        BF_turnActors pushBack _u;
        if (BF_mod) then { [_u,_i] call BCB_watchTrialUnit };
        if (_live) then {
            isNil {
                _e = [east,_pos vectorAdd [0,80,0]] call BCT_spawnUnit;
                _e hideObjectGlobal true;
                _e setPosATL (_pos vectorAdd [0,80,0]);
                _e disableAI "ALL";
                _e allowDamage false;
                _e setDir 180;
                BF_turnActors pushBack _e;
                if (BF_mod) then { [_e,_i] call BCB_watchTrialUnit };
            };
        };
        private _record = createHashMapFromArray [
            ["unit",_u],["enemy",_e],["pos",_pos],["point",_point],["angle",_angle],["watch",_watch],
            ["start",-1],["sector",-1],["atSector",-1],["sectorState",""],["atStart",-1],["change",""],["body",-1],["eye",-1],["shot",-1],["seen",-1],["stamp",-1],
            ["atBody",-1],["bodyState",""],["atShot",[]],["local",true],["stand",true],["maxDist",0]
        ];
        BF_turnLanes pushBack _record;
        _u setVariable ["BF_turn",_record];
        _u addEventHandler ["FiredMan",{
            params ["_u","_weapon","","","","","_round"];
            private _r = _u getVariable "BF_turn";
            if (_weapon == primaryWeapon _u && {_r get "shot" < 0}) then {
                _r set ["shot",time - BF_turnStart];
                private _v = velocity _round;
                _r set ["atShot",[getDir _u,stance _u,(_v select 0) atan2 (_v select 1),animationState _u,local _u]];
                _u disableAI "FIREWEAPON";
            };
        }];
    };
    sleep 1.25;
    private _eh = -1;
    isNil {
        {
            private _u = _x get "unit";
            private _e = _x get "enemy";
            _x set ["initial",[getDir _u,stance _u,animationState _u,behaviour _u,currentCommand _u,
                if (_live) then {_u knowsAbout _e} else {0},_u getVariable ["bcombat_init_done",false],
                _u ammo primaryWeapon _u,combatMode group _u]];
        } forEach BF_turnLanes;
        BF_turnStart = time;
        {
            private _u = _x get "unit";
            private _e = _x get "enemy";
            if (_x get "watch") then { _u doWatch (_x get "point") };
            if (_live) then {
                _e hideObjectGlobal false;
                _x set ["open",[!isObjectHidden _e,[_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e],_u distance2D _e]];
            };
        } forEach BF_turnLanes;
        call BF_turnSample;
        _eh = addMissionEventHandler ["EachFrame",{call BF_turnSample}];
    };
    private _end = BF_turnStart + ([3,7] select _live);
    waitUntil { time >= _end || {_live && {BF_turnLanes findIf { _x get "shot" < 0 } < 0}} };
    isNil {
        removeMissionEventHandler ["EachFrame",_eh];
        {
            private _u = _x get "unit";
            ["turn",_wave,_forEachIndex,_x get "pos",_x get "angle",_x get "watch",_x get "initial",_x getOrDefault ["open",[]],
                _x get "local",_x get "stand",_x get "maxDist",_x get "start",_x get "sector",_x get "atSector",
                _x get "body",_x get "atBody",_x get "bodyState",_x get "eye",_x get "seen",_x get "stamp",
                _x get "shot",_x get "atShot",time - BF_turnStart,getDir _u,animationState _u,
                _x get "atStart",_x get "sectorState",_x get "change"] call BF_log;
            if (_x get "watch" && {isNull assignedTarget _u}) then { _u doWatch objNull };
        } forEach BF_turnLanes;
    };
    [BF_turnActors] call BCT_cleanup;
};
if (BF_mod) then {
    ["isolation",values BCB_foreignEvents] call BF_log;
    ["watch"] call BCB_endIsolationCheck;
};
