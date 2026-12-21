// Hold the measured level across just the unscheduled dispatch. Distances
// and command labels are real. Other cases vary one permission instead.
CD_parentTravel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
    private _actor = _this select 0;
    private _lane = _actor getVariable ["CD_guard",-1];
    if (_lane<0 || {!isNil {_actor getVariable "CD_probed"}}) exitWith {_this call CD_parentTravel};
    _actor setVariable ["CD_probed",true];
    private _prior = _actor getVariable ["bcombat_suppression_level",0];
    private _level = [25,26,0,0,70,70,0,0] select _lane;
    _actor setVariable ["bcombat_suppression_level",_level];
    private _led = bcombat_fnc_is_player_led;
    if (_lane==4) then {bcombat_fnc_is_player_led = {true}};
    if (_lane==5) then {_actor forceSpeed 2};
    if (_lane==7) then {leader _actor setVariable ["BIS_fnc_moduleRemoteControl_owner",_actor]};
    private _before = [currentCommand _actor,_actor distance2D (_this select 1),unitCombatMode _actor,getForcedSpeed _actor];
    private _answer = _this call CD_parentTravel;
    [_actor,"permission",[_lane,_before,_answer,_level]] call CD_event;
    bcombat_fnc_is_player_led = _led;
    if (_lane==7) then {leader _actor setVariable ["BIS_fnc_moduleRemoteControl_owner",nil]};
    _actor setVariable ["bcombat_suppression_level",_prior];
    _answer
};
