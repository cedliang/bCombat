params ["_op","_args"];
if (_op == "sites") exitWith {
    MA_roles = _args;
    private _limit = diag_tickTime + 10;
    waitUntil {
        sleep 0.05;
        diag_tickTime > _limit || {
            MA_roles findIf {
                private _local = (_x select 1) == clientOwner;
                private _r = MA_rosters select (_x select 0);
                local group (_r select 0) != _local || { _r findIf { local _x != _local } >= 0 }
            } < 0
        }
    };
    [diag_tickTime <= _limit]
};
if (_op == "batch") exitWith {
    private _what = _args select 0;
    isNil {
        {
            _x params ["_n","_id","_prior","_action","_old","_north","_south"];
            private _u = (MA_rosters select _n) select 1;
            if (_id == clientOwner) then {
                if (_what == "seed" && _prior) then { _u doMove _old };
                if (_what == "owner") then { _u doMove _south };
            } else {
                if (_what == "replica") then {
                    switch (_action) do {
                        case "move": { _u doMove _north };
                        case "radioMove": { _u commandMove _north };
                        case "stop": { doStop _u };
                        case "radioStop": { commandStop _u };
                    };
                };
            };
        } forEach MA_roles;
    };
    [true]
};
if (_op == "read") exitWith {
    { [_args select 0,_x select 0] call MA_readGroup } forEach MA_roles;
    [true]
};
if (_op == "attach") then { MA_commonNode = compile preprocessFileLineNumbers "peer.sqf" };
_this call MA_commonNode
