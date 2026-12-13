// Compare membership and leader reads with object, mission and group callbacks.
params ["_op", "_args"];
switch (_op) do {
	case "attach": {
		_args params ["_pair", "_ids", "_index", "_here", "_leader"];
		BCR_pair = _pair;
		BCR_trial = 0;
		private _limit = diag_tickTime + 12;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			BCR_subject = BCR_units select _index;
			BCR_group = group (BCR_units select 0);
			diag_tickTime > _limit || { !isNull BCR_group && { local BCR_group == _here }
				&& { BCR_units findIf { !alive _x || { local _x != _here } || { group _x != BCR_group } } < 0 }
				&& { leader BCR_group in BCR_units } && { (leader BCR_group == BCR_subject) == _leader } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		if (_here) then {
			{ _x disableAI "MOVE"; _x disableAI "FIREWEAPON" } forEach BCR_units;
		};
		BCR_read = {
			private _g = BCR_group;
			private _u = BCR_subject;
			private _members = units _g;
			[alive _u, lifeState _u, local _u, local _g, group _u == _g, _u in _members,
				count _members, { alive _x } count _members, BCR_units find (leader _g),
				alive (leader _g), { alive _x } count BCR_units]
		};
		BCR_capture = {
			params ["_kind", "_event", "_i"];
			private _who = _event param [_i, objNull];
			[_kind, [_event apply { typeName _x }, _who == BCR_subject,
				_i == 0 || { (_event select 0) isEqualTo BCR_group },
				call BCR_read, (_event select [_i + 1, 2]) apply {
					if (_x isEqualType objNull) then { if (isNull _x) then { "null" } else { netId _x } } else { typeName _x }
				}]] call BCR_emit;
		};
		BCR_groupEH = BCR_group addEventHandler ["UnitKilled", {
			["UnitKilled", _this, 1] call BCR_capture;
		}];
		BCR_unitEH = BCR_subject addEventHandler ["Killed", {
			["Killed", _this, 0] call BCR_capture;
		}];
		BCR_missionEH = addMissionEventHandler ["EntityKilled", {
			["EntityKilled", _this, 0] call BCR_capture;
		}];
		BCR_prior = [];
		BCR_frameEH = addMissionEventHandler ["EachFrame", {
			private _state = call BCR_read;
			if !(_state isEqualTo BCR_prior) then {
				BCR_prior = _state;
				["state", _state] call BCR_emit;
			};
		}];
		private _keys = [BCR_groupEH, BCR_unitEH, BCR_missionEH, BCR_frameEH];
		["attach", [BCR_units apply { netId _x }, netId BCR_subject, _keys, call BCR_read]] call BCR_emit;
		[_keys findIf { _x < 0 } < 0]
	};
	case "act": {
		if (!local BCR_group || { !local BCR_subject } || { !alive BCR_subject }) exitWith { [false] };
		isNil {
			["request", call BCR_read] call BCR_emit;
			BCR_subject setDamage 1;
			["result", call BCR_read] call BCR_emit;
		};
		[true]
	};
	case "check": {
		["check", call BCR_read] call BCR_emit;
		[!isNull BCR_group && { !isNull BCR_subject }]
	};
	case "detach": {
		removeMissionEventHandler ["EachFrame", BCR_frameEH];
		removeMissionEventHandler ["EntityKilled", BCR_missionEH];
		BCR_group removeEventHandler ["UnitKilled", BCR_groupEH];
		BCR_subject removeEventHandler ["Killed", BCR_unitEH];
		["detach"] call BCR_emit;
		[true]
	};
	default { [false] };
}
