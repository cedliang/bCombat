// Observe the existing registry, claim, native issue and hop animation separately.
// Each member owns a private buffer. Only flush after the turn observation.
CR_event = {
	params ["_actor","_kind","_fields"];
	private _r = _actor getVariable "CR_record";
	if (isNil "_r") exitWith {};
	(_r get "events") pushBack [time,diag_frameNo,_kind,_fields];
};
CR_roster = {
	params ["_team"];
	_team apply {
		[currentCommand _x,_team find formLeader _x,_team find formationLeader _x,
			count formationMembers _x,expectedDestination _x select [0,2],getPosATL _x]
	}
};
CR_free = {
	params ["_u"];
	!([_u,"move"] call bcombat_fnc_owner_holds)
		&& { ([_u] call bcombat_fnc_cover_hold) isEqualTo [] }
		&& { !([_u] call bcombat_fnc_cover_moving) }
		&& { ([_u] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }
		&& { (["bcombat_hop","bcombat_hop_ai_state","bcombat_task_ai_state"] findIf { !isNil { _u getVariable _x } }) < 0 }
		&& { getForcedSpeed _u == -1 }
		&& { (["TARGET","AUTOTARGET","MOVE","PATH","COVER"] findIf { !(_u checkAIFeature _x) }) < 0 }
		&& { ((group _u) getVariable ["bcombat_cover_blacklist",[]]) findIf { (_x param [2,objNull]) == _u } < 0 }
};
CR_watch = {
	call BCB_launchObserve;
	CR_react = bcombat_fnc_bullet_react;
	bcombat_fnc_bullet_react = {
		[_this select 0,"react",[_this select 2,_this select 5,_this select 6]] call CR_event;
		_this call CR_react
	};
	CR_exit = bcombat_fnc_cover_exit;
	bcombat_fnc_cover_exit = {
		[_this select 0,"exit",_this select [1,3]] call CR_event;
		_this call CR_exit
	};
	CR_log = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		_this call CR_log;
		[_this select 0,"owner",_this select [1,5]] call CR_event;
	};
	CR_claim = bcombat_fnc_cover_claim_move;
	bcombat_fnc_cover_claim_move = {
		_this params ["_actor","_anchor","_spot","_saved",["_shared",false]];
		private _r = _actor getVariable "CR_record";
		if (!isNil "_r") then {
			private _team = _r get "team";
			[_actor,"claim",[_team find _anchor,_spot,_saved,_shared,[_team] call CR_roster]] call CR_event;
		};
		_this call CR_claim
	};
	CR_choose = bcombat_fnc_cover_choose;
	bcombat_fnc_cover_choose = {
		private _s = _this select 0;
		private _actor = _s get "unit";
		private _r = _actor getVariable "CR_record";
		if (isNil "_r") exitWith { _this call CR_choose };
		private _team = _r get "team";
		private _orders = _s getOrDefault ["orders",[]];
		private _was = _s get "search";
		private _group = group _actor;
		private _wp = [_group, currentWaypoint _group];
		private _match = (_orders param [2,""]) == "MOVE" && { ((_orders select 3) param [1,""]) == "LEADER PLANNED" }
			&& { _actor == leader _actor && { formLeader _actor == _actor && { formationLeader _actor == _actor } } }
			&& { waypointType _wp == "MOVE" && { ((_orders select 3) select 0) distance2D waypointPosition _wp < 0.1 } };
		private _alone = count formationMembers _actor == 1;
		private _partner = _team findIf { _x != _actor && { (([_x] call bcombat_fnc_cover_hold) param [0,objNull]) == _actor } };
		private _answer = _this call CR_choose;
		private _choice = (_answer select 0) select 0;
		private _options = (_answer select 1) apply { [_x select 0,_x select 1] };
		private _isolated = _alone && _match;
		if (_isolated) then {
			_r set ["isolated",1 + (_r get "isolated")];
			if (_partner >= 0 && { _was == "ready" }) then { _r set ["linked",1 + (_r get "linked")]; };
			if (_choice == "cover") then { _r set ["chosen",1 + (_r get "chosen")]; };
		};
		if ((_s get "search") == "isolated") then { _r set ["excluded",1 + (_r get "excluded")]; };
		[_actor,"choice",[_s get "trigger",_s get "source",_s get "age",_s get "anchor",_s get "pressure",
			_s get "intent",_s get "speed",_s get "action",_was,_match,_alone,_partner,
			_s get "search",_choice,_options,(_s getOrDefault ["smoke",[]]) select { _x isEqualType "" },[_team] call CR_roster]] call CR_event;
		_answer
	};
	CR_set = bcombat_fnc_task_set;
	bcombat_fnc_task_set = {
		if (canSuspend) exitWith { _this call CR_set };
		private _actor = _this select 0;
		private _r = _actor getVariable "CR_record";
		if (isNil "_r") exitWith { _this call CR_set };
		private _previous = (_actor getVariable ["bcombat_task",[]]) param [0,scriptNull];
		private _old = [_actor] call bcombat_fnc_task_get_name;
		private _active = _old == "bcombat_fnc_task_fire" && { (_r getOrDefault ["shotTask",scriptNull]) isEqualTo _previous }
			&& { time - (_r getOrDefault ["lastShot",-99]) < 1 };
		private _result = _this call CR_set;
		private _now = (_actor getVariable ["bcombat_task",[]]) param [0,scriptNull];
		private _changed = _result && { _previous isNotEqualTo _now };
		[_actor,"admit",[_this select 1,_result,_changed,_old,_active]] call CR_event;
		if (_changed && { (_this select 1) == "bcombat_fnc_task_move_to_cover" }) then {
			_r set ["admits",1 + (_r get "admits")];
			if (_old != "") then { _r set ["displaced",1 + (_r get "displaced")]; };
			if (_active) then { _r set ["cut",1 + (_r get "cut")]; };
		};
		_result
	};
};
CR_restore = {
	bcombat_fnc_task_set = CR_set;
	bcombat_fnc_cover_choose = CR_choose;
	bcombat_fnc_cover_claim_move = CR_claim;
	bcombat_fnc_owner_log = CR_log;
	bcombat_fnc_cover_exit = CR_exit;
	bcombat_fnc_bullet_react = CR_react;
	call BCB_launchRestore;
};
CR_init = {
	params ["_u","_team","_v"];
	private _r = createHashMapFromArray [["team",_team],["opponent",_v],["events",[]],["focus",-1],["screen",0],["safe",0],["deny",0],
		["approach",0],["shots",0],["smoke",0],["screenShots",0],["afterShots",0],["isolated",0],["linked",0],["chosen",0],
		["excluded",0],["admits",0],["displaced",0],["cut",0],["separated",0],["rejoined",0],["heldTime",0],["visibleTime",0]];
	_u setVariable ["CR_record",_r];
	_u addEventHandler ["FiredMan",{
		params ["_u","_weapon","","","_ammo"];
		private _r = _u getVariable "CR_record";
		if (isNil "_r") exitWith {};
		if (_weapon == "Throw" && { _ammo isKindOf "SmokeShell" }) then {
			_r set ["smoke",1 + (_r get "smoke")];
			[_u,"smoke",[]] call CR_event;
		};
		if (_weapon != primaryWeapon _u) exitWith {};
		_r set ["shots",1 + (_r get "shots")];
		_r set ["lastShot",time];
		_r set ["shotTask",(_u getVariable ["bcombat_task",[]]) param [0,scriptNull]];
		private _v = _r get "opponent";
		private _blocked = !isNull _v && { !([_u,_v] call BCB_isExposed) };
		if (_blocked) then { _r set ["screenShots",1 + (_r get "screenShots")]; };
		[_u,"shot",[_blocked,[_u] call bcombat_fnc_cover_owns_stop]] call CR_event;
		if ((_r get "safe") == 1) then { _r set ["afterShots",1 + (_r get "afterShots")]; };
	}];
};
CR_sample = {
	params ["_man","_v","_dt","_duration"];
	private _r = _man getVariable "CR_record";
	private _focus = _r get "focus";
	if (_focus < 0 || { time - _focus >= _duration } || { isNull _v }) exitWith {};
	private _blocked = !([_man,_v] call BCB_isExposed);
	if (_blocked) then {
		_r set ["screen",(_r get "screen") + _dt];
		if (time - (_r getOrDefault ["since",time,true]) >= 1) then { _r set ["safe",1]; };
	} else { _r deleteAt "since"; };
	if (!_blocked && { [_v,"VIEW",_man] checkVisibility [eyePos _v,eyePos _man] <= 0.5 }
		&& { [_v,"VIEW",_man] checkVisibility [aimPos _v,aimPos _man] <= 0.5 }) then {
		if (time - (_r getOrDefault ["blind",time,true]) >= 1) then { _r set ["deny",1]; };
	} else { _r deleteAt "blind"; };
	private _held = [_man] call bcombat_fnc_cover_owns_stop;
	if (_held) then {
		_r set ["heldTime",(_r get "heldTime") + _dt];
		private _known = _man targetKnowledge _v;
		if ((_known param [1,false]) && { (_known param [2,-99]) > time - 1 } && { [_man,_v] call bcombat_fnc_is_visible }) then {
			_r set ["visibleTime",(_r get "visibleTime") + _dt];
		};
	};
	{
		_x params ["","_at","_origin","_dest"];
		if (_at >= _focus && { count _dest >= 2 }) then {
			_r set ["approach",(_r get "approach") max ((_origin distance2D _dest) - (_man distance2D _dest))];
		};
	} forEach (_man getVariable ["BCB_issues",[]]);
};
