// A real fire task on a stationary owned STOP has time to engage without borrowing speed.
// Keep time, order and speed assertions independent. The benchmark measures physical progress.
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;

private _noPause = {
	params ["_unit", "_state"];
	!(_state getOrDefault ["paused", false]) && { !(_unit getVariable ["bcombat_fire_stopped", false]) }
		&& { !(_unit getVariable ["bcombat_stop_overwatch", false]) }
		&& { isNil { _unit getVariable "bcombat_stop_ai_state" } }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
};
private _fire = "bcombat_fnc_task_fire";
{
	private _case = _x;
	private _start = [5420 + 200 * _forEachIndex, 7210, 0];
	private _late = _case in ["delayed sight", "delayed Move"];
	private _u = [west, _start, ["B_Soldier_F", "B_Soldier_AR_F"] select _late] call BCT_spawnUnit;
	private _e = [east, _start vectorAdd [0,75,0]] call BCT_spawnUnit;
	private _other = [east, _start vectorAdd [12,75,0]] call BCT_spawnUnit;
	private _group = group _u;
	_group setCombatMode "BLUE";
	_group setSpeedMode "LIMITED";
	_group setBehaviour "COMBAT";
	_u allowDamage false;
	_u allowFleeing 0;
	_u disableAI "AUTOCOMBAT";
	_u setDir 0;
	_u forceSpeed 2.25;
	doStop _u;
	{
		_x allowDamage false;
		_x disableAI "ALL";
		removeAllWeapons _x;
		_u reveal [_x, 4];
	} forEach [_e, _other];
	[[_u, 8] call BCT_waitUnitInit, _case + " init"] call BCT_assertTrue;
	[[{ currentCommand _u == "STOP" && { vectorMagnitude velocity _u < 0.5 }
		&& { [_u,_e] call bcombat_fnc_is_visible } && { [_u,_other] call bcombat_fnc_is_visible } }, 5] call BCT_waitUntil,
		_case + " visible contacts and stationary STOP"] call BCT_assertTrue;
	[[_u] call bcombat_fnc_can_reposition, _case + " mission STOP alone grants no movement permission"] call BCT_assertFalse;
	[_u, _u, _start, [], time + 30, time + 60] call BCT_fakeCoverHold;
	[_u, "move", ["STOP", _start]] call bcombat_fnc_owner_note_issued;
	[[{ !([_u] call bcombat_fnc_cover_stop_pending) }, 2, 0.02] call BCT_waitUntil, _case + " established claim"] call BCT_assertTrue;

	// Block a known contact until after the fire script's first engagement.
	private _wall = objNull;
	if (_late) then {
		private _at = _start vectorAdd [0,8,0];
		_wall = createVehicle ["Land_CncWall4_F",_at,[],0,"CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _at;
		[[{ !([_u,_e] call bcombat_fnc_is_visible) }, 2, 0.02] call BCT_waitUntil, _case + " initial sight blocked"] call BCT_assertTrue;
	};
	// A higher priority refresh in the admission frame must keep the original task's origin.
	isNil {
		_group setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		private _priority = [bcombat_task_prio_fire_normal, bcombat_task_prio_initiative] select (_case == "promotion");
		[[_u, _fire, _priority, [_e, 2]] call bcombat_fnc_task_set, _case + " admitted"] call BCT_assertTrue;
		[[_u, _fire, bcombat_task_prio_return_fire, [_e, 2]] call bcombat_fnc_task_set, _case + " escalation"] call BCT_assertTrue;
	};
	private _state = _u getVariable ["bcombat_fire_state", createHashMap];
	private _handle = (_u getVariable ["bcombat_task", []]) param [0, scriptNull];
	if (_late) then {
		[[{ _state getOrDefault ["engaged",false] }, 1, 0.02] call BCT_waitUntil, _case + " task entered while blind"] call BCT_assertTrue;
		[!("pauseKind" in _state) && { !(_state getOrDefault ["directActive",false]) }
			&& { [_u,_state] call _noPause } && { getForcedSpeed _u == 2.25 }, _case + " no pause before sight"] call BCT_assertTrue;
		if (_case == "delayed Move") then {
			_u doMove (_start vectorAdd [0,25,0]);
			[[{ currentCommand _u == "MOVE" && { !([_u] call bcombat_fnc_cover_owns_stop) } }, 1, 0.02] call BCT_waitUntil,
				"replacement took effect before first sight"] call BCT_assertTrue;
		};
		deleteVehicle _wall;
	};
	[[{ _state getOrDefault ["directActive", false] && { _state getOrDefault ["engaged", false] } }, 2, 0.02] call BCT_waitUntil,
		format ["%1 direct engagement (command %2)", _case, currentCommand _u]] call BCT_assertTrue;
	if (_case == "delayed Move") then {
		// The Move came while he was engaged, so it goes before the pause his first sight would have brought.
		[[_u,_state] call _noPause && { getForcedSpeed _u == 2.25 }, _case + " is not held up by the fire that follows it"] call BCT_assertTrue;
		[_u] call bcombat_fnc_task_clear;
		[[_u,_e,_other]] call BCT_cleanup;
		continue
	};
	if (_case == "promotion") then {
		[_state getOrDefault ["paused", false] && { getForcedSpeed _u == bcombat_fire_pause_speed }, _case + " still needs a physical pause"] call BCT_assertTrue;
		[_u] call bcombat_fnc_task_clear;
		[getForcedSpeed _u, 2.25, "physical pause restores the old cap"] call BCT_assertEqual;
	} else {
		[[_u,_state] call _noPause, _case + " has no speed ownership"] call BCT_assertTrue;
		[getForcedSpeed _u, 2.25, _case + " leaves the original cap in force"] call BCT_assertEqual;
		private _hardEnd = _state getOrDefault ["hardEnd", 0];
		private _until = _state getOrDefault ["pauseUntil", 0];
		[_hardEnd > _until && { _until > time } && { (_state getOrDefault ["contactDelay",0]) == ([3,5] select _late) },
			_case + " full engagement and weapon-specific contact delay"] call BCT_assertTrue;
		if (_case == "replacement") then {
			// A fire task with only its minimum engagement would end before this point.
			[[{ time > (_state getOrDefault ["engageUntil",0]) + 0.2 }, 4, 0.02] call BCT_waitUntil, "passed the minimum duration"] call BCT_assertTrue;
			[!scriptDone _handle && { [_u] call bcombat_fnc_cover_owns_stop }, "contact clock still active at cover"] call BCT_assertTrue;
			_u doMove (_start vectorAdd [0,-30,0]);
			[[{ currentCommand _u == "MOVE" && { !([_u] call bcombat_fnc_cover_owns_stop) } }, 1, 0.02] call BCT_waitUntil, "replacement releases the STOP"] call BCT_assertTrue;
			isNil {
				[[_u, _fire, bcombat_task_prio_return_fire, [_e, 2]] call bcombat_fnc_task_set, "same-target refresh"] call BCT_assertTrue;
				[[_u, _fire, bcombat_task_prio_hit_return_fire, [_other, 2]] call bcombat_fnc_task_set, "retarget"] call BCT_assertTrue;
			};
			[!scriptDone _handle && { (_u getVariable ["bcombat_fire_state", createHashMap]) isEqualRef _state }
				&& { (_state getOrDefault ["enemy",objNull]) == _other }, "retarget stays within the original task"] call BCT_assertTrue;
			[(_state getOrDefault ["pauseUntil",0]) > _until, "continued direct contact extends activity"] call BCT_assertTrue;
			[_state getOrDefault ["hardEnd",-1], _hardEnd, "retarget cannot restart the hard limit"] call BCT_assertEqual;
			[[_u,_state] call _noPause && { getForcedSpeed _u == 2.25 }, "retarget must not brake the new Move"] call BCT_assertTrue;

			// Preempt through the registry without issuing a competing engine command.
			bcombat_task_registry set ["BCT_interrupt_fire", [{ sleep 5; }, {}]];
			[[_u,"BCT_interrupt_fire",bcombat_task_prio_cover,[]] call bcombat_fnc_task_set, "preempt fire"] call BCT_assertTrue;
			[isNil { _u getVariable "bcombat_fire_state" } && { _u checkAIFeature "AUTOTARGET" }
				&& { getForcedSpeed _u == 2.25 }, "preemption drops timing and restores only acquired features"] call BCT_assertTrue;
			[_u] call bcombat_fnc_task_clear;
			bcombat_task_registry deleteAt "BCT_interrupt_fire";

			// The Move still stands, so a new engagement takes no pause either.
			// Arma plans a Move some 10 to 20 ms after it was given. Until then nobody can read where it leads, and an engagement
			// that begins in between is held for the 0.1 s to the next look. A server at 900 frames a second gets here within 2 ms.
			[[{ (([_u] call bcombat_fnc_order_reading) select 3) == "move" }, 2, 0.02] call BCT_waitUntil, "the Move is planned"] call BCT_assertTrue;
			[[_u, _fire, bcombat_task_prio_return_fire, [_other, 2]] call bcombat_fnc_task_set, "successor admitted"] call BCT_assertTrue;
			[[{ [_u] call bcombat_fnc_is_stopped }, 2, 0.02] call BCT_waitUntil, "no pause for a successor under the same Move"] call BCT_assertFalse;
			[_u] call bcombat_fnc_task_clear;
			[getForcedSpeed _u, 2.25, "successor leaves the original cap"] call BCT_assertEqual;
		} else {
			_u forceSpeed 0;
			_u doMove (_start vectorAdd [0,-30,0]);
			[[{ scriptDone _handle && { isNil { _u getVariable "bcombat_fire_state" } } }, 2, 0.02] call BCT_waitUntil,
				"later mission zero withdraws reposition permission"] call BCT_assertTrue;
			[getForcedSpeed _u, 0, "cleanup leaves the later mission zero intact"] call BCT_assertEqual;
		};
	};
	[[_u,_e,_other]] call BCT_cleanup;
} forEach ["replacement", "mission lock", "promotion", "delayed sight", "delayed Move"];
_saved params ["_detail", "_initiative", "_halt"];
bcombat_degradation_distance = _detail;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _halt;
