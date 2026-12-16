	// Research only. A teammate is already on a cover diversion from
	// this leader. Remove new destinations before ranking or preemption.
	private _actor = _s get "unit";
	private _order = _s getOrDefault ["orders",[]];
	if ((_s get "search") == "ready" && { _s get "incoming" } && { !(_s get "ownLeg") }
		&& { (_order param [2,""]) == "MOVE" && { _actor == leader _actor } }
		&& { local _actor && { local group _actor } }
		&& { ([_actor] call bcombat_fnc_cover_hold) isEqualTo [] }) then {
		private _alignment = [_actor,_order select 3] call bcombat_fnc_cover_waypoint_alignment;
		if (_alignment param [1,false] && { !(_alignment select 2) } && { (_alignment select 0) isNotEqualTo [0,0] }
			&& { (units group _actor) findIf {
				_x != _actor && { local _x && { alive _x } }
					&& { (([_x] call bcombat_fnc_cover_hold) param [0,objNull]) == _actor }
			} >= 0 }) then {
			_s set ["search","isolated"];
		};
	};
