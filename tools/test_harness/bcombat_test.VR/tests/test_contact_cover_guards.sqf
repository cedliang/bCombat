private _base = [7000, 3200, 0];
#include "contact_setup.sqf"
// A stance order can take a frame to replace vanilla DOWN. Wait for a permitted
// firing stance before testing the score and cooldown in isolation.
_sub setUnitPos "UP";
[{ toUpper (unitPos _sub) == "UP" }, 2, 0.05] call BCT_waitUntil;
isNil {
	bcombat_allow_contact_cover = true;
	// Hold evidence steady across the lock matrix. The live walk case separately exercises
	// real perception. A formation teleport can briefly invalidate the engine's previous fix.
	_sub setPosATL _slot;
	[([_sub] call bcombat_fnc_cover_peek_stances) isNotEqualTo [], "Control must permit a firing stance"] call BCT_assertTrue;
	private _knowledge = bcombat_fnc_get_target_knowledge;
	private _fixtureAge = 1;
	private _fixtureError = 1;
	bcombat_fnc_get_target_knowledge = { [true, _fixtureAge, _fixtureError, (getPosASL _sub) vectorAdd [0,120,1.5]] };
	private _can = { [_sub, _enemy, [], true] call bcombat_fnc_contact_valid };
	[call _can, "Guard control must initially allow admission"] call BCT_assertTrue;
	// Four better-scoring but exposed spots precede a protected fifth.
	// Stub geometry and keep the actual contact pool, budgets and comparison.
	private _collect = bcombat_fnc_cover_collect;
	private _probe = bcombat_fnc_close_cover_probe;
	private _lane = bcombat_fnc_cover_lane_blocked;
	private _spot = bcombat_fnc_cover_spot_engage_stance;
	private _good = _slot vectorAdd [7,0,0];
	bcombat_fnc_cover_collect = {
		private _spots = [3.5,4,4.5,5,7] apply {
			private _score = [45,35] select (_x == 7);
			private _meta = createHashMapFromArray [["height",["low","full"] select (_x == 7)],["class","hard"],["parts",[_score,0,0,0,0,0,0]]];
			[_score,[_slot vectorAdd [_x,0,0],objNull,2,_meta]]
		};
		[getPosASL _sub,(_this select 5) select 0,15,[],_spots]
	};
	private _probes = 0;
	bcombat_fnc_close_cover_probe = { _probes = _probes + 1; [(_this select 0) distance2D _good < 0.1,objNull,1] };
	bcombat_fnc_cover_lane_blocked = { false };
	bcombat_fnc_cover_spot_engage_stance = { "Up" };
	{
		private _s = [_sub,_enemy,false,"contact",-1,bcombat_task_prio_initiative] call bcombat_fnc_cover_situation;
		_s set ["stance",_x];
		_probes = 0;
		([_s,[]] call bcombat_fnc_cover_choose) params ["_best","","","_counts"];
		[_probes,[5,1] select (_x == "STAND"),"Skip known low spots only when standing"] call BCT_assertEqual;
		[_counts,[1,1],"Only the protected spot spends route and engagement checks"] call BCT_assertEqual;
		[(_best select 0) == "cover" && { ((_best select 2) select 0) isEqualTo _good },"Fifth spot must remain available in " + _x] call BCT_assertTrue;
	} forEach ["STAND","CROUCH","PRONE"];
	bcombat_fnc_cover_collect = _collect;
	bcombat_fnc_close_cover_probe = _probe;
	bcombat_fnc_cover_lane_blocked = _lane;
	bcombat_fnc_cover_spot_engage_stance = _spot;
	private _cost = bcombat_fnc_contact_cost;
	bcombat_fnc_contact_cost = { 100 };
	private _answer = [_sub,_enemy] call bcombat_fnc_contact_try;
	[_answer, "press", format ["An inadequate improvement must lose to Press (slot=%1 stance=%2 cmd=%3 bounds=%4 decision=%5)",_slot,unitPos _sub,currentCommand _sub,[_sub,_enemy] call bcombat_fnc_contact_bounds,_sub getVariable ["bcombat_cover_decision",[]]]] call BCT_assertEqual;
	bcombat_fnc_contact_cost = _cost;
	[(_sub getVariable ["bcombat_contact_next",-1]) >= time + 4.9, "Failed searches also cost five seconds"] call BCT_assertTrue;
	[[_sub,_enemy] call bcombat_fnc_contact_try, "", "No repeat search"] call BCT_assertEqual;
	_sub setVariable ["bcombat_contact_next", nil];
	// A current protected position never prompts a new search for a firing spot.
	private _inCover = bcombat_fnc_close_cover_probe;
	bcombat_fnc_close_cover_probe = { [true, objNull, 1] };
	[[_sub,_enemy] call bcombat_fnc_contact_try, "", "Keep an already protected position"] call BCT_assertEqual;
	bcombat_fnc_close_cover_probe = _inCover;
	_sub setVariable ["bcombat_contact_next", nil];
	{
		private _alertDelta = ([100] call bcombat_fnc_contact_cost) - ([0] call bcombat_fnc_contact_cost);
		private _pressDelta = _x * bcombat_cover_press_alert;
		[_alertDelta + _pressDelta <= 0, "Readiness should not discourage a switch at this drive"] call BCT_assertTrue;
	} forEach [0.25,1];
	[[_ldr,_enemy,[],true] call bcombat_fnc_contact_valid, "Leader is excluded"] call BCT_assertFalse;
	{
		_sub disableAI _x;
		[call _can, "Respect mission lock " + _x] call BCT_assertFalse;
		_sub enableAI _x;
	} forEach ["AUTOCOMBAT","FIREWEAPON","COVER","PATH","MOVE"];
	{
		_sub setVariable [_x, time];
		[call _can, "Skip a recent reaction " + _x] call BCT_assertFalse;
		_sub setVariable [_x, nil];
	} forEach ["bcombat_last_hit","bcombat_suppression_time","bcombat_cover_retry"];
	_sub setVariable ["bcombat_suppression_level", 26];
	[call _can, "High suppression excludes proactive cover"] call BCT_assertFalse;
	_sub setVariable ["bcombat_suppression_level", 0];
	[[_sub,objNull] call bcombat_fnc_contact_try, "", "Noise alone is insufficient"] call BCT_assertEqual;
	[[_sub,_enemy,_slot vectorAdd [12,0,0]] call bcombat_fnc_contact_bounds, "Outside the moving slot"] call BCT_assertFalse;
	private _player = bcombat_fnc_is_player_led;
	bcombat_fnc_is_player_led = { true };
	[call _can, "Player-led groups keep their orders"] call BCT_assertFalse;
	bcombat_fnc_is_player_led = _player;
	_fixtureAge = 10;
	[[_sub,_enemy] call bcombat_fnc_contact_bounds, "Stale knowledge cannot justify movement"] call BCT_assertFalse;
	_fixtureAge = 1;
	_fixtureError = 25;
	[[_sub,_enemy] call bcombat_fnc_contact_bounds, "Uncertain knowledge cannot justify movement"] call BCT_assertFalse;
	_fixtureError = 1;
	private _ignore = bcombat_fnc_is_target_ignored;
	bcombat_fnc_is_target_ignored = { true };
	[[_sub,_enemy] call bcombat_fnc_contact_bounds, "Ignored targets supply no fix"] call BCT_assertFalse;
	bcombat_fnc_is_target_ignored = _ignore;
	[call _can, "All locks must be lifted for the control"] call BCT_assertTrue;
	[[0] call bcombat_fnc_contact_cost, 25, "Low readiness switch cost"] call BCT_assertEqual;
	[[100] call bcombat_fnc_contact_cost, 15, "High readiness switch cost"] call BCT_assertEqual;
	_sub setUnitCombatMode "BLUE";
	[call _can, "Hold fire excludes Fight cover"] call BCT_assertFalse;
	_sub setUnitCombatMode "YELLOW";
	// A former destination west of the slot offers no protection against this hit.
	// Model an intact owned leg while the engine still reports the formation step.
	// Exercise real scoring against the wall, registry cleanup and anchor inheritance.
	private _old = _slot vectorAdd [-5,0,0];
	private _intact = bcombat_fnc_owner_move_intact;
	{
		bcombat_fnc_owner_move_intact = { true };
		[[_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [[_old,objNull,0,createHashMap],_enemy,"contact",-1]] call bcombat_fnc_task_set, "Set up the voluntary leg"] call BCT_assertTrue;
		[_sub,_ldr,_old,[]] call bcombat_fnc_cover_claim_move;
		[_sub,_old] call bcombat_fnc_cover_issue_move;
		_sub setVariable ["bcombat_move_to_cover_checktime", -10];
		private _replacement = if (_x) then { [_sub,_enemy,true,true,-1,"hit"] call bcombat_fnc_evasive_cover } else {
			["", "move"] select ([_sub,_enemy] call bcombat_fnc_react_cover)
		};
		bcombat_fnc_owner_move_intact = _intact;
		[_replacement,"move",format ["Request or hit must replace the exposed leg %1",_sub getVariable ["bcombat_cover_decision",[]]]] call BCT_assertEqual;
		[[_sub,"trigger",""] call bcombat_fnc_cover_field,["request","hit"] select _x,"Higher priority task owns the replacement"] call BCT_assertEqual;
		[([_sub] call bcombat_fnc_cover_target) isNotEqualTo _old, "Abandon the exposed spot"] call BCT_assertTrue;
		[(([_sub] call bcombat_fnc_cover_hold) param [0,objNull]) == _ldr,"Preserve the original hand-back anchor"] call BCT_assertTrue;
		[_sub] call bcombat_fnc_task_clear;
	} forEach [true,false];
	bcombat_fnc_get_target_knowledge = _knowledge;
	doStop _sub;
};
[{ currentCommand _sub == "STOP" }, 2, 0.05] call BCT_waitUntil;
[[_sub,_enemy,[],true] call bcombat_fnc_contact_valid, "An explicit stop must win"] call BCT_assertFalse;
bcombat_allow_contact_cover = _savedContact;
#include "halt_cleanup.sqf"
