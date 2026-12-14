// Observers for the live benchmarks. Sampled transitions can miss a short
// claim or a new order between samples. These never command a soldier.
// The unmanaged control side never initializes bCombat. Observe the
// engine's formation plan on both sides without a mod eligibility check.
BCB_isFollowing = {
	params ["_u"];
	_u != leader _u && { _u != formLeader _u } && { !stopped _u }
		&& { currentCommand _u in ["", "MOVE"] }
		&& { ((expectedDestination _u) param [1, ""]) in ["DoNotPlanFormation", "FORMATION PLANNED"] }
};

BCB_sampleSlot = {
	params ["_u", "_leader", "_formLeader", "_slot", "_formed", "_now"];
	if (_formLeader != (_u getVariable ["BCB_formLeader", _formLeader])) then {
		_u setVariable ["forms", 1 + (_u getVariable ["forms", 0])];
	};
	_u setVariable ["BCB_formLeader", _formLeader];

	private _start = _u getVariable ["BCB_start", []];
	if (_start isNotEqualTo [] && { _leader != (_start select 0) || { isNull _leader } }) then {
		// A promotion or change of leader censors the old excursion.
		_u setVariable ["away", nil];
		_u setVariable ["near", nil];
		_u setVariable ["BCB_start", nil];
		_start = [];
	};
	if (_u == _leader || { isNull _leader } || { count _slot < 2 } || { _slot isEqualTo [0,0,0] }) exitWith {
		_u setVariable ["near", nil];
		_u setVariable ["BCB_net", nil];
	};
	if (_start isEqualTo []) then {
		_start = [_leader, getPosATL _u, getPosATL _leader, _slot];
		_u setVariable ["BCB_start", _start];
	};
	_u setVariable ["BCB_net", [
		_u distance2D (_start select 1), _leader distance2D (_start select 2), _slot distance2D (_start select 3)
	]];

	private _gap = _u distance2D _slot;
	private _away = _u getVariable ["away", []];
	if (!_formed || { _gap > 3 }) exitWith {
		_u setVariable ["near", nil];
		if (_away isEqualTo [] && { _gap > 3 }) then {
			_u setVariable ["away", getPosATL _u];
			_u setVariable ["depart", 1 + (_u getVariable ["depart", 0])];
		};
	};
	if (_away isEqualTo []) exitWith {};
	private _near = _u getVariable ["near", _now];
	_u setVariable ["near", _near];
	if (_now - _near >= 3) then {
		_u setVariable ["away", nil];
		_u setVariable ["back", 1 + (_u getVariable ["back", 0])];
		if (_u distance2D _away >= 3) then {
			_u setVariable ["walkBack", 1 + (_u getVariable ["walkBack", 0])];
		};
	};
};

// Measure northward gain from the position at release, before another
// claim. Screened samples require a live opposing observer throughout.
BCB_sampleAdvance = {
	params ["_u", "_held", "_opposed", "_exposed", "_now"];
	if (_held) then {
		_u setVariable ["BCB_releaseY", nil];
	} else {
		private _y = (getPosATL _u) select 1;
		if (_u getVariable ["BCB_held", false]) then {
			_u setVariable ["BCB_releaseY", _y];
			_u setVariable ["BCB_releases", 1 + (_u getVariable ["BCB_releases", 0])];
		};
		if (_y - (_u getVariable ["BCB_releaseY", _y]) >= 3) then {
			_u setVariable ["BCB_resumed", 1 + (_u getVariable ["BCB_resumed", 0])];
			_u setVariable ["BCB_releaseY", nil];
		};
	};
	_u setVariable ["BCB_held", _held];
	if (_opposed) then { _u setVariable ["BCB_opposed", 1 + (_u getVariable ["BCB_opposed", 0])] };
	if (!_opposed || _exposed) exitWith { _u setVariable ["BCB_since", nil] };
	private _since = _u getVariable ["BCB_since", _now];
	_u setVariable ["BCB_since", _since];
	if (_now - _since >= 3) then {
		_u setVariable ["BCB_screened", 1 + (_u getVariable ["BCB_screened", 0])];
	};
};

// Freeze the original score first. Remove both opposing teams together,
// leaving the advance order, formation, cover and owners untouched.
BCB_afterContact = {
	params ["_cases", "_seconds"];
	{
		_x params ["_w", "_e"];
		{
			_x setVariable ["BCB_cutY", (getPosATL _x) select 1];
			_x setVariable ["BCB_still", vectorMagnitude velocity _x < 0.3];
		} forEach _w;
		[_e] call BCT_cleanup;
	} forEach _cases;
	private _cut = time;
	while { time - _cut < _seconds } do {
		sleep 0.5;
		{
			private _w = _x select 0;
			_w call BCB_sampleTrialTargets;
			{
				if (isNil { _x getVariable "BCB_ten" } && { (getPosATL _x select 1) - (_x getVariable "BCB_cutY") >= 10 }) then {
					_x setVariable ["BCB_ten", time - _cut];
				};
			} forEach _w;
		} forEach _cases;
	};
	{
		_x params ["_w", "", "", "", "_pairs"];
		private _still = _w select { _x getVariable "BCB_still" };
		private _ten = _w select { !isNil { _x getVariable "BCB_ten" } };
		private _elapsed = 0;
		{ _elapsed = _elapsed + (_x getVariable "BCB_ten") } forEach _ten;
		private _gain = 0;
		{ _gain = _gain + ((getPosATL _x) select 1) - (_x getVariable "BCB_cutY") } forEach _w;
		_pairs append [
			["wCutStill", count _still], ["wStillTen", { _x in _ten } count _still],
			["wTen", count _ten], ["wTenS", if (_ten isEqualTo []) then { "na" } else { (_elapsed / count _ten) toFixed 1 }],
			["wAfter", (_gain / count _w) toFixed 1]
		];
	} forEach _cases;
};
