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
	case "attach": {
		_args params ["_pair", "_ids", "_targetId", "_here", "_marks"];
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
		BCR_prior = [];
		BCR_groupEH = BCR_group addEventHandler ["KnowsAboutChanged", {
			private _target = _this param [1, objNull];
			["KnowsAboutChanged", [_this apply { typeName _x }, (_this select 0) isEqualTo BCR_group,
				_target isEqualTo BCR_subject, _this param [2, -1], _this param [3, -1],
				local BCR_group, typeOf _target, call BCR_read]] call BCR_emit;
		}];
		BCR_next = 0;
		BCR_frameEH = addMissionEventHandler ["EachFrame", {
			if (time < BCR_next) exitWith {};
			BCR_next = time + 0.04;
			private _state = call BCR_read;
			if !(_state isEqualTo BCR_prior) then {
				BCR_prior = _state;
				["state", _state] call BCR_emit;
			};
		}];
		["attach", [BCR_units apply { netId _x }, netId BCR_subject, local BCR_group,
			BCR_groupEH, BCR_frameEH, leader BCR_group == (BCR_units select 0)]] call BCR_emit;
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
	case "check": {
		private _views = BCR_units apply {
			private _v = [_x, "VIEW", BCR_subject];
			[_v checkVisibility [eyePos _x, eyePos BCR_subject],
				_v checkVisibility [eyePos _x, aimPos BCR_subject],
				_v checkVisibility [aimPos _x, aimPos BCR_subject]]
		};
		["check", [local BCR_group, _views, call BCR_read,
			[0, 1] apply { (BCR_units select _x) distance2D (BCR_marks select _x) }]] call BCR_emit;
		[alive BCR_subject && { BCR_units findIf { !alive _x || { local _x != (_args select 0) }
			|| { group _x != BCR_group } || { _x checkAIFeature "FIREWEAPON" && { local _x } } } < 0 }]
	};
	case "detach": {
		removeMissionEventHandler ["EachFrame", BCR_frameEH];
		BCR_group removeEventHandler ["KnowsAboutChanged", BCR_groupEH];
		["detach"] call BCR_emit;
		[true]
	};
	default { [false] };
}
