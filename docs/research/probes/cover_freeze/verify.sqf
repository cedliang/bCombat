// Resolve inherited values on the running server. The manifest also identifies the test addon.
params ["_u", "_arm", "_control", "_entries"];
_control params ["_class", "_machine", "_skipDanger", "_values"];
private _config = if (isNull _u) then { configFile >> "CfgVehicles" >> _class } else { configOf _u };
private _formation = getText (_config >> "fsmFormation");
private _danger = getText (_config >> "fsmDanger");
private _fsm = configFile >> "CfgFSMs" >> _formation;
private _read = [];
if (_formation != "") then {
    _read = _entries apply {
        private _node = _fsm >> "States";
        { _node = _node >> _x } forEach _x;
        getText _node
    };
};
private _ok = configName _config == _class && { _formation == _machine }
    && { if (_skipDanger) then { _danger == "-" } else { (toLower _danger) find "bcombat" >= 0 } }
    && { _formation == "" || { getText (_fsm >> "initState") == "Init" } }
    && { _read isEqualTo _values };
if (isNull _u) exitWith {
    if (_formation != "") then {
        private _states = "true" configClasses (_fsm >> "States");
        private _names = _states apply { getText (_x >> "name") };
        private _links = [];
        { _links append ("true" configClasses (_x >> "Links")) } forEach _states;
        _ok = _ok && { count _names == 18 && { count _links == 38 } }
            && { _names isEqualTo (_states apply { configName _x }) }
            && { _links findIf { !(getText (_x >> "to") in _names) } < 0 };
        ["preflight",_class,_formation,count _names,count _links,_ok] call BCR_log;
    };
    _ok
};
["actor",_arm,typeOf _u,_formation,_skipDanger,_read,_ok] call BCR_log;
[_ok,format ["test actor %1 inherits the requested states",_arm]] call BCT_assertTrue;
