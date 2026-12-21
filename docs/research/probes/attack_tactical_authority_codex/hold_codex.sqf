// Diagnostic comparison only, one start per late lane. No other cap borrowed.
if (AA_arm in ["zero","slow","blue"] && {time-CD_zero >= 19}) then {
    {
        private _u = _x;
        private _now = time-CD_zero;
        if (isNil {_u getVariable "CD_used"} && {_now<23 && {currentCommand _u=="ATTACK"}}
            && {[_u] call bcombat_fnc_cover_owns_stop && {getForcedSpeed _u < 0 && {vectorMagnitude velocity _u < 0.5}}}) then {
            _u setVariable ["CD_used",true];
            [_u,"brake",[true]] call CD_event;
            if (AA_arm=="blue") then {
                private _old = unitCombatMode _u;
                _u setUnitCombatMode "BLUE";
                if (unitCombatMode _u=="BLUE") then {_u setUnitCombatMode _old};
            } else {
                private _cap = [0,0.01] select (AA_arm=="slow");
                _u forceSpeed _cap;
                _u setVariable ["CD_cap",_cap];
            };
        };
        if (_now>=27 && {!isNil {_u getVariable "CD_cap"}}) then {
            if (getForcedSpeed _u == (_u getVariable "CD_cap")) then {_u forceSpeed -1};
            _u setVariable ["CD_cap",nil];
            [_u,"brake",[false]] call CD_event;
        };
    } forEach CD_blue;
};
