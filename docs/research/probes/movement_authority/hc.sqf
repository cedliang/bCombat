// For a fresh HC-owned replay, dispatch the same scene to the headless process.
// Only the loopback research mission permits this spawn. Do not install it in a public mission.
if (!isServer || { !_hc }) exitWith { false };
private _peer = owner HC1;
MA_complete = [];
[[ _mode, _case, _window, _cycles ], {
    params ["_mode","_case","_window","_cycles"];
    call compile preprocessFileLineNumbers "tests\helpers.sqf";
    BCR_log = { diag_log text format ["[BCR] %1",_this] };
    private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
    private _ready = [{
        !isNull player && { !_loaded || {
            missionNamespace getVariable ["bcombat_init_done",false] &&
            { missionNamespace getVariable ["cba_settings_ready",false] }
        } }
    },15,0.05] call BCT_waitUntil;
    private _can = _ready && { !hasInterface } && { !isServer } && { clientOwner > 2 } && { _loaded == (_mode != "native") };
    private _settings = [];
    if (_loaded && _can) then {
        bcombat_degradation_distance = -1;
        _settings = ["bcombat_enable","bcombat_allow_reveal","bcombat_allow_hearing","bcombat_degradation_distance",
            "bcombat_allowed_sides"] apply { str (missionNamespace getVariable _x) };
    };
    diag_log text format ["[MA OWNER] %1", [clientOwner,isServer,hasInterface,_ready,productVersion,
        getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),
        getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr"),_settings,_case]];
    private _finished = _can && { call compile preprocessFileLineNumbers "owned.sqf" };
    MA_complete = [clientOwner,_case,_finished,BCT_currentFailures];
    publicVariableServer "MA_complete";
}] remoteExec ["spawn",_peer];
private _done = [{ MA_complete isNotEqualTo [] },145,0.1] call BCT_waitUntil;
diag_log text format ["[MA ACK] %1",MA_complete];
[_done && { MA_complete isEqualTo [_peer,_case,true,[]] },"HC scene verdict"] call BCT_assertTrue;
sleep 1;
_done
