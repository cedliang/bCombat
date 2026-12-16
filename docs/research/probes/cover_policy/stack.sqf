private _lane = _forEachIndex;
		// Match the components of the harness cleanup check. Retain even
		// unrelated active tasks or stance so an empty claim is not a pass.
		private _inspect = {
			params ["_actor"];
			private _found = ["bcombat_task","bcombat_hop","bcombat_stance","bcombat_task_ai_state","bcombat_hop_ai_state"]
				select { !isNil { _actor getVariable _x } };
			_found append (["TARGET","AUTOTARGET","MOVE","PATH","COVER"] select { !(_actor checkAIFeature _x) });
			if ([_actor,"move"] call bcombat_fnc_owner_holds) then { _found pushBack "claim"; };
			if ([_actor] call bcombat_fnc_cover_moving) then { _found pushBack "travelling"; };
			if (([_actor] call bcombat_fnc_cover_hold) isNotEqualTo []) then { _found pushBack "hold"; };
			if (((group _actor) getVariable ["bcombat_cover_blacklist",[]]) isNotEqualTo []) then { _found pushBack "reservation"; };
			if (getForcedSpeed _actor != -1) then { _found pushBack "speed"; };
			_found
		};
		diag_log format ["[HANDOVER_EXTRA] %1",[_lane,[_lead,_u] apply { [_x] call _inspect }]];
