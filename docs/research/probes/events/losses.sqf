// Compare membership and leader reads with object, mission and group callbacks.
params ["_op", "_args"];
switch (_op) do {
	case "attach": {
		_args params ["_pair", "_ids", "_index", "_here", "_leader", "_view", "_base", "_reverse", "_hidden", "_nominee", "_credit"];
		BCR_attribution = _nominee != "";
		BCR_credit = _credit;
		BCR_nominee = objNull;
		BCR_pair = _pair;
		BCR_trial = 0;
		private _limit = diag_tickTime + 12;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			if (BCR_attribution) then { BCR_nominee = objectFromNetId _nominee };
			BCR_subject = BCR_units select _index;
			BCR_group = group (BCR_units select 0);
			diag_tickTime > _limit || { (!BCR_attribution || { !isNull BCR_nominee }) && { !isNull BCR_group } && { local BCR_group == _here }
				&& { BCR_units findIf { !alive _x || { local _x != _here } || { group _x != BCR_group } } < 0 }
				&& { leader BCR_group in BCR_units } && { (leader BCR_group == BCR_subject) == _leader } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		if (_here) then {
			{ _x disableAI "MOVE"; _x disableAI "FIREWEAPON" } forEach BCR_units;
		};
		BCR_layout = _view && _here;
		if (BCR_layout) then {
			call compile preprocessFileLineNumbers "watch.sqf";
			private _arranged = [_base, _reverse, _hidden] call compile preprocessFileLineNumbers "arrange.sqf";
			BCR_layout = _arranged && { !BCR_loaded || { call BCR_watchStart } };
		};
		if (_view && _here && !BCR_layout) exitWith { [false] };
		BCR_read = {
			private _g = BCR_group;
			private _u = BCR_subject;
			private _members = units _g;
			[alive _u, lifeState _u, local _u, local _g, group _u == _g, _u in _members,
				count _members, { alive _x } count _members, BCR_units find (leader _g),
				alive (leader _g), { alive _x } count BCR_units]
		};
		BCR_pending = [];
		BCR_evidence = {
			(BCR_units - [BCR_subject]) apply {
				private _k = _x targetKnowledge BCR_nominee;
				[_x knowsAbout BCR_nominee, _k select 0, _k select 1, _k select 2]
			}
		};
		BCR_capture = {
			params ["_kind", "_event", "_i"];
			private _who = _event param [_i, objNull];
			[_kind, [_event apply { typeName _x }, _who == BCR_subject,
				_i == 0 || { (_event select 0) isEqualTo BCR_group },
				call BCR_read, (_event select [_i + 1, 2]) apply {
					if (_x isEqualType objNull) then { if (isNull _x) then { "null" } else { netId _x } } else { typeName _x }
				}, _event param [_i + 3, false], (_event select [_i + 4]) apply {
					if (_x isEqualType objNull) then { BCR_units find _x } else { _x }
				}, if (BCR_attribution) then { call BCR_evidence } else { [] }]] call BCR_emit;
			BCR_pending pushBack [BCR_sequence, diag_frameNo];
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
		BCR_frames = 0;
		BCR_firstFrame = -1;
		BCR_nextRead = 0;
		BCR_lastRead = [];
		BCR_frameEH = addMissionEventHandler ["EachFrame", {
			if (BCR_firstFrame < 0) then { BCR_firstFrame = diag_frameNo };
			BCR_frames = BCR_frames + 1;
			private _state = call BCR_read;
			if (BCR_pending isNotEqualTo []) then {
				BCR_pending = BCR_pending select {
					private _wait = diag_frameNo <= (_x select 1);
					if (!_wait) then { ["next", [_x select 0, _state]] call BCR_emit };
					_wait
				};
			};
			if !(_state isEqualTo BCR_prior) then {
				BCR_prior = _state;
				["state", _state] call BCR_emit;
			};
			if (BCR_attribution && { BCR_trial in [0, 1, 2, -1] } && { time >= BCR_nextRead }) then {
				BCR_nextRead = time + 0.04;
				private _read = call BCR_evidence;
				if !(_read isEqualTo BCR_lastRead) then {
					BCR_lastRead = _read;
					["sourceState", _read] call BCR_emit;
				};
			};
		}];
		private _keys = [BCR_groupEH, BCR_unitEH, BCR_missionEH, BCR_frameEH];
		if (BCR_attribution) then {
			BCR_reportEH = BCR_group addEventHandler ["KnowsAboutChanged", {
				_this params ["_g", "_person", "_new", "_old"];
				if (_person == BCR_nominee) then {
					["report", [_g == BCR_group, local _g, netId _person, _new, _old, call BCR_evidence]] call BCR_emit;
				};
			}];
			_keys pushBack BCR_reportEH;
		};
		["attach", [BCR_units apply { netId _x }, netId BCR_subject, _keys, call BCR_read]] call BCR_emit;
		[_keys findIf { _x < 0 } < 0]
	};
	case "down": {
		if (!local BCR_group || { !local BCR_subject } || { !alive BCR_subject }) exitWith { [false] };
		isNil {
			["down", call BCR_read] call BCR_emit;
			BCR_subject setUnconscious true;
			["downResult", call BCR_read] call BCR_emit;
		};
		[true]
	};
	case "inspectDown": {
		["downState", call BCR_read] call BCR_emit;
		[alive BCR_subject && { lifeState BCR_subject == "INCAPACITATED" }]
	};
	case "act": {
		if (!local BCR_group || { !local BCR_subject } || { !alive BCR_subject }) exitWith { [false] };
		isNil {
			["request", call BCR_read] call BCR_emit;
			if (BCR_attribution) then {
				private _cause = [objNull, BCR_nominee] select BCR_credit;
				BCR_subject setDamage [1, true, _cause, _cause];
			} else {
				BCR_subject setDamage 1;
			};
			["result", call BCR_read] call BCR_emit;
		};
		[true]
	};
	case "open": {
		if (!BCR_layout || { isNull BCR_wall }) exitWith { [false] };
		["open"] call BCR_emit;
		deleteVehicle BCR_wall;
		[true]
	};
	case "contact": {
		if (!BCR_layout) exitWith { [false] };
		private _group = createGroup [east, true];
		_group setCombatMode "BLUE";
		BCR_control = _group createUnit ["O_Soldier_F", _args select 0, [], 0, "NONE"];
		BCR_control disableAI "ALL";
		BCR_control setUnitPos "UP";
		["contact", [local BCR_control, alive BCR_control, BCR_control distance2D (_args select 0)]] call BCR_emit;
		[local BCR_control && { alive BCR_control }]
	};
	case "verify": {
		private _evidence = BCR_standing apply {
			[BCR_units find _x, local _x, BCR_loaded && { [_x] call bcombat_fnc_is_ai_unit },
				BCR_loaded && { [_x] call bcombat_fnc_is_in_detail_range }, _x knowsAbout BCR_control,
				(_x targetKnowledge BCR_control) select 2,
				[_x, "VIEW", BCR_control] checkVisibility [eyePos _x, eyePos BCR_control]]
		};
		["verify", _evidence] call BCR_emit;
		[local BCR_control && { alive BCR_control }]
	};
	case "check": {
		["check", call BCR_read] call BCR_emit;
		if (BCR_layout) then { ["body"] call BCR_bodyRead };
		if (BCR_attribution) then {
			["identity", [netId BCR_nominee, local BCR_nominee, alive BCR_nominee,
				(BCR_units - [BCR_subject]) apply {
					private _v = [_x, "VIEW", BCR_nominee];
					private _k = _x targetKnowledge BCR_nominee;
					[BCR_units find _x, _x knowsAbout BCR_nominee, _k select 0, _k select 1,
						_k select 2, _v checkVisibility [eyePos _x, eyePos BCR_nominee],
						_v checkVisibility [eyePos _x, aimPos BCR_nominee],
						(_k select 2) >= 0, str (_k select 4), _k select 5,
						BCR_nominee in (_x targets [true, 500])]
				}]] call BCR_emit;
		};
		[!isNull BCR_group && { !isNull BCR_subject } && {
			BCR_trial != 0 || { allUnits findIf { _x != HC1 && { _x != BCR_nominee } && { !(_x in BCR_units) } } < 0 }
		}]
	};
	case "detach": {
		if (BCR_layout) then {
			if (BCR_loaded) then { call BCR_watchEnd };
			BCR_bodyRead = nil;
			if (!isNull BCR_fixedWall) then { deleteVehicle BCR_fixedWall };
		};
		removeMissionEventHandler ["EachFrame", BCR_frameEH];
		removeMissionEventHandler ["EntityKilled", BCR_missionEH];
		BCR_group removeEventHandler ["UnitKilled", BCR_groupEH];
		if (BCR_attribution) then { BCR_group removeEventHandler ["KnowsAboutChanged", BCR_reportEH] };
		BCR_subject removeEventHandler ["Killed", BCR_unitEH];
		if (BCR_layout) then { deleteVehicle BCR_control };
		["detach", [BCR_firstFrame, BCR_frames]] call BCR_emit;
		[true]
	};
	default { [false] };
}
