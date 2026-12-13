params ["_op", "_args"];
switch (_op) do {
	case "place": {
		_args params ["_pair", "_ids", "_owners", "_protected", "_marks", "_bothCopies"];
		BCR_pair = _pair;
		BCR_trial = 0;
		BCR_token = objNull;
		private _limit = diag_tickTime + 12;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			diag_tickTime > _limit || { BCR_units findIf { isNull _x } < 0
				&& { (BCR_units apply { local _x }) isEqualTo (_owners apply { _x == clientOwner }) } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		BCR_marks = _marks;
		for "_step" from 1 to 2 do {
			{
				if (_bothCopies && { !local _x }) then { _x allowDamage false };
				if (local _x) then {
					_x disableAI "MOVE";
					_x disableAI "FIREWEAPON";
					if (_protected) then { _x allowDamage false };
					_x setPosATL (_marks select _forEachIndex);
				};
			} forEach BCR_units;
			sleep 0.5;
		};
		[(BCR_units apply { local _x }) isEqualTo (_owners apply { _x == clientOwner })]
	};
	case "attach": {
		_args params ["_centre", "_early"];
		BCR_early = _early;
		BCR_observed = objNull;
		BCR_parents = {
			(getShotParents _this) apply {
				if (isNull _x) then { -2 } else { BCR_units find _x }
			}
		};
		BCR_install = {
			BCR_observed = _this;
			private _hook = BCR_observed addEventHandler ["Explode", {
				["echo", [(_this select 0) == BCR_observed, local (_this select 0),
					(_this select 1) distance2D BCR_site, (_this select 0) call BCR_parents]] call BCR_emit;
				nil
			}];
			private _end = BCR_observed addEventHandler ["Deleted", {
				params ["_obj"];
				["deleted", [_obj == BCR_observed, local _obj, !isNull _obj,
					_obj distance2D BCR_site]] call BCR_emit;
				nil
			}];
			["track", [_hook, _end, local BCR_observed, BCR_observed == BCR_token]] call BCR_emit;
		};
		BCR_activate = {
			["request", [BCR_seen find BCR_token, BCR_units apply { _x distance2D BCR_token }]] call BCR_emit;
			// Also observe a case with the ordinary simulation lifecycle.
			if (!BCR_natural) then { triggerAmmo BCR_token };
			["result", BCR_units apply { _x call BCR_read }] call BCR_emit;
		};
		BCR_read = {
			[local _this, alive _this, isDamageAllowed _this, damage _this > 0,
				getSuppression _this > 0, behaviour _this]
		};
		// Separate a missing entity callback from an unobserved simulation object.
		// Ordinals and object equality are local to this process.
		BCR_seen = [];
		BCR_site = _centre;
		BCR_created = addMissionEventHandler ["ProjectileCreated", {
			params ["_obj"];
			if (typeOf _obj == "mini_Grenade") then {
				private _index = BCR_seen pushBack _obj;
				["created", [_index, local _obj, _obj distance2D BCR_site, typeName _this, _obj call BCR_parents]] call BCR_emit;
				if (BCR_early) then { _obj call BCR_install };
			};
			nil
		}];
		BCR_keys = [];
		BCR_extraKeys = [];
		BCR_actorState = {
			[_this getVariable ["bcombat_last_hit", -1],
				(_this getVariable ["bcombat_suppression_level", 0]) > 0]
		};
		{
			private _near = _x addEventHandler ["AmmoExplodedNear", {
				private _u = _this select 0;
				private _obj = _this param [1, objNull];
				if !(_obj isEqualType objNull) then { _obj = objNull };
				["AmmoExplodedNear", [BCR_units find _u, _this apply { typeName _x },
					_u call BCR_read, !isNull _obj, local _obj, !isNull _obj && { _obj == BCR_token },
					typeOf _obj, (_this param [4, ""]) isEqualTo "mini_Grenade",
					if (isNull _obj) then { -1 } else { BCR_seen find _obj },
					if (isNull _obj) then { [] } else { _obj call BCR_parents }]] call BCR_emit;
				nil
			}];
			private _control = _x addEventHandler ["Explosion", {
				private _u = _this select 0;
				["Explosion", [BCR_units find _u, _this apply { typeName _x }, _u call BCR_read]] call BCR_emit;
				nil
			}];
			BCR_keys append [_near, _control];
			private _hit = _x addEventHandler ["Hit", {
				params ["_u", "_source", "_amount", ["_who", objNull]];
				["hit", [BCR_units find _u, local _u, _amount > 0.01, [_source, _who] apply {
					if (isNull _x) then { -2 } else { BCR_units find _x }
				}, _u call BCR_read, _u call BCR_actorState]] call BCR_emit;
				nil
			}];
			private _pass = _x addEventHandler ["Suppressed", {
				params ["_u"];
				["pass", [BCR_units find _u, local _u, _this apply { typeName _x }]] call BCR_emit;
				nil
			}];
			BCR_extraKeys append [_hit, _pass];
		} forEach BCR_units;
		["extra", BCR_extraKeys] call BCR_emit;
		call compile preprocessFileLineNumbers "watch.sqf";
		if (BCR_mode == "detail" && { !(call BCR_watchStart) }) exitWith { [false] };
		if (BCR_mode == "detail") then {
			BCR_originalTrigger = bcombat_fnc_fsm_trigger;
			bcombat_fnc_fsm_trigger = {
				// The release function re-enters in an unscheduled context when needed.
				if (canSuspend) exitWith { _this call BCR_originalTrigger };
				private _who = BCR_units find (_this select 0);
				private _ok = _this call BCR_originalTrigger;
				if (_who >= 0) then {
					["trigger", [_who, local (_this select 0), _this param [1, 0],
						(_this param [2, 0]) > 0, _ok]] call BCR_emit;
				};
				_ok
			};
		};
		if (BCR_loaded) then {
			BCR_relay = ["bcombat_grenadeExploded", {
				["relay", [_this apply { typeName _x }]] call BCR_emit;
			}] call CBA_fnc_addEventHandler;
			["gates", [BCR_relay, bcombat_allow_hearing, bcombat_degradation_distance, BCR_units apply {
				[local _x, [_x] call bcombat_fnc_is_ai_unit, [_x] call bcombat_fnc_is_in_detail_range]
			}]] call BCR_emit;
		};
		["attach", [BCR_units apply { netId _x }, BCR_keys, BCR_units apply { _x distance2D _centre },
			[0, 1, 2] apply { (BCR_units select _x) distance2D (BCR_marks select _x) }]] call BCR_emit;
		[BCR_created >= 0 && { (BCR_keys + BCR_extraKeys) findIf { _x < 0 } < 0 }]
	};
	case "create": {
		// Reuse the synthetic game event from test_mp_hearing. No manual relay.
		BCR_natural = _args select 2;
		BCR_token = createVehicle ["mini_Grenade", _args select 0, [], 0, "CAN_COLLIDE"];
		if (isNull BCR_token || { !local BCR_token }) exitWith { [false] };
		if (_args select 3) then {
			// The existing distant control is local to the creator.
			private _author = BCR_units select 2;
			BCR_token setShotParents [_author, _author];
		};
		private _key = BCR_token addEventHandler ["Explode", {
			private _obj = _this select 0;
			["Explode", [_this apply { typeName _x }, _obj == BCR_token, local _obj, !isNull _obj,
				(_this select 1) distance2D BCR_site, (_this select 0) call BCR_parents]] call BCR_emit;
			nil
		}];
		if (_key < 0) exitWith { [false] };
		["creation", [_key, BCR_seen find BCR_token, local BCR_token, BCR_natural, BCR_token call BCR_parents]] call BCR_emit;
		if (_args select 1) then {
			isNil { call BCR_activate };
		};
		[true]
	};
	case "observe": {
		if (_args select 0) then {
			if (count BCR_seen == 1 && { !isNull (BCR_seen select 0) }) then {
				(BCR_seen select 0) call BCR_install;
			};
		};
		["parents", BCR_seen apply { if (isNull _x) then { [] } else { _x call BCR_parents } }] call BCR_emit;
		["observe", BCR_seen apply { [!isNull _x, local _x] }] call BCR_emit;
		[true]
	};
	case "activate": {
		if (isNull BCR_token || { !local BCR_token }) exitWith { [false] };
		isNil { call BCR_activate };
		[true]
	};
	case "check": {
		["check", BCR_units apply { _x call BCR_read }] call BCR_emit;
		["addon", BCR_units apply { _x call BCR_actorState }] call BCR_emit;
		if (BCR_trial != 0) then { ["remaining", BCR_seen apply { !isNull _x }] call BCR_emit };
		if (BCR_trial == 0) then {
			["positions", [0, 1, 2] apply { (BCR_units select _x) distance2D (BCR_marks select _x) }] call BCR_emit;
		};
		[BCR_units findIf { isNull _x } < 0 && { BCR_trial != 0 || {
			allUnits findIf { _x != HC1 && { !(_x in BCR_units) } } < 0
		} }]
	};
	case "turn": {
		BCR_control = objNull;
		{
			if (local _x) then {
				_x setDir (_x getDir (_args select 0));
				_x doWatch (_args select 0);
			};
		} forEach (BCR_units select [0, 2]);
		[BCR_mode == "detail"]
	};
	case "contact": {
		_args params ["_key", "_point"];
		private _limit = diag_tickTime + 5;
		waitUntil {
			sleep 0.05;
			BCR_control = objectFromNetId _key;
			diag_tickTime > _limit || { !isNull BCR_control }
		};
		if (isNull BCR_control) exitWith { [false] };
		["contact", [netId BCR_control, local BCR_control, BCR_control distance2D _point]] call BCR_emit;
		[alive BCR_control]
	};
	case "verify": {
		["verify", (BCR_units select [0, 2]) apply {
			[local _x, alive _x, _x knowsAbout BCR_control, (_x targetKnowledge BCR_control) select 2,
				[_x, "VIEW", BCR_control] checkVisibility [eyePos _x, eyePos BCR_control]]
		}] call BCR_emit;
		[alive BCR_control]
	};
	case "detach": {
		removeMissionEventHandler ["ProjectileCreated", BCR_created];
		{
			_x removeEventHandler ["AmmoExplodedNear", BCR_keys select (2 * _forEachIndex)];
			_x removeEventHandler ["Explosion", BCR_keys select (2 * _forEachIndex + 1)];
			_x removeEventHandler ["Hit", BCR_extraKeys select (2 * _forEachIndex)];
			_x removeEventHandler ["Suppressed", BCR_extraKeys select (2 * _forEachIndex + 1)];
		} forEach BCR_units;
		if (BCR_mode == "detail") then {
			bcombat_fnc_fsm_trigger = BCR_originalTrigger;
			BCR_originalTrigger = nil;
			call BCR_watchEnd;
		};
		if (BCR_loaded) then { ["bcombat_grenadeExploded", BCR_relay] call CBA_fnc_removeEventHandler };
		["detach", [isNull BCR_token]] call BCR_emit;
		if (!isNull BCR_token) then { deleteVehicle BCR_token };
		[true]
	};
	default { [false] };
}
