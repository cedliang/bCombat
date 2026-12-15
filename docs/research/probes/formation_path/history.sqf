// All positions are relative to the original lane centre. Preserve callback Z
// verbatim on flat VR (the origin is at height zero). Compare XY only.
FP_log = [];
FP_units = [];
FP_capture = {
    params ["_man","_kind",["_extra",[]]];
    if (isNil { _man getVariable "FP_lane" }) exitWith {};
    isNil {
        (_man getVariable "FP_lane") params ["_id","_origin"];
        private _peer = _man getVariable ["BCR_partner",objNull];
        private _pair = [_man,_peer];
        private _src = _man getVariable ["FP_source",objNull];
        private _ed = expectedDestination _man;
        private _d = _ed param [0,[]];
        private _goal = [_man] call bcombat_fnc_cover_target;
        private _g = group _man;
        FP_log pushBack ["fp",_id,time,diag_frameNo,_kind,_extra,
            (getPosATL _man) vectorDiff _origin,vectorMagnitude velocity _man,getDir _man,
            currentCommand _man,getUnitState _man,_ed param [1,""],
            if (_d isEqualTo []) then { [] } else { _d vectorDiff _origin },_ed param [2,false],
            (formationPosition _man) vectorDiff _origin,formation _g,
            _pair find (leader _g),_pair find (formationLeader _man),_pair find (formLeader _man),
            getForcedSpeed _man,if (isNull _peer) then { [] } else { (getPosATL _peer) vectorDiff _origin },
            if (isNull _src) then { -1 } else { _man knowsAbout _src },
            if (_goal isEqualTo []) then { [] } else { _goal vectorDiff _origin },
            [_man] call bcombat_fnc_hop_active,local _man,stance _man];
    };
};

FP_attach = {
    params ["_man","_id","_origin"];
    _man setVariable ["FP_lane",[_id,_origin]];
    _man addEventHandler ["PathCalculated",{
        params ["_man","_points"];
        private _origin = (_man getVariable "FP_lane")#1;
        [_man,"path",_points apply { _x vectorDiff _origin }] call FP_capture;
    }];
    private _g = group _man;
    _g setVariable ["FP_subject",_man];
    {
        _g addEventHandler [_x,{
            params ["_g","_value"];
            private _man = _g getVariable "FP_subject";
            if (_value isEqualType objNull) then { _value = [_man,_man getVariable ["BCR_partner",objNull]] find _value };
            [_man,_thisEvent,[_value]] call FP_capture;
        }];
    } forEach ["LeaderChanged","FormationChanged","CommandChanged"];
    FP_units pushBack _man;
    [_man,"created"] call FP_capture;
};
FP_monitor = addMissionEventHandler ["EachFrame",{
    { [_x,"frame"] call FP_capture } forEach FP_units;
}];

// Observe the selected point before admission, then owner phases independently.
// The original owner log and the historical reader remain authoritative.
FP_dispatch = bcombat_fnc_cover_dispatch;
bcombat_fnc_cover_dispatch = {
    private _fpMan = (_this#0) get "unit";
    if (!isNil { _fpMan getVariable "FP_lane" }) then {
        [_fpMan,"selected",((_this#1)#0) vectorDiff ((_fpMan getVariable "FP_lane")#1)] call FP_capture;
    };
    _this call FP_dispatch
};
FP_owner = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
    if (_this#1 == "cover") then { [_this#0,"owner",[_this#2,_this param [3,""]]] call FP_capture };
    _this call FP_owner
};
