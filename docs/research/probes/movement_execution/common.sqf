// Shared stimulus and per-frame travel observer.

// A stream of rounds past _u from _s, following _u as it moves: 1.2-2 m beside the body, alternating sides, so the
// soldier gets no pause in the fire by leaving the start.
MX_stream = {
	params ["_u", "_s", "_until"];
	[{
		params ["_args", "_handle"];
		_args params ["_u", "_s", "_until", "_n", "_next"];
		if (time >= _until || { isNull _u } || { isNull _s }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
		if (time < _next) exitWith {};
		_args set [4, time + 0.12];
		_args set [3, _n + 1];
		private _from = (getPosASL _s) vectorAdd [0, 0, 1.4];
		private _body = (getPosASL _u) vectorAdd [0, 0, 1.1];
		private _line = vectorNormalized (_body vectorDiff _from);
		private _side = vectorNormalized (_line vectorCrossProduct [0, 0, 1]);
		private _aim = _body vectorAdd (_side vectorMultiply ((1.2 + 0.2 * (_n mod 5)) * ([-1, 1] select (_n mod 2))));
		private _way = vectorNormalized (_aim vectorDiff _from);
		private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
		_b setPosASL (_from vectorAdd (_way vectorMultiply 1.5));
		_b setVectorDir _way;
		_b setVelocity (_way vectorMultiply 800);
		_b setShotParents [_s, _s];
	}, 0, [_u, _s, _until, 0, 0]] call CBA_fnc_addPerFrameHandler;
};

// Observes _u's trip to _goal on every frame. Wall contact is a body segment at 1 m that hits solid geometry between
// two successive positions.
MX_observe = {
	params ["_u", "_goal", ["_near", 1.2], ["_stop", true]];
	private _walls = [_u, ((getPosATL _u) vectorAdd _goal) vectorMultiply 0.5, (_u distance2D _goal) / 2 + 12] call bcombat_fnc_hop_boxes_collect;
	private _rec = createHashMapFromArray [
		["u", _u], ["goal", _goal], ["t0", time], ["last", getPosASL _u], ["lastT", time], ["path", 0], ["first", -1], ["arrive", -1],
		["closest", _u distance2D _goal], ["still", -1], ["stall", 0], ["stalls", 0], ["total", 0], ["pierce", 0], ["prone", 0],
		["shots", 0], ["walls", _walls], ["near", _near], ["stop", _stop], ["start", getPosASL _u], ["paths", 0], ["slowAt", []], ["states", []], ["low", 0]
	];
	_u setVariable ["MX_rec", _rec];
	_u addEventHandler ["FiredMan", { private _r = (_this select 0) getVariable "MX_rec"; _r set ["shots", (_r get "shots") + 1]; }];
	_u addEventHandler ["PathCalculated", { private _r = (_this select 0) getVariable "MX_rec"; _r set ["paths", (_r get "paths") + 1]; }];
	_rec set ["pfh", [{
		params ["_rec", "_handle"];
		private _u = _rec get "u";
		if (isNull _u || { !local _u } || { "done" in _rec }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
		// A cover task's trip is over once the task lets go of the walk.
		if (_rec getOrDefault ["task", false] && { !([_u] call bcombat_fnc_cover_moving) }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
		private _now = time - (_rec get "t0");
		private _dt = time - (_rec get "lastT");
		if (_dt <= 0) exitWith {};
		_rec set ["lastT", time];
		private _p = getPosASL _u;
		private _was = _rec get "last";
		private _step = _p distance2D _was;
		private _d = _u distance2D (_rec get "goal");
		_rec set ["closest", (_rec get "closest") min _d];
		if (_step > 0.001) then {
			_rec set ["path", (_rec get "path") + _step];
			private _sv = _u getVariable ["bcombat_hop", createHashMap];
			private _rel = (_p vectorDiff (_rec get "start")) apply { _x toFixed 1 };
			private _aim = _sv getOrDefault ["aim", []];
			(_rec getOrDefault ["track", [], true]) pushBack [_now toFixed 1, _rel select 0, _rel select 1, if (_aim isEqualTo []) then { "" } else { (((_aim vectorDiff (_rec get "start")) select [0, 2]) apply { _x toFixed 1 }) joinString "," }];
			// Rays pass through some walls (lib/hop.sqf), so test the footprints: a body centre inside one is contact.
			if ((_rec get "walls") isNotEqualTo [] && { !([_u, _was, _p, 0, _rec get "walls", true] call bcombat_fnc_hop_boxes_clear) }) then {
				_rec set ["pierce", (_rec get "pierce") + 1];
				_rec set ["hitAt", [_now, (_was vectorDiff (_rec get "start")) apply { _x toFixed 2 }, (_p vectorDiff (_rec get "start")) apply { _x toFixed 2 }]];
			};
			_rec set ["last", _p];
		};
		if ((_rec get "first") < 0 && { _p distance2D (_rec get "start") >= 0.4 }) then { _rec set ["first", _now] };
		if ((_rec get "arrive") >= 0) exitWith {};
		// As the cover task does, stop him at the spot. The trip is over.
		if (_d <= (_rec get "near")) exitWith { _rec set ["arrive", _now]; if (_rec get "stop") then { doStop _u }; };
		if (weaponLowered _u) then { _rec set ["low", (_rec get "low") + _dt] };
		if (vectorMagnitude velocity _u < 0.5) then {
			if ((_rec get "still") < 0) then {
				_rec set ["still", _now];
				private _sv = _u getVariable ["bcombat_hop", createHashMap];
				private _aim = _sv getOrDefault ["aim", []];
				_rec set ["stopAs", format ["%1,%2 dir%3 aim%4 at %5 m %6 %7", ((_p select 0) - ((_rec get "start") select 0)) toFixed 1, ((_p select 1) - ((_rec get "start") select 1)) toFixed 1,
					round getDir _u, if (_aim isEqualTo []) then { -1 } else { round (_u getDir _aim) }, if (_aim isEqualTo []) then { -1 } else { (_u distance2D _aim) toFixed 1 }, _sv getOrDefault ["leg", -1], animationState _u]];
			};
			_rec set ["total", (_rec get "total") + _dt];
			private _long = _now - (_rec get "still");
			if (_long > (_rec get "stall")) then {
				_rec set ["stall", _long];
				_rec set ["slowAt", [_rec get "still", _d, stance _u, (getUnitState _u), currentCommand _u]];
			};
		} else {
			// Count the stop that just ended when it was a visible one.
			if ((_rec get "still") >= 0) then {
				if (_now - (_rec get "still") >= 0.3) then { (_rec getOrDefault ["stopLog", [], true]) pushBack format ["%1 s @%2: %3 > dir%4", (_now - (_rec get "still")) toFixed 2, (_rec get "still") toFixed 1, _rec getOrDefault ["stopAs", ""], round getDir _u] };
				if (_now - (_rec get "still") >= 1 && { (_rec get "first") >= 0 }) then { _rec set ["stalls", (_rec get "stalls") + 1] };
				_rec set ["still", -1];
			};
		};
	}, 0, _rec] call CBA_fnc_addPerFrameHandler];
	_rec
};

MX_result = {
	params ["_rec", "_extra"];
	private _u = _rec get "u";
	{ diag_log text format ["[STOP] %1 %2 %3", _extra select 0 select 1, _forEachIndex, _x] } forEach (_rec getOrDefault ["stopLog", []]);
	if ((_rec get "pierce") > 0 || { !isNil "MX_trackAll" }) then {
		diag_log text format ["[TRACK] contact %1 %2", _extra select 0, _rec get "hitAt"];
		private _line = [];
		{
			_line pushBack format ["%1:%2,%3>%4", _x select 0, _x select 1, _x select 2, _x select 3];
			if (count _line == 12) then { diag_log text ("[TRACK] " + (_line joinString " ")); _line = [] };
		} forEach (_rec get "track");
		diag_log text ("[TRACK] " + (_line joinString " "));
	};
	private _r = { (round (_this * 100)) / 100 };
	(_extra + [
		["first", (_rec get "first") call _r], ["arrive", (_rec get "arrive") call _r], ["closest", (_rec get "closest") call _r],
		["end", (_u distance2D (_rec get "goal")) call _r], ["stall", (_rec get "stall") call _r], ["total", (_rec get "total") call _r],
		["path", (_rec get "path") call _r], ["pierce", _rec get "pierce"], ["shots", _rec get "shots"], ["paths", _rec get "paths"],
		["low", (_rec get "low") call _r], ["yield", _rec getOrDefault ["yield", 0]], ["beh", combatBehaviour _u], ["hitAt", str (_rec getOrDefault ["hitAt", []])], ["cmd", currentCommand _u], ["slowAt", str (_rec get "slowAt")]
	]) call MX_row;
};
