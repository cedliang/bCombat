if (_elapsed >= 0.45 && { !("challenge" in _st) }) then {
	_st set ["challenge",true];
	if (_name == "recheck") then {
		_u setVariable ["BCT_launchCase",["ordinary",_role,{
			params ["_u","_role"];
			[_u,_role,true] call CP_exchange;
		}]];
	} else {
		[_u,_role] call CP_exchange;
	};
};
if (_name == "recheck" && { _elapsed >= 1.6 } && { !(_u getVariable ["CP_intervened",false]) }) then {
	[_u,_role] call CP_exchange;
};
