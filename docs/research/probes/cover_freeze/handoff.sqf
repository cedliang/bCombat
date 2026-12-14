// Transfer during ordinary native dispatch. Only the server owns the experimental state.
// No enemy. No follow-up orders. The mission arm supplies a deliberate individual override.
if (!_hc || { _mode != "detail" } || { worldName != "VR" }) exitWith { false };
BCR_peer = owner HC1;
BCR_ready = [];
BCR_reply = [];
["world",worldName,0] call BCR_log;
call compile preprocessFileLineNumbers "variants.sqf";
private _actors = [];
private _settle = _case == "settle";
private _labels = if (_settle) then { ["zero","short","third","longer","one","three"] }
    else { ["stock","callback","tick","after","limit","mission"] };
{
    private _i = (_forEachIndex + _cycles - 1) mod 6;
    private _u = [west,[2500 + 200*_i,2500,0]] call BCT_spawnUnit;
    (group _u) setBehaviour "COMBAT";
    private _label = ["hit","lightEventHit","lightHit","lightEventHit","lightHit","hit"] select _forEachIndex;
    _u setVariable ["BCR_arm",[_label,"lightEventHit"] select _settle];
    _u setVariable ["BCR_role",[_x,"after"] select _settle];
    _u setVariable ["BCR_wait",[0,0.15,0.35,0.75,1.5,3] select _forEachIndex];
    _u setVariable ["BCR_defer",_cycles > 6 && { _x in ["mission","limit"] }];
    _u setVariable ["BCR_path",[]];
    _u setVariable ["BCR_checks",[]];
    _u addEventHandler ["PathCalculated",{
        ((_this select 0) getVariable "BCR_path") pushBack time;
    }];
    _actors pushBack _u;
} forEach _labels;
{ [[_x,6] call BCT_waitUnitInit,"server unit initialisation"] call BCT_assertTrue } forEach _actors;
_actors call compile preprocessFileLineNumbers "observe_owner.sqf";
private _ids = _actors apply { netId _x };
[[_ids,_settle],{ _this call compile preprocessFileLineNumbers "peer.sqf" }] remoteExec ["spawn",BCR_peer];
if !([{ BCR_ready isNotEqualTo [] },20,0.05] call BCT_waitUntil) exitWith { false };
["ready",BCR_ready,_ids,_labels] call BCR_log;
BCR_toPeer = {
    params ["_u"];
    _u setVariable ["BCR_sent",true];
    [_u,"send"] call BCR_recordOwner;
    private _ok = (group _u) setGroupOwner BCR_peer;
    ["send",netId _u,_ok] call BCR_log;
};
BCR_trialTravel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
    private _actor = _this select 0;
    private _route = _this call BCR_trialTravel;
    if (isNil { _actor getVariable "BCR_issued" }) then {
        _actor setVariable ["BCR_issued",time];
        private _role = _actor getVariable "BCR_role";
        if (_role == "mission") then { _actor setCombatBehaviour "CARELESS" };
        [_actor,"dispatch"] call BCR_recordOwner;
        ["dispatch",netId _actor,_route] call BCR_log;
        if (_role != "after" && { !(_actor getVariable "BCR_defer") }) then { [_actor] call BCR_toPeer };
    };
    _route
};
{
    [_x,"before"] call BCR_recordOwner;
    private _goal = getPosATL _x vectorAdd [14,0,0];
    private _args = [[_goal,objNull,2,createHashMap],objNull,"hit"];
    private _admit = [_x,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,_args] call bcombat_fnc_task_set;
    [_admit,"server cover dispatch"] call BCT_assertTrue;
} forEach _actors;
private _start = time;
private _last = -1;
private _ok = [{
    if (time-_last >= 0.095) then {
        _last = time;
        {
            if (local _x && { !(_x getVariable ["BCR_gone",false]) } && { !isNil { _x getVariable "BCR_issued" } }) then {
                private _role = _x getVariable "BCR_role";
                // Force the limit path in one arm by ignoring callbacks in the server polling code.
                if (_role != "limit" || { time - (_x getVariable "BCR_issued") >= 1 }) then {
                    [_x] call BCR_release;
                };
                if (_x getVariable "BCR_defer" && { !(_x getVariable ["BCR_sent",false]) }
                    && { time - (_x getVariable "BCR_issued") >= 0.35 }) then { [_x] call BCR_toPeer };
                if (_role == "after" && { !(_x getVariable ["BCR_sent",false]) }
                    && { isNil { _x getVariable "BCR_window" } }) then {
                    private _log = _x getVariable "BCR_checks";
                    private _returned = (_log select { _x select 1 == "restore" }) param [0,[time]];
                    if (!_settle || { time - (_returned select 0) >= (_x getVariable "BCR_wait") }) then {
                        [_x] call BCR_toPeer;
                    };
                };
            };
        } forEach _actors;
    };
    BCR_reply isNotEqualTo []
},22,0.01] call BCT_waitUntil;
{ _x call BCR_log } forEach BCR_journal;
if (!_ok) exitWith { false };
BCR_journal = [];
{ _x call BCR_log } forEach (BCR_reply select 1);
{
    ["handoff",netId _x,owner _x,groupOwner (group _x),_x getVariable "BCR_checks"] call BCR_log;
} forEach _actors;
{
    [((group _x) setGroupOwner clientOwner),"server takeover request"] call BCT_assertTrue;
} forEach _actors;
if !([{ _actors findIf { !local _x } == -1 },12,0.02] call BCT_waitUntil) exitWith { false };
sleep 1.5;
{ [_x,"return"] call BCR_recordOwner } forEach _actors;
{ _x call BCR_log } forEach BCR_journal;
bcombat_fnc_hop_probe = BCR_originalHop;
bcombat_fnc_cover_travel = BCR_originalTravel;
[_actors] call BCT_cleanup;
["done",_case,time - _start,BCR_reply select 0] call BCR_log;
true
