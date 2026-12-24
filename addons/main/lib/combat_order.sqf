// ----------------------------------------
// bCombat COMBAT Order Hand-back
// ----------------------------------------
// bCombat orders a squad into COMBAT when it comes under fire or hears shots close by (bcombat_fnc_danger,
// bcombat_fnc_react_safe_ambush). Arma raises an alarm of its own when a round passes close or hits and lets it lapse 9 to
// 15 s after the last one, or about half a minute after an enemy the squad saw is gone. bCombat's order used to stay for
// good, and in COMBAT Arma moves a squad one short trip at a time. So once Arma's alarm has lapsed and nothing has
// stirred the squad for a while, bCombat gives the behaviour back: to each soldier whose order is still the one bCombat
// gave, what he was ordered before. Only a squad on a MOVE waypoint gets it back. A squad without one, or holding,
// guarding or searching, gains no pace from it and keeps its caution.
//
// "combatBehaviour group" reads Arma's alarm (SAFE before any contact, COMBAT while it is up, AWARE once it lapses).
// "combatBehaviour unit" reads the order, and "behaviour unit" the stronger of the two. See docs/research/combat_alarm.md.
//
// The record lives on the group, public, so a new owner can finish it: [[[unit, order before], ...], raised to]. Its
// quiet clocks are local and start again on a new machine, and on the old one if the squad comes back (on_unit_local).

// Seconds Arma's alarm must have stayed down before the order goes back, so a brief lapse does not hand it back.
bcombat_combat_order_settle = 15;
// Seconds since the squad was last stirred: a round passed close to a member or hit him, whatever the range and whether or
// not the shot was heard (combat_order_last_stir), or bcombat_fnc_danger judged something close. Arma's alarm lapses 9 to
// 15 s after the last round of a shooter nobody saw, so this is what holds the order while he pauses. After a fight with a
// seen enemy the alarm takes longer than this to lapse and settle.
bcombat_combat_order_quiet = 45;

// A soldier still carries the order bCombat gave. A long stride borrows AWARE from that order for a moment.
bcombat_fnc_combat_order_ours = {
	params ["_entry", "_level", "_grp"];
	_entry params ["_unit"];
	alive _unit && { group _unit == _grp }
		&& { combatBehaviour _unit == _level || { _level == "COMBAT" && { !isNil { _unit getVariable "bcombat_stride" } } } }
};

// Just before bCombat raises the group's behaviour to _to. The first raise of an episode remembers each soldier's order,
// so a SAFE squad that heard shots (AWARE) and was then shot at (COMBAT) goes back to SAFE. Every call is also a stir.
bcombat_fnc_combat_order_note = {
	params ["_grp", "_to"];
	if (!local _grp) exitWith {};
	private _quiet = time - (_grp getVariable ["bcombat_combat_order_stir", -1e6]) >= bcombat_combat_order_quiet;
	_grp setVariable ["bcombat_combat_order_stir", time];
	private _rec = _grp getVariable ["bcombat_combat_order", []];
	// An episode is over once somebody else gave every soldier a new order. A raise to AWARE is never given back and an
	// AWARE order of the mission's looks just like it, so it counts for this episode only until the squad has been quiet.
	private _over = _rec isEqualTo []
		|| { ((_rec select 0) findIf { [_x, _rec select 1, _grp] call bcombat_fnc_combat_order_ours }) < 0 }
		|| { _quiet && { (_rec select 1) == "AWARE" } };
	// Soldiers who joined since the first raise came with an order of their own, which this one replaces.
	private _priors = if (_over) then { [] } else { +(_rec select 0) };
	private _known = _priors apply { _x select 0 };
	{
		// A long stride only borrows AWARE. The soldier's order is COMBAT.
		_priors pushBack [_x, [combatBehaviour _x, "COMBAT"] select (!isNil { _x getVariable "bcombat_stride" })];
	} forEach ((units _grp) select { alive _x && { !(_x in _known) } });
	private _new = [_priors, ["AWARE", "COMBAT"] select (_to == "COMBAT" || { !_over && { (_rec select 1) == "COMBAT" } })];
	// Nothing to give back: everybody was ordered this already.
	if (_priors findIf { (_x select 1) != (_new select 1) } < 0) exitWith {
		if (_rec isNotEqualTo []) then { _grp setVariable ["bcombat_combat_order", nil, true]; };
	};
	if (_new isNotEqualTo _rec) then { _grp setVariable ["bcombat_combat_order", _new, true]; };
};

// Something close went off, or a shot was heard close by (bcombat_fnc_danger), while the squad was already in COMBAT.
bcombat_fnc_combat_order_stir = {
	params ["_grp"];
	if (local _grp) then { _grp setVariable ["bcombat_combat_order_stir", time]; };
};

// When the squad was last stirred. bcombat_fnc_danger does not hear of most rounds from beyond bcombat_danger_distance,
// nor of the lighter near misses inside it, so the pass reads what the soldiers themselves noted: the last round that
// passed close and the last hit. That costs nothing per round. A member on another machine keeps these times there and
// does not count. A machine new to the squad has no stir yet, so its quiet starts now.
bcombat_fnc_combat_order_last_stir = {
	params ["_grp"];
	private _stir = _grp getVariable ["bcombat_combat_order_stir", time];
	{
		_stir = _stir max (_x getVariable ["bcombat_suppression_time", -1e6]) max (_x getVariable ["bcombat_last_hit", -1e6]);
	} forEach ((units _grp) select { local _x });
	_grp setVariable ["bcombat_combat_order_stir", _stir];
	_stir
};

// Why the order cannot go back yet, or "" when it can. A record that no longer applies is dropped here.
bcombat_fnc_combat_order_wait = {
	params ["_grp", "_rec"];
	_rec params ["_priors", "_level"];
	private _leader = leader _grp;
	private _drop = switch (true) do {
		case (_level != "COMBAT"): { "" };
		case ((_priors findIf { [_x, _level, _grp] call bcombat_fnc_combat_order_ours }) < 0): { "order replaced" };
		case (isPlayer _leader): { "player leads" };
		// A current waypoint that sets COMBAT says the mission wants it now, whoever gave it first.
		case (currentWaypoint _grp < count waypoints _grp && { (waypointBehaviour [_grp, currentWaypoint _grp]) == "COMBAT" }): { "mission waypoint" };
		default { "" };
	};
	if (_drop != "") exitWith {
		_grp setVariable ["bcombat_combat_order", nil, true];
		_grp setVariable ["bcombat_combat_order_down", nil];
		[{ format ["combat order dropped group=%1 reason=%2", _grp, _drop] }, 50] call bcombat_fnc_debug;
		"dropped"
	};
	if (_level != "COMBAT") exitWith { "not raised to combat" };
	if (combatBehaviour _grp == "COMBAT") exitWith { _grp setVariable ["bcombat_combat_order_down", nil]; "alarm" };
	// [since, last pass that saw it down]. Two passes missed in a row (bCombat switched off, a leader it may not act on)
	// start it again. Passes are counted, not timed: how long one takes grows with the soldiers and scripts of the mission.
	private _down = _grp getVariable ["bcombat_combat_order_down", []];
	if (_down isEqualTo [] || { bcombat_maintenance_pass - (_down select 1) > 2 }) then { _down = [time, 0]; };
	_down set [1, bcombat_maintenance_pass];
	_grp setVariable ["bcombat_combat_order_down", _down];
	private _stir = [_grp] call bcombat_fnc_combat_order_last_stir;
	switch (true) do {
		case (time - (_down select 0) < bcombat_combat_order_settle): { "alarm settling" };
		case (time - _stir < bcombat_combat_order_quiet): { "fire" };
		case (!([_leader] call bcombat_fnc_can_escalate)): { "behaviour locked" };
		// Only a squad with somewhere to go gains anything. One that holds a place keeps its caution.
		case ((([_grp] call bcombat_fnc_group_get_waypoint) select 2) != "MOVE"): { "no route" };
		// A soldier bCombat is acting on (a task, a cover or scout hold, a suppressive burst) needs his COMBAT features
		// until it lets him go. One who lies unconscious, or is captive, may keep a hold for as long as that lasts. He is not
		// acting, so he does not count.
		case ((units _grp) findIf { [_x] call bcombat_fnc_is_ai_unit && { !([_x, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act)
			|| { !([_x, bcombat_owner_prio_background, "fire"] call bcombat_fnc_owner_may_act) } } } >= 0): { "busy" };
		default { "" };
	}
};

// Once per maintenance pass for a local AI-led group with a record.
bcombat_fnc_combat_order_return = {
	if (canSuspend) exitWith { [bcombat_fnc_combat_order_return, _this] call CBA_fnc_directCall };
	params ["_grp"];
	if (!bcombat_allow_combat_handback || { isNull _grp } || { !local _grp }) exitWith { false };
	private _rec = _grp getVariable "bcombat_combat_order";
	if (isNil "_rec") exitWith { false };
	private _why = [_grp, _rec] call bcombat_fnc_combat_order_wait;
	if (_why != "") exitWith { false };

	_rec params ["_priors", "_level"];
	private _living = (units _grp) select { alive _x };
	private _ours = _priors select { [_x, _level, _grp] call bcombat_fnc_combat_order_ours && { local (_x select 0) } };
	private _orders = _ours apply { _x select 1 };
	// One order for the whole squad when everybody had the same and still has ours. A soldier who joined after the last
	// raise brought an order of his own and keeps it.
	if (count _ours == count _living && { count (_orders arrayIntersect _orders) == 1 }) then {
		_grp setBehaviour (_orders select 0);
	} else {
		{ (_x select 0) setCombatBehaviour (_x select 1) } forEach _ours;
	};
	_grp setVariable ["bcombat_combat_order", nil, true];
	_grp setVariable ["bcombat_combat_order_down", nil];
	[{ format ["combat order returned group=%1 to=%2 soldiers=%3 of %4", _grp, _orders arrayIntersect _orders, count _ours, count _living] }, 50] call bcombat_fnc_debug;
	true
};
