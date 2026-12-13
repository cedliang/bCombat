	// Insertion points are separated by the divider. The stock harness never loads this file.
	private _audit = { diag_log text format ["[BCRA] %1", _this] };
	BCRA_outside = [];
	["begin", _name, time, clientOwner, bcombat_degradation_distance, bcombat_cover_radius,
		bcombat_suppressive_fire_duration_infantry, bcombat_suppressive_fire_duration,
		(cba_settings_default getVariable ["bcombat_suppressive_fire_duration_infantry", []]) param [0,-1],
		allUnits apply { [netId _x, typeOf _x, local _x, isPlayer _x, getPosATL _x] }] call _audit;
// ----
	private _observed = [];
	{
		_x params ["_a", "_b", "_wall", "_base"];
		private _goal = if (_live) then { _base } else { _base vectorAdd [_order select 0, _order select 1, 0] };
		_observed pushBack [_goal, 1e9, -1, -1, 0];
		["initial", _name, _forEachIndex, time, [_a,_b] apply {
			[netId _x, local _x, owner _x, alive _x, _x getVariable ["bcombat_init_done",false],
				behaviour _x, combatMode _x, _x checkAIFeature "PATH"]
		}, _a knowsAbout _b, _b knowsAbout _a, _a distance2D _b,
			currentCommand _a, _a distance2D _goal, isNull _wall, _wall distance2D _base] call _audit;
	} forEach _cases;
	private _maxStep = 0;
// ----
			private _ob = _observed select _forEachIndex;
			_maxStep = _maxStep max _dt;
			if (!_live) then {
				private _g = _ob select 0;
				private _left = _unit distance2D _g;
				_ob set [1, (_ob select 1) min _left];
				if (_left < 1.5 && { (_ob select 3) < 0 }) then { _ob set [3, time - _t0] };
				if ((_ob select 2) < 0 && { currentCommand _unit == "MOVE" }) then {
					private _d = expectedDestination _unit;
					if ((_d param [1,""]) == "LEADER PLANNED" && { (_d select 0) distance2D _g < 0.2 }) then {
						_ob set [2, time - _t0];
					};
				};
				if ((([_unit] call bcombat_fnc_cover_hold) param [3,-1]) > 0) then { _ob set [4, 1] };
			};
// ----
		["end", _name, _forEachIndex, time - _t0, _samples, _maxStep, alive _unit, alive _shooter,
			local _unit, local _shooter, _observed select _forEachIndex,
			[_unit, "released"] call BCT_ownerEntries, +BCRA_outside] call _audit;
// ----
	if ((_trial < 0) != (_sourceTrial < 0)) then {
		BCRA_outside pushBackUnique [_kind, netId _unit, _trial, netId _source, _sourceTrial];
	};
