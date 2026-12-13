params ["_op", "_args"];
switch (_op) do {
	case "attach": {
		_args params ["_pair", "_sourceId", "_listenerId", "_here", "_reverse"];
		BCR_pair = _pair;
		BCR_trial = 0;
		BCR_tokens = [];
		private _limit = diag_tickTime + 10;
		waitUntil {
			sleep 0.05;
			BCR_source = objectFromNetId _sourceId;
			BCR_listener = objectFromNetId _listenerId;
			diag_tickTime > _limit || {
				!isNull BCR_source && { !isNull BCR_listener }
				&& { local BCR_source == _here } && { local BCR_listener != _here }
			}
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		private _mine = [BCR_listener, BCR_source] select _here;
		_mine disableAI "MOVE";
		_mine disableAI "TARGET";
		_mine disableAI "AUTOTARGET";
		_mine setDir ([0, 180] select _here);
		(group _mine) setCombatMode "BLUE";
		if (!_here) then {
			_mine disableAI "FIREWEAPON";
			(group _mine) setBehaviour "SAFE";
		};
		BCR_capture = {
			params ["_name", "_event"];
			private _who = _event param [0, objNull];
			private _token = _event param [6, objNull];
			private _id = -1;
			if (!isNull _token) then {
				BCR_tokens pushBackUnique _token;
				_id = BCR_tokens find _token;
			};
			[_name, [netId _who, local _who, local BCR_listener, _event apply { typeName _x },
				_id, !isNull _token && { local _token }, _who ammo primaryWeapon _who,
				if (count _event > 7 && { (_event select 7) isEqualType objNull }) then {
					[isNull (_event select 7), (_event select 7) isEqualTo _who]
				} else { [] }]] call BCR_emit;
		};
		private _list = [
			["Fired", { ["Fired", _this] call BCR_capture }],
			["FiredMan", { ["FiredMan", _this] call BCR_capture }]
		];
		if (_reverse) then { reverse _list };
		BCR_hooks = _list apply { [_x select 0, BCR_source addEventHandler _x] };
		if (BCR_loaded) then {
			BCR_relay = ["bcombat_gunshot", {
				["relay", [netId (_this select 0), local (_this select 0), local BCR_listener,
					_this apply { typeName _x }]] call BCR_emit;
			}] call CBA_fnc_addEventHandler;
		};
		["attach", [netId BCR_source, netId BCR_listener, local BCR_source, local BCR_listener,
			BCR_hooks, if (BCR_loaded) then { BCR_relay } else { -1 },
			BCR_source distance2D BCR_listener, BCR_source distance2D HC1, getPosATL BCR_source,
			getPosATL BCR_listener, getPosATL HC1, positionCameraToWorld [0, 0, 0]]] call BCR_emit;
		[(BCR_hooks findIf { _x select 1 < 0 }) < 0]
	};
	case "check": {
		private _u = BCR_source;
		private _l = BCR_listener;
		private _settings = if (BCR_loaded) then {
			[bcombat_degradation_distance, bcombat_allow_hearing, [_u] call bcombat_fnc_is_in_detail_range,
			_l getVariable ["bcombat_init_done", false], _u getVariable ["bcombat_init_done", false],
			!isNil { _l getVariable "bcombat_alert_gunfire_window" },
			([_l] call bcombat_fnc_alert_source) select 0,
			_u getVariable ["bcombat_hearing_time", -1]]
		} else { [] };
		["check", [local _u, local _l, netId _u, netId _l, _u distance2D _l, _u distance2D HC1,
			_u ammo primaryWeapon _u, behaviour _l, _settings]] call BCR_emit;
		[alive _u && { alive _l } && { local _u == (_args select 0) } && { local _l != (_args select 0) }]
	};
	case "act": {
		// Use the same simulation stimulus as test_mp_hearing.
		private _u = BCR_source;
		if (!local _u) exitWith { [false] };
		private _w = primaryWeapon _u;
		private _m = (getArray (configFile >> "CfgWeapons" >> _w >> "muzzles")) param [0, _w];
		if (_m == "this") then { _m = _w };
		private _prior = _u ammo _w;
		private _attempts = 0;
		["request", [netId _u, _prior]] call BCR_emit;
		private _until = diag_tickTime + 4;
		while { diag_tickTime < _until && { (_u ammo _w) >= _prior } } do {
			_u forceWeaponFire [_m, "Single"];
			_attempts = _attempts + 1;
			sleep 0.15;
		};
		["result", [netId _u, _prior, _u ammo _w, _attempts, local _u]] call BCR_emit;
		[true, _prior - (_u ammo _w)]
	};
	case "detach": {
		{ BCR_source removeEventHandler _x } forEach BCR_hooks;
		if (BCR_loaded) then { ["bcombat_gunshot", BCR_relay] call CBA_fnc_removeEventHandler };
		["detach", [netId BCR_source, netId BCR_listener, local BCR_source, local BCR_listener]] call BCR_emit;
		[true]
	};
	default { [false] };
}
