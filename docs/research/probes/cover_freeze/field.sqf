// Run the existing damage benchmarks with observers. Write panels also gate knowledge in one trial.
// These observers see unit identities, owner history and a dry-run result, never hidden targets.
private _paired = _case find "Write" >= 0;
private _bench = if (_paired) then { _case select [0,count _case - 5] } else { _case };
private _scenario = switch (_bench) do {
    case "advance": { "advance_normal_damage" };
    case "lull": { "vanilla_180m_damage" };
    case "attack": { "attack_red_damage" };
};
BCB_scenarioManifest = [[BCT_currentTest, _scenario]];
BCR_fieldRows = [];
BCR_listeners = [];
if (_paired) then {
    // Alternate which west team receives no helper knowledge writes. Keep gaze and both native senses.
    BCR_marked = _cycles mod 2;
    BCR_savedReveal = bcombat_fnc_reveal;
    BCR_accept = {
        params ["_u","_enemy","_amount"];
        if (_amount < 0 || { side (group _u) != west }) exitWith { true };
        private _trial = _u getVariable ["BCB_trial",-1];
        private _permit = _trial != BCR_marked;
        BCR_fieldRows pushBack ["boost",_trial,netId _u,time,netId _enemy,_amount,
            _u knowsAbout _enemy,_permit,[_u] call bcombat_fnc_cover_moving];
        _permit
    };
    call compile preprocessFileLineNumbers "measured.sqf";
    ["paired",BCR_marked,bcombat_allow_reveal,bcombat_allow_cqb_radar] call BCR_log;
};
call compile preprocessFileLineNumbers "observe.sqf";
BCR_savedHit = bcombat_fnc_eh_hit;
bcombat_fnc_eh_hit = {
    params ["_u","_source","_magnitude"];
    BCR_fieldRows pushBack ["hit",_u getVariable ["BCB_trial",-1],netId _u,time,_magnitude,damage _u,
        str side (group _u)];
    _this call BCR_savedHit
};
BCR_savedProbe = bcombat_fnc_hop_probe;
BCR_savedOwner = bcombat_fnc_owner_log;
BCR_savedTravel = bcombat_fnc_cover_travel;
bcombat_fnc_hop_probe = {
    private _plan = _this call BCR_savedProbe;
    if (count _this == 2) then {
        _this params ["_u","_goal"];
        private _trigger = [_u,"trigger",""] call bcombat_fnc_cover_field;
        private _why = _plan get "why";
        private _d = _u distance2D _goal;
        private _other = "-";
        if (_why == "too far" && { _d <= 16 } && { _trigger in ["hit","incoming fire"] }) then {
            private _long = [_u,_goal,"",16,false] call BCR_savedProbe;
            _other = _long get "why";
        };
        private _bend = "-";
        private _legs = 0;
        if (_why == "too far" && { _d <= 18 } && { _trigger in ["hit","incoming fire"] }) then {
            if (_other == "") then {
                _bend = "straight";
                _legs = 1;
            } else {
                private _further = [_u,_goal,"",18,true] call BCR_savedProbe;
                _bend = _further get "why";
                _legs = count (_further getOrDefault ["path",[]]);
            };
        };
        BCR_fieldRows pushBack ["plan",_u getVariable ["BCB_trial",-1],netId _u,time,_trigger,_d,_why,_other,_bend,_legs];
    };
    _plan
};
bcombat_fnc_cover_travel = {
    params ["_u","_goal"];
    private _entry = ["native",_u getVariable ["BCB_trial",-1],netId _u,time,
        [_u,"trigger",""] call bcombat_fnc_cover_field,_u distance2D _goal,behaviour _u,
        _u checkAIFeature "AUTOCOMBAT",damage _u];
    private _leg = _u getVariable ["BCR_leg",0];
    _leg = _leg + 1;
    _u setVariable ["BCR_leg",_leg];
    // A callback may follow another order. Keep its timing, owner and command visible.
    if (_leg == 1) then {
        private _id = _u addEventHandler ["PathCalculated", {
            params ["_u","_path"];
            private _leg = _u getVariable ["BCR_readLeg",[]];
            if (_leg isEqualTo []) exitWith {};
            _u setVariable ["BCR_readLeg",nil];
            _leg params ["_trial","_key","_serial","_point","_origin"];
            BCR_fieldRows pushBack ["route",_trial,_key,time,_serial,
                if (_path isEqualTo []) then { -1 } else { (_path select -1) distance2D _point },
                ([_u] call bcombat_fnc_cover_target) isEqualTo _point,currentCommand _u,
                _u distance2D _origin, vectorMagnitude velocity _u, _u distance2D _point,
                time - (_u getVariable ["bcombat_suppression_time",-100])];
        }];
        BCR_listeners pushBack [_u,_id];
    };
    _u setVariable ["BCR_readLeg",[_entry select 1,netId _u,_leg,+_goal,getPosATL _u]];
    BCR_watches pushBack [_u,+_goal,_entry select 1,netId _u,_leg];
    _entry append [_leg,str side (group _u)];
    private _result = _this call BCR_savedTravel;
    BCR_fieldRows pushBack (_entry + [_result]);
    _result
};
bcombat_fnc_owner_log = {
    private _result = _this call BCR_savedOwner;
    _this params ["_u","_activity"];
    if (_activity == "cover") then {
        private _event = (_u getVariable "bcombat_owner_log") select -1;
        BCR_fieldRows pushBack (["owner",_u getVariable ["BCB_trial",-1],netId _u] + _event);
    };
    if (isNil "_result") exitWith {};
    _result
};
["world",worldName,0] call BCR_log;
["listen",true] call BCR_log;
["limits",16,18] call BCR_log;
["field",_scenario,false,bcombat_allow_direct_hop] call BCR_log;
call compile preprocessFileLineNumbers format ["bench\bench_%1.sqf",_bench];
if (_paired) then { bcombat_fnc_reveal = BCR_savedReveal };
removeMissionEventHandler ["EachFrame",BCR_sample];
{
    _x params ["_unit","_id"];
    if (!isNull _unit) then { _unit removeEventHandler ["PathCalculated",_id] };
} forEach BCR_listeners;
bcombat_fnc_eh_hit = BCR_savedHit;
bcombat_fnc_hop_probe = BCR_savedProbe;
bcombat_fnc_cover_travel = BCR_savedTravel;
bcombat_fnc_owner_log = BCR_savedOwner;
{ _x call BCR_log } forEach BCR_fieldRows;
["done",_scenario,count BCR_fieldRows] call BCR_log;
true
