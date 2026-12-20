// Purely diagnostic. Each fixture ends with deletion of the complete test group.
AA_setup = {
    params ["_g"];
    if (AA_arm in ["off","deny"]) then {_g enableAttack false};
    if (AA_arm in ["deny","target","strip"]) then {{_x disableAI "TARGET"} forEach units _g};
};
AA_tick = {
    {
        if (alive _x) then {
            private _keys = [currentCommand _x,unitCombatMode _x,combatMode group _x,
                CD_red find assignedTarget _x,CD_red find getAttackTarget _x];
            if (_keys isNotEqualTo (_x getVariable ["AA_last",[]])) then {
                [_x,"change",_keys] call CD_event;
                _x setVariable ["AA_last",_keys];
            };
        };
    } forEach CD_blue;
    if (AA_arm in ["yellow","local"]) exitWith {
        {
            private _own = [_x,"move"] call bcombat_fnc_owner_holds;
            private _on = _x getVariable ["AA_mode",false];
            if (alive _x && {local _x}) then {
                if ((AA_arm=="yellow" || {_own}) && {unitCombatMode _x=="RED"}) then {
                    [_x,"yellow",[]] call CD_event;
                    _x setUnitCombatMode "YELLOW";
                    _x setVariable ["AA_mode",true];
                };
                if (AA_arm=="local" && {!_own} && {_on}) then {
                    [_x,"restore",[]] call CD_event;
                    if (unitCombatMode _x=="YELLOW" && {combatMode group _x=="RED"}) then {_x setUnitCombatMode "RED"};
                    _x setVariable ["AA_mode",false];
                };
            };
        } forEach CD_blue;
    };
    if (AA_arm!="brake") exitWith {};
    {
        private _on = _x getVariable ["AA_brake",false];
        private _held = [_x] call bcombat_fnc_cover_owns_stop;
        if (!_held) then {_x setVariable ["AA_until",nil]};
        private _need = time<(_x getVariable ["AA_until",1e9]) && alive _x && {local _x} && {_held} && {[_x] call bcombat_fnc_in_engine_attack}
            && {!([_x] call bcombat_fnc_cover_moving)} && {vectorMagnitude velocity _x < 1 || {_on}};
        if (_on!=_need && {local _x} && {_on || {!stopped _x}}) then {
            [_x,"brake",[_need]] call CD_event;
            if (_need) then {_x setVariable ["AA_until",time+6]};
            _x stop _need;
            _x setVariable ["AA_brake",_need];
        };
    } forEach CD_blue;
};
