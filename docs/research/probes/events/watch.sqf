// Temporary observation of the actual full-detail danger queue. Log raw
// causes before the release function can filter or combine them.
BCR_watchStart = {
	if (BCR_mode != "detail" || { !isNil "BCR_originalQueue" } || { !isNil "BCR_originalRaise" }) exitWith { false };
	BCR_originalRaise = bcombat_fnc_alert_raise;
	bcombat_fnc_alert_raise = {
		private _member = BCR_units find (_this select 0);
		private _accepted = _this call BCR_originalRaise;
		if (_member >= 0) then {
			["raise", [_member, local (_this select 0), _this param [2, ""], _accepted]] call BCR_emit;
		};
		_accepted
	};
	BCR_originalQueue = bcombat_fnc_danger_handle_queue;
	bcombat_fnc_danger_handle_queue = {
		private _recipient = BCR_units find (_this select 0);
		if (_recipient >= 0) then {
			private _causes = (_this select 1) apply {
				private _who = _x param [3, objNull];
				[_x select 0, BCR_units find _who, isNull _who]
			};
			["danger", [_recipient, local (_this select 0), _causes]] call BCR_emit;
			if (!isNil "BCR_bodyRead") then { ["atDanger"] call BCR_bodyRead };
			if (BCR_trial == 1 && { !isNil "BCR_nominee" } && { !isNull BCR_nominee }) then {
				["attribution", [_recipient, (_this select 1) apply { (_x param [3, objNull]) == BCR_nominee },
					(BCR_units - [BCR_subject]) apply {
						private _k = _x targetKnowledge BCR_nominee;
						[_x knowsAbout BCR_nominee, _k select 0, _k select 1, _k select 2]
					}]] call BCR_emit;
			};
			if (BCR_trial == 3 && { !isNil "BCR_control" } && { !isNull BCR_control }) then {
				private _u = _this select 0;
				private _k = _u targetKnowledge BCR_control;
				["contactQueue", [_recipient, (_this select 1) apply { (_x param [3, objNull]) == BCR_control },
					_u knowsAbout BCR_control, _k select 0, _k select 1, _k select 2,
					[_u, "VIEW", BCR_control] checkVisibility [eyePos _u, eyePos BCR_control]]] call BCR_emit;
			};
		};
		_this call BCR_originalQueue
	};
	true
};
BCR_watchEnd = {
	bcombat_fnc_danger_handle_queue = BCR_originalQueue;
	BCR_originalQueue = nil;
	bcombat_fnc_alert_raise = BCR_originalRaise;
	BCR_originalRaise = nil;
};
