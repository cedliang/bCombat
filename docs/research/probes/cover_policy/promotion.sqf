// A real third member stays attached, pauses, or independently departs.
// Both assignments give the second soldier the same private obligations.
private _spare = _team select 2;
if (_elapsed >= 1.2 && { !("third" in _st) }) then {
	_st set ["third",true];
	isNil {
		[_spare,"third",[_role,[_team] call CR_roster]] call CR_event;
		switch (_role) do {
			case "steady": {};
			case "react": {
				[(getPosATL _spare) vectorAdd [-15,7,0]] call _wall;
				[_spare,_v] call _pass;
			};
			default { doStop _spare; };
		};
	};
};
if (_elapsed >= 2 && { !("between" in _st) }) then {
	_st set ["between",true];
	isNil {
		[_p,"between",[[_team] call CR_roster]] call CR_event;
		if (_role in ["matePrivate","mateOffset"]) then { _p doMove _goal; };
		if (_role == "leaveBack") then {
			[_p] joinSilent (createGroup [west,true]);
			[_p,"absence",[group _p == _g]] call CR_event;
			[_p] joinSilent _g;
			_p doMove _goal;
		};
	};
};
if (_elapsed >= 4.5 && { !("partner" in _st) }) then {
	_st set ["partner",true];
	isNil {
		[_p,"carrier",[[_team] call CR_roster,([_u,"routeGroup",grpNull] call bcombat_fnc_cover_field) == _g,
			([_u] call bcombat_fnc_cover_hold) param [2,[]]]] call CR_event;
		private _peers = [_u,"routePeer",[]] call bcombat_fnc_cover_field;
		[_p,"followers",[_team find (_peers param [0,objNull]),(_peers param [5,[]]) apply {_team find _x},
			_peers param [3,-3],group _p == _g,[_spare,"move"] call bcombat_fnc_owner_holds]] call CR_event;
		[(getPosATL _p) vectorAdd [12,0,0]] call _wall;
		if (_name == "inherit") then { [_p,_v] call _pass; };
	};
};
if (_elapsed >= _stop && { !("lull" in _st) } && { !(_role in ["steady","react"]) }) then {
	[_spare,"release"] call CP_mark;
	_spare doFollow _u;
};
