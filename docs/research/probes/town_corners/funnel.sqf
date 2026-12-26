// Logged separately from the one-second census. Only voluntary_commit charges
// these clocks in the AI squads. No writes to a soldier, group or mod cache.
TC_settings = {
	if (!isNil "TC_bodyPanel") then {
		["bodySettings",bcombat_dev_body,bcombat_dev_cover,bcombat_halt_squad_date,bcombat_halt_own,bcombat_halt_own_seconds] call TC_log;
	};
	if (!isNil "TC_haltPanel") then {
		["haltSettings",bcombat_dev_cover,bcombat_halt_squad_date,bcombat_halt_own,bcombat_halt_own_seconds,bcombat_dev_body] call TC_log;
	};
	["settings",bcombat_allow_halt_cover,bcombat_allow_contact_cover,bcombat_allow_initiative,
		bcombat_halt_radius,bcombat_halt_max_travel,bcombat_halt_min_travel,bcombat_cover_radius,
		bcombat_degradation_distance,bcombat_debug_enable,bcombat_debug_levels] call TC_log;
};
TC_watch = {
	params ["_u","_who"];
	private _now = [_u getVariable ["bcombat_halt_next",-1],_u getVariable ["bcombat_contact_next",-1],
		_u getVariable ["bcombat_position_next",-1]];
	if (_now isNotEqualTo (TC_clocks select _who)) then {
		TC_clocks set [_who,_now];
		["clocks",time,_who,str _u,_u getVariable ["bcombat_disposition",-1],_now] call TC_log;
	};
};

// First failure at the sample. The three checks below inherit locals from TC_funnel.
// Owners, AI eligibility and detail range are checked once for this fixture.
TC_haltCheck = {
	if (_cmd == "MOVE" && { !_formation }) exitWith { "private MOVE" };
	if (time < (_u getVariable ["bcombat_halt_next",-1])) exitWith { "cooldown" };
	if (_busy) exitWith { "owner" };
	if (vectorMagnitude velocity _u >= 0.5) exitWith { "vertical motion" };
	if (_level > 25) exitWith { "suppressed" };
	if (_recent) exitWith { "recent fire in" };
	if (_u != _ldr && { bcombat_cover_mode != 1 || { _cmd != "" && { !_formation && { !_attack } } } }) exitWith { "command" };
	if (!_halted && { !_own }) exitWith { "not halted" };
	if (!_move) exitWith { "movement locked" };
	if ((_knowledge select 1) >= bcombat_halt_threat_fresh) exitWith { "stale" };
	if (_d < bcombat_halt_min_distance) exitWith { "enemy close" };
	if (_d > _range) exitWith { "out of range" };
	if (_area isEqualTo []) exitWith { "no slot" };
	private _gap = _u distance2D (_area select 0);
	if (_gap > (_area select 1)) exitWith { "outside slot" };
	private _reach = ((_gap + (_area select 1)) min bcombat_halt_max_travel) + 5;
	private _here = [];
	private _intent = ["evade","hold"] select _fire;
	private _cover = [_u,_target,bcombat_cover_radius apply { _x min _reach },_area,[],_intent,
		[getPosASL _u,[true,_point],_here]] call TC_find_cover_pos;
	if (isNil "_cover") exitWith { ["no spot","sheltered"] select (_here param [0,false]) };
	private _pos = _cover select 0;
	private _travel = _u distance2D _pos;
	if (_travel < bcombat_halt_min_travel) exitWith { "under minimum" };
	if (_travel > bcombat_halt_max_travel || { _travel > (bcombat_cover_radius select ((_cover select 2) == 1)) }) exitWith { "over maximum" };
	if !([_u,_pos] call bcombat_fnc_can_move_to_cover) exitWith { "destination" };
	"candidate"
};

TC_contactCheck = {
	if (time < (_u getVariable ["bcombat_contact_next",-1])) exitWith { "cooldown" };
	if (bcombat_cover_mode != 1) exitWith { "leader only" };
	if (_u == _ldr) exitWith { "leader" };
	if (!alive _ldr) exitWith { "no leader" };
	if !(_u checkAIFeature "AUTOCOMBAT") exitWith { "AUTOCOMBAT" };
	if (!_move) exitWith { "movement locked" };
	if (_attack) exitWith { "attack" };
	if (!_fire) exitWith { "fire locked" };
	if (_evading) exitWith { "grenade" };
	if (_cmd == "STOP") exitWith { "STOP" };
	if (!_formation) exitWith { "not in formation" };
	if (_busy) exitWith { "owner" };
	if (!isNil { _u getVariable "bcombat_cover_retry" }) exitWith { "retry" };
	if ([_u] call bcombat_fnc_is_stopped) exitWith { "stopped" };
	if (_level > 25) exitWith { "suppressed" };
	if (_recent) exitWith { "recent fire in" };
	if (_hit) exitWith { "recent hit" };
	if (vectorMagnitude velocity _ldr < 0.5) exitWith { "leader still" };
	if (_halted) exitWith { "halted" };
	if (_area isEqualTo [] || { ((_area select 0) select [0,2]) isEqualTo [0,0] }) exitWith { "no slot" };
	([_u,_target] call bcombat_fnc_perceived_contact) params ["_valid","","_place","_age","_error"];
	if (!_valid) exitWith { "no fix" };
	private _dist = _u distance2D _place;
	if (_dist < bcombat_halt_min_distance) exitWith { "enemy close" };
	if (_dist > _range) exitWith { "out of range" };
	if (_age >= 10) exitWith { "stale" };
	if !([_age,_error,_dist] call bcombat_fnc_precise_fix) exitWith { "imprecise" };
	private _s = [_u,_target,false,"contact",-1,bcombat_task_prio_initiative] call TC_cover_situation;
	if ((_s get "source") != "knowledge") exitWith { "no knowledge" };
	if (_s get "explicit") exitWith { "explicit order" };
	if ((_s get "stances") isEqualTo []) exitWith { "no stance" };
	if (_s get "inMotion" && { ([_s get "base",[_s get "stance"] call bcombat_fnc_cover_body_height,
		(_s get "anchor") select 1,_u,_target] call bcombat_fnc_close_cover_probe) select 0 }) exitWith { "sheltered" };
	private _held = [_s] call bcombat_fnc_cover_held;
	if (_held findIf { (_x select 0) == "stay" } >= 0) exitWith { "sheltered" };
	private _result = [_s,_held] call TC_cover_choose;
	if (_s get "search" == "dominated") exitWith { "dominated" };
	if ((_result select 2) isEqualTo []) exitWith {
		if ((_s getOrDefault ["rawSlots",0]) == 0) exitWith { "no spot" };
		if ((_s get "longEnough") == 0) exitWith { "all short" };
		if ((_s get "filteredSlots") == 0) exitWith { "pose or destination" };
		"no engaging spot"
	};
	"candidate"
};

TC_freeCheck = {
	if (_d < 8) exitWith { "under eight" };
	if (_d > _range) exitWith { "out of range" };
	if ([_u] call bcombat_fnc_is_stopped) exitWith { "stopped" };
	if (_cmd == "MOVE") exitWith { "MOVE" };
	if ([_u,true] call bcombat_fnc_is_command_busy) exitWith { "command busy" };
	if !(_cmd in ["","ATTACK"]) exitWith { ["command","attack"] select _attack };
	if (vectorMagnitude velocity _u >= 0.5) exitWith { "vertical motion" };
	if ([_u] call bcombat_fnc_scout_active) exitWith { "scout" };
	if ([_u] call bcombat_fnc_corner_down) exitWith { "corner" };
	if (!canFire _u) exitWith { "cannot fire" };
	if !([_u] call bcombat_fnc_may_open_fire) exitWith { "hold fire" };
	if !(_u checkAIFeature "FIREWEAPON") exitWith { "FIREWEAPON" };
	if !(_u checkAIFeature "TARGET") exitWith { "TARGET" };
	if !(_u checkAIFeature "AUTOTARGET") exitWith { "AUTOTARGET" };
	if (_u getVariable ["bcombat_lof_blocked",false]) exitWith { "line blocked" };
	if ((_u ammo currentWeapon _u) <= 0) exitWith { "ammo" };
	if (_level > 30 + 30 * (_u getVariable ["bcombat_disposition",0.5])) exitWith { "initiative suppression" };
	if ([_u,"VIEW",_target] checkVisibility [eyePos _u,_point] > bcombat_visibility_threshold
		&& { ([_u,_raw,time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
		&& { [_u,_point,_target] call bcombat_fnc_initiative_burst_line_open }) exitWith { "working view" };
	if (_seen < 0) exitWith { "no sight" };
	if (_level > 25) exitWith { "suppressed" };
	if (_d < bcombat_halt_min_distance) exitWith { "enemy close" };
	if (_cmd != "") exitWith { "attack" };
	if (!unitReady _u) exitWith { "not ready" };
	if !([_u] call bcombat_fnc_search_order_free) exitWith { "plan" };
	if !(((group _u) call bcombat_fnc_group_get_waypoint) select 3) exitWith { "waypoint" };
	if (_u != _ldr && { bcombat_cover_mode != 1 }) exitWith { "leader only" };
	if (getForcedSpeed _u >= 0) exitWith { "speed" };
	if (!_move) exitWith { "movement locked" };
	if !(_u checkAIFeature "AUTOCOMBAT") exitWith { "AUTOCOMBAT" };
	if !(_u checkAIFeature "SUPPRESSION") exitWith { "SUPPRESSION" };
	if (_evading) exitWith { "grenade" };
	if (time < (_u getVariable ["bcombat_lof_suppress_until",0])) exitWith { "fire inhibited" };
	if (currentWeapon _u != primaryWeapon _u) exitWith { "weapon" };
	if (!isNull assignedTarget _u && { assignedTarget _u != _target }) exitWith { "assignment" };
	if (!isNull getAttackTarget _u && { getAttackTarget _u != _target }) exitWith { "focus" };
	if ([_u,_target] call bcombat_fnc_lof_is_protected) exitWith { "protected" };
	if !(toUpper unitPos _u in ["AUTO",toUpper (_u getVariable ["bcombat_stance",""])]) exitWith { "stance" };
	if (!isNil { _u getVariable "bcombat_cover_retry" }) exitWith { "retry" };
	if (time - (_u getVariable ["bcombat_fire_time",-1e6]) < 2) exitWith { "firing" };
	if (_hit) exitWith { "recent hit" };
	if (_recent) exitWith { "recent fire in" };
	if (time < (_u getVariable ["bcombat_position_next",-1])) exitWith { "cooldown" };
	if !([_u,_target,_stamp] call bcombat_fnc_position_fresh) exitWith { "spent sight" };
	if (_busy) exitWith { "owner" };
	if (!_halted && { !_own }) exitWith { "not halted" };
	private _bounds = [_u] call bcombat_fnc_position_area;
	if !(_u inArea _bounds) exitWith { "beyond area" };
	private _episode = createHashMapFromArray [["area",_bounds],["history",[]]];
	private _options = [];
	private _stats = [];
	[_u,_target,_point,_seen,_episode,_options,_stats] call TC_position_moves;
	if (_options isNotEqualTo []) exitWith { "candidate" };
	if ((_stats select 0) == 0) exitWith { "no slot beyond minimum" };
	["no firing lane","unusable lane"] select ((_stats select 2) > 0)
};

TC_funnel = {
	params ["_u","_who","_sec"];
	private _cmd = currentCommand _u;
	private _ldr = leader _u;
	private _attack = [_u] call bcombat_fnc_in_engine_attack;
	private _halted = ([group _u] call TC_group_halt_state) select 0;
	private _raw = [];
	private _enemy = _u findNearestEnemy _u;
	private _target = [_u,_enemy,_raw] call bcombat_fnc_initiative_target;
	private _panel = !isNil "TC_haltPanel";
	private _own = _panel && { !_halted } && { [_u] call bcombat_fnc_halt_own_ready };
	private _report = false;
	private _knowledge = if (_raw isEqualTo []) then { [] } else { [_raw,time] call bcombat_fnc_knowledge_from_raw };
	if (_panel && { isNull _target } && { _raw isNotEqualTo [] } && { bcombat_dev_cover && { bcombat_halt_squad_date } }) then {
		private _focus = getAttackTarget _u;
		if (isNull _focus || { !alive _focus } || { !([_u,_focus] call bcombat_fnc_is_enemy) }) then { _focus = _enemy; };
		_knowledge = [_u,_focus,_raw,time] call bcombat_fnc_halt_knowledge;
		if ((_knowledge select 1) >= 0 && { (_knowledge select 1) < bcombat_halt_threat_fresh }) then {
			_target = _focus;
			_report = true;
		};
	};
	private _anchor = if (isNull _target) then { [false] } else { [_u,_knowledge] call bcombat_fnc_anchor_from_knowledge };
	private _shared = switch (true) do {
		case !([_u] call bcombat_fnc_is_ai_unit): { "AI" };
		case (behaviour _u != "COMBAT"): { "behaviour" };
		case ([_u] call bcombat_fnc_is_player_led): { "player" };
		case ([_u] call bcombat_fnc_has_task): { "task" };
		case (!local group _u): { "remote" };
		case (bcombat_degradation_distance >= 0): { "check detail" };
		case ([_u,"move"] call bcombat_fnc_owner_holds): { "move held" };
		case (isNull _target && { _raw isEqualTo [] }): { "no target" };
		case (_raw param [7,false]): { "ignored" };
		case !(_knowledge select 0): { "unknown" };
		case ((_knowledge select 1) < 0): { "undated" };
		case (isNull _target): { "older than memory" };
		case (!([_u,_target] call bcombat_fnc_is_enemy) || { captive _target }): { "invalid target" };
		case ((_knowledge select 3) in [[],[0,0,0]]): { "unplaced" };
		case !(_anchor select 0): { "no anchor" };
		default { "" };
	};
	private _h = _shared;
	private _c = _shared;
	private _p = _shared;
	if (_shared == "") then {
		([_u,_target,_raw,_anchor select 1] call bcombat_fnc_position_evidence) params ["_seen","_point","_stamp"];
		if (_report) then { _point = _anchor select 1; };
		private _d = _u distance2D _point;
		private _range = [_u] call TC_weapon;
		private _level = _u getVariable ["bcombat_suppression_level",0];
		private _recent = time - (_u getVariable ["bcombat_suppression_time",-1e6]) < 2;
		private _hit = time - (_u getVariable ["bcombat_last_hit",-1e6]) < 2;
		private _evade = _u getVariable ["bcombat_grenade_evade",[]];
		private _evading = _evade isNotEqualTo [] && { time < (_evade select 1) } && { _evade select 2 < 0 || { time - (_evade select 2) < bcombat_grenade_evade_after } };
		private _busy = _evading || { [_u] call bcombat_fnc_scout_active } || { [_u] call bcombat_fnc_hop_active };
		private _formation = [_u] call bcombat_fnc_in_formation;
		private _move = [_u] call bcombat_fnc_can_move_to_cover;
		private _fire = [_u] call bcombat_fnc_may_open_fire && { !([_u] call bcombat_fnc_fire_locked_by_mission) };
		private _area = [_u,"hold"] call bcombat_fnc_leash_area;
		_h = call TC_haltCheck;
		if (bcombat_allow_contact_cover) then { _c = call TC_contactCheck; };
		if (!_panel) then { _p = call TC_freeCheck; };
	};
	if (_panel) exitWith { ["haltGate",_sec,_who,_h,_report,_own,_halted] call TC_log; };
	if (!bcombat_allow_contact_cover) then { _c = "off"; };
	["gate",_sec,_who,_h,_c,_p,_halted,_attack] call TC_log;
};
