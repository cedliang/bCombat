// Group event versus the command state of every member. Only the test driver
// issues orders. Observers never issue a command from an event handler.
params ["_op", "_args"];
switch (_op) do {
	case "attach": {
		_args params ["_pair", "_ids", "_here"];
		BCR_pair = _pair;
		BCR_trial = 0;
		private _limit = diag_tickTime + 10;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			diag_tickTime > _limit || { BCR_units findIf { isNull _x || { local _x != _here } } < 0 }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		BCR_group = group (BCR_units select 0);
		if (isNull BCR_group || { BCR_units findIf { group _x != BCR_group } >= 0 }) exitWith { [false] };
		BCR_read = {
			BCR_units apply {
				private _d = expectedDestination _x;
				[currentCommand _x, local _x, unitReady _x, _d param [1, ""], _d param [0, []]]
			}
		};
		BCR_prior = [];
		BCR_track = false;
		BCR_groupEH = BCR_group addEventHandler ["CommandChanged", {
			["CommandChanged", [_this apply { typeName _x }, (_this select 0) isEqualTo BCR_group,
				_this param [1, ""], local BCR_group, call BCR_read]] call BCR_emit;
		}];
		BCR_localEH = BCR_units apply {
			_x addEventHandler ["Local", {
				["Local", [netId (_this select 0), _this select 1, local (_this select 0), local BCR_group]] call BCR_emit;
			}]
		};
		BCR_frameEH = addMissionEventHandler ["EachFrame", {
			private _state = call BCR_read;
			if (BCR_track && { time >= BCR_next }) then {
				BCR_next = time + 0.25;
				["path", (BCR_units select [1, 2]) apply {
					[getPosATL _x, local _x, currentCommand _x, speed _x, (expectedDestination _x) param [1, ""]]
				}] call BCR_emit;
			};
			if !(_state isEqualTo BCR_prior) then {
				BCR_prior = _state;
				["state", _state] call BCR_emit;
			};
		}];
		["attach", [BCR_units apply { netId _x }, local BCR_group, BCR_groupEH, BCR_localEH, BCR_frameEH]] call BCR_emit;
		[BCR_groupEH >= 0 && { BCR_localEH findIf { _x < 0 } < 0 } && { BCR_frameEH >= 0 }]
	};
	case "settle": {
		_args params ["_pair", "_here"];
		BCR_pair = _pair;
		BCR_trial = 0;
		private _limit = diag_tickTime + 10;
		waitUntil {
			sleep 0.05;
			diag_tickTime > _limit || { local BCR_group == _here
				&& { BCR_units findIf { isNull _x || { local _x != _here } || { group _x != BCR_group } } < 0 } }
		};
		if (_here) then {
			{ _x forceSpeed 0; _x disableAI "FIREWEAPON" } forEach BCR_units;
		};
		["settle", [netId (leader BCR_group), local BCR_group, BCR_units apply { netId _x }, call BCR_read]] call BCR_emit;
		[diag_tickTime <= _limit]
	};
	case "act": {
		_args params ["_i", "_opName", "_point"];
		private _unit = BCR_units select _i;
		isNil {
			["request", [_i, _opName, local _unit, call BCR_read]] call BCR_emit;
			switch (_opName) do {
				case "stop": { doStop _unit };
				case "move": { _unit doMove _point };
				case "both": { doStop _unit; doStop (BCR_units select (3 - _i)) };
			};
			["result", call BCR_read] call BCR_emit;
		};
		[true]
	};
	case "cap": {
		_args params ["_i", "_value"];
		private _u = BCR_units select _i;
		if (local _u) exitWith { [false] };
		private _prior = getForcedSpeed _u;
		_u forceSpeed _value;
		["cap", [_i, _prior, _value, getForcedSpeed _u]] call BCR_emit;
		[true]
	};
	case "unlock": {
		if (!local BCR_group) exitWith { [false] };
		{ _x forceSpeed -1 } forEach (BCR_units select [1, 2]);
		["unlock", call BCR_read] call BCR_emit;
		BCR_next = time;
		BCR_track = true;
		[true]
	};
	case "check": {
		["check", call BCR_read] call BCR_emit;
		["positions", BCR_units apply { [getPosATL _x, getForcedSpeed _x] }] call BCR_emit;
		[BCR_units findIf { !alive _x || { local _x != (_args select 0) } || { group _x != BCR_group } } < 0]
	};
	case "detach": {
		removeMissionEventHandler ["EachFrame", BCR_frameEH];
		BCR_group removeEventHandler ["CommandChanged", BCR_groupEH];
		{ _x removeEventHandler ["Local", BCR_localEH select _forEachIndex] } forEach BCR_units;
		["detach"] call BCR_emit;
		[true]
	};
	default { [false] };
}
