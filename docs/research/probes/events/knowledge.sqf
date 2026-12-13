// Candidate group callback compared with independently sampled unit knowledge.
params ["_op", "_args"];
switch (_op) do {
	case "place": {
		_args params ["_ids", "_marks", "_point", "_pair", "_final"];
		private _limit = diag_tickTime + 10;
		private _actors = [];
		waitUntil {
			sleep 0.05;
			_actors = _ids apply { objectFromNetId _x };
			diag_tickTime > _limit || { _actors findIf { isNull _x || { !local _x } } < 0 }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		BCR_pair = _pair;
		BCR_trial = 0;
		private _distance = { [0, 1] apply { (_actors select _x) distance2D (_marks select _x) } };
		private _before = call _distance;
		{
			_x disableAI "MOVE";
			_x disableAI "FIREWEAPON";
			_x setUnitPos "UP";
			_x setPosATL (_marks select _forEachIndex);
			_x setDir (_x getDir _point);
			_x doWatch _point;
		} forEach _actors;
		sleep 0.5;
		private _after = call _distance;
		["place", [_final, _before, _after]] call BCR_emit;
		[_actors findIf { !local _x || { _x checkAIFeature "MOVE" } } < 0
			&& { !_final || { (selectMax _after) < 0.5 } }]
	};
	case "screen": {
		BCR_extra = createVehicleLocal ["Land_CncWall4_F", _args select 0, [], 0, "CAN_COLLIDE"];
		BCR_extra setDir 0;
		[!isNull BCR_extra && { local BCR_extra }]
	};
	case "subject": {
		_args params ["_pair", "_id", "_pos"];
		BCR_pair = _pair;
		BCR_trial = 0;
		private _limit = diag_tickTime + 12;
		private _u = objNull;
		waitUntil {
			sleep 0.05;
			_u = objectFromNetId _id;
			diag_tickTime > _limit || { !isNull _u && { local _u } && { local group _u } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		_u disableAI "ALL";
		_u setUnitPos "UP";
		_u setPosATL _pos;
		sleep 0.5;
		["subject", [netId _u, local _u, local group _u, _u distance2D _pos]] call BCR_emit;
		[local _u && { !(_u checkAIFeature "MOVE") } && { _u distance2D _pos < 0.5 }]
	};
	case "attach": {
		_args params ["_pair", "_ids", "_targetId", "_here", "_marks", "_quiet", "_pos"];
		BCR_subjectMark = _pos;
		BCR_quiet = _quiet;
		BCR_pair = _pair;
		BCR_trial = 0;
		private _limit = diag_tickTime + 10;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			BCR_subject = objectFromNetId _targetId;
			diag_tickTime > _limit || { !isNull BCR_subject
				&& { BCR_units findIf { isNull _x || { local _x != _here } } < 0 } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		BCR_group = group (BCR_units select 0);
		if (isNull BCR_group || { BCR_units findIf { group _x != BCR_group } >= 0 }) exitWith { [false] };
		BCR_marks = _marks;
		BCR_read = {
			BCR_units apply {
				private _raw = _x targetKnowledge BCR_subject;
				[_x knowsAbout BCR_subject, _raw select 0, _raw select 1, (_raw select 2) >= 0,
					BCR_subject in (_x targets [true, 500])]
			}
		};
		BCR_views = {
			BCR_units apply {
				private _v = [_x, "VIEW", BCR_subject];
				[_v checkVisibility [eyePos _x, eyePos BCR_subject],
					_v checkVisibility [eyePos _x, aimPos BCR_subject],
					_v checkVisibility [aimPos _x, aimPos BCR_subject]]
			}
		};
		BCR_prior = [];
		BCR_pending = [];
		BCR_groupEH = BCR_group addEventHandler ["KnowsAboutChanged", {
			private _target = _this param [1, objNull];
			private _data = [_this apply { typeName _x }, (_this select 0) isEqualTo BCR_group,
				_target isEqualTo BCR_subject, _this param [2, -1], _this param [3, -1],
				local BCR_group, typeOf _target];
			if (BCR_quiet) exitWith { ["KnowsAboutChanged", _data] call BCR_emit };
			_data append [call BCR_read, call BCR_views];
			["KnowsAboutChanged", _data] call BCR_emit;
			BCR_pending pushBack [BCR_sequence, diag_frameNo];
		}];
		BCR_next = 0;
		BCR_count = 0;
		BCR_lastPoll = time;
		BCR_maxGap = 0;
		BCR_frameEH = addMissionEventHandler ["EachFrame", {
			if (BCR_quiet && { BCR_trial != 0 }) exitWith {};
			// The event can run before EachFrame in the same frame. Observe
			// the first strictly later frame separately from the sampler.
			if (BCR_pending isNotEqualTo []) then {
				BCR_pending = BCR_pending select {
					private _wait = diag_frameNo <= (_x select 1);
					if (!_wait) then { ["next", [_x select 0, call BCR_read, call BCR_views]] call BCR_emit };
					_wait
				};
			};
			if (time < BCR_next) exitWith {};
			BCR_count = BCR_count + 1;
			BCR_maxGap = BCR_maxGap max (time - BCR_lastPoll);
			BCR_lastPoll = time;
			BCR_next = time + 0.04;
			private _state = call BCR_read;
			if !(_state isEqualTo BCR_prior) then {
				BCR_prior = _state;
				["state", _state] call BCR_emit;
			};
		}];
		["attach", [BCR_units apply { netId _x }, netId BCR_subject, local BCR_group,
			BCR_groupEH, BCR_frameEH, leader BCR_group == (BCR_units select 0),
			typeOf BCR_subject, str (side BCR_subject), (side BCR_group) getFriend (side BCR_subject),
			local BCR_subject]] call BCR_emit;
		[BCR_groupEH >= 0 && { BCR_frameEH >= 0 }]
	};
	case "act": {
		_args params ["_level"];
		if (!local BCR_group) exitWith { [false] };
		isNil {
			["request", [_level, call BCR_read]] call BCR_emit;
			if (_level < 0) then {
				BCR_group forgetTarget BCR_subject;
			} else {
				(BCR_units select 0) reveal [BCR_subject, _level];
			};
			["result", call BCR_read] call BCR_emit;
		};
		[true]
	};
	case "idle": {
		["idle", [BCR_count]] call BCR_emit;
		[BCR_quiet && { BCR_trial == 1 }]
	};
	case "check": {
		["inspect", [BCR_count, BCR_maxGap]] call BCR_emit;
		private _views = call BCR_views;
		["check", [local BCR_group, _views, call BCR_read,
			[0, 1] apply { (BCR_units select _x) distance2D (BCR_marks select _x) },
			local BCR_subject, BCR_subject distance2D BCR_subjectMark]] call BCR_emit;
		if (side BCR_subject == civilian) then {
			["lists", BCR_units apply { BCR_subject in (_x targets [false, 500]) }] call BCR_emit;
			["affiliation", [str (side BCR_subject), (side BCR_group) getFriend (side BCR_subject),
				BCR_units apply { str ((_x targetKnowledge BCR_subject) select 4) }]] call BCR_emit;
		};
		[alive BCR_subject && { BCR_units findIf { !alive _x || { local _x != (_args select 0) }
			|| { group _x != BCR_group } || { _x checkAIFeature "FIREWEAPON" && { local _x } } } < 0 }]
	};
	case "detach": {
		removeMissionEventHandler ["EachFrame", BCR_frameEH];
		BCR_group removeEventHandler ["KnowsAboutChanged", BCR_groupEH];
		if (!isNil "BCR_extra") then {
			deleteVehicle BCR_extra;
			BCR_extra = nil;
		};
		["detach"] call BCR_emit;
		[true]
	};
	default { [false] };
}
