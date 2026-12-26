// A low wall and four independent pairs facing the same harmless rifleman.
// Q1 one real ATTACK without the pulse, Q2 keep the original spot for
// thirty seconds, Q3 a private Move under ATTACK, Q4 squad sight and
// the ordinary pause, Q5 the waypoint. Q6 checks the other vetoes.
// Q7 a pending STOP as a follow target. Q8 the last attack check.
private _saved = [bcombat_dev_cover, bcombat_halt_combat, bcombat_halt_keep, bcombat_allow_halt_cover,
	bcombat_allow_grenades, bcombat_cover_mode, bcombat_allowed_sides];
bcombat_dev_cover = true;
bcombat_halt_combat = true;
bcombat_halt_keep = false;
bcombat_allow_halt_cover = false;
bcombat_allow_grenades = false;
bcombat_cover_mode = 1;
bcombat_allowed_sides = [west];
private _post = [6600,7770,0];
private _foe = [east, _post vectorAdd [0,80,0]] call BCT_spawnUnit;
_foe allowDamage false;
_foe disableAI "MOVE";
_foe disableAI "FIREWEAPON";
_foe setUnitPos "UP";
private _objects = [_foe, group _foe];
private _men = [];
private _disarm = {
	private _man = _this;
	{ _man removeMagazines _x; } forEach (magazines _man select {
		_x isKindOf ["SmokeShell", configFile >> "CfgMagazines"] || { _x isKindOf ["HandGrenade", configFile >> "CfgMagazines"] }
	});
};
_foe call _disarm;
{
	private _p = _post vectorAdd [_x,0,0];
	private _grp = createGroup [west,true];
	private _l = _grp createUnit ["B_Soldier_F",_p vectorAdd [-5,0,0],[],0,"NONE"];
	private _u = _grp createUnit ["B_Soldier_F",_p,[],0,"NONE"];
	_grp selectLeader _l;
	_grp enableAttack false;
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	{
		_x call _disarm;
		_x allowDamage false;
		_x allowFleeing 0;
		_x setDir 0;
		_x setUnitPos "UP";
		_x disableAI "PATH";
		_x setVariable ["bcombat_halt_next",time + 300];
	} forEach [_l,_u];
	_men pushBack _u;
	_objects append [_grp,_l,_u];
} forEach [-15,-5,5,15];
_men params ["_off","_stay","_order","_view"];
{
	[_x,8] call BCT_waitUnitInit;
	[leader _x,8] call BCT_waitUnitInit;
	group _x reveal [_foe,4];
	[group _x] call bcombat_fnc_group_halt_state;
} forEach _men;
private _seen = [{ _men findIf { ((_x targetKnowledge _foe) select 2) <= 0 } < 0 },8] call BCT_waitUntil;
[_seen,"Q1 each follower saw the rifleman"] call BCT_assertTrue;
private _block = createVehicle ["Land_VR_Block_05_F",_post vectorAdd [0,73,0],[],0,"CAN_COLLIDE"];
_objects pushBack _block;
_foe setPosATL (_post vectorAdd [0,86,0]);
private _hidden = time;
{
	private _wall = createVehicle ["Land_BagFence_Long_F",getPosATL _x vectorAdd [0,1.5,0],[],0,"CAN_COLLIDE"];
	_wall setDir 0;
	_objects pushBack _wall;
} forEach _men;
private _quiet = [{
	time - _hidden > 10.1 && { _men findIf {
		!(([group _x] call bcombat_fnc_group_halt_state) select 0) || { !([_x] call bcombat_fnc_halt_quiet) }
	} < 0 }
},17] call BCT_waitUntil;
[_quiet,"Q1 each squad loses the view for ten seconds"] call BCT_assertTrue;
private _start = {
	params ["_u"];
	private _p = getPosATL _u;
	private _g = group _u;
	private _epoch = ([_g] call bcombat_fnc_group_halt_state) select 1;
	isNil {
		_g setCombatMode "RED";
		_u setUnitCombatMode "RED";
		_u enableAI "PATH";
		_u setUnitPos "AUTO";
		[_u,_p,"halt",_epoch] call bcombat_fnc_cover_begin;
		[_u,leader _u,_p,[]] call bcombat_fnc_cover_claim_move;
		[_u] call bcombat_fnc_cover_end_move;
		[_u,_p,"STOP"] call bcombat_fnc_owner_move_order;
		[_u,leader _u,_foe,"doStop",(_u targetKnowledge _foe) select 6] call bcombat_fnc_cover_start_hold;
	};
	if (_u == _stay) then {
		isNil {
			bcombat_halt_keep = true;
			private _duty = [_g,leader _u,currentWaypoint _g,count waypoints _g,_g call bcombat_fnc_group_get_waypoint];
			_g setCombatMode "BLUE";
			[[_u,[_u] call bcombat_fnc_cover_hold,_duty,_epoch] call bcombat_fnc_halt_may_keep,
				"Q6 hold fire vetoes the pulse"] call BCT_assertFalse;
			_g setCombatMode "RED";
			_u setUnitCombatMode "RED";
			bcombat_halt_keep = false;
		};
	};
	_g enableAttack true;
	_u doFire _foe;
	_p
};
private _pulses = { count ([_this,"pulsed"] call BCT_ownerEntries) };
private _trace = {
	_men apply { [currentCommand _x,unitCombatMode _x,[_x] call bcombat_fnc_cover_at_hold,_x call _pulses,
		[_x] call bcombat_fnc_halt_quiet,[_x] call BCT_ownerLastEntry] }
};
bcombat_allow_halt_cover = true;
private _origin = [_off] call _start;
private _attacked = [{ [_off] call bcombat_fnc_in_engine_attack },15,0.05] call BCT_waitUntil;
[_attacked,format ["Q1 genuine native attack %1",call _trace]] call BCT_assertTrue;
private _left = [{ _off distance2D _origin > 3 && { ([_off] call bcombat_fnc_cover_hold) isEqualTo [] } },30] call BCT_waitUntil;
[_left && { _off call _pulses == 0 } && { ([_off,"ended"] call BCT_ownerLastEntry) param [5,""] == "left halt cover" },
	format ["Q1 off leaves and ends the hold %1 %2", _off distance2D _origin, [_off] call BCT_ownerEntries]] call BCT_assertTrue;
diag_log text format ["[BCOMBAT_TEST] INFO quiet off %1 m %2",_off distance2D _origin,call _trace];
// Q7. A third man must skip this anchor. Give the leader the
// same pending claim without issuing another command to the squad.
private _mate = objNull;
isNil {
	private _lead = leader _off;
	_mate = (group _off) createUnit ["B_Soldier_F",_post vectorAdd [-24,-4,0],[],0,"CAN_COLLIDE"];
	_objects pushBack _mate;
	_mate call _disarm;
	_mate disableAI "PATH";
	_mate disableAI "FIREWEAPON";
	_mate setVariable ["bcombat_halt_next",time + 300];
	[[_off] call bcombat_fnc_cover_owns_stop && { [_off] call bcombat_fnc_in_engine_attack },
		"Q7 the departed anchor has a buried STOP"] call BCT_assertTrue;
	[[_mate,_off] call bcombat_fnc_cover_handback_target,_lead,"Q7 skip the departed anchor"] call BCT_assertEqual;
	private _at = getPosATL _lead;
	[_lead,_at,"halt",0] call bcombat_fnc_cover_begin;
	[[_mate] call bcombat_fnc_cover_handback_target,_lead,"Q7 the walking leader stays a target"] call BCT_assertEqual;
	[_lead,_lead,_at,[]] call bcombat_fnc_cover_claim_move;
	[_lead] call bcombat_fnc_cover_end_move;
	[_lead,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
	[_lead,[_lead] call bcombat_fnc_cover_hold] call bcombat_fnc_cover_leave_halt;
	[[_mate] call bcombat_fnc_cover_handback_target,objNull,"Q7 no follow onto a pending leader"] call BCT_assertEqual;
	[[_lead] call bcombat_fnc_cover_handback_target,_lead,"Q7 a leader returns to himself"] call BCT_assertEqual;
	[_lead,"move"] call bcombat_fnc_owner_release;
};
// The buried STOP is still ours until it can be handed back. End the
// attack and leave this pair on hold fire for the rest of the case.
(group _off) enableAttack false;
(group _off) setCombatMode "BLUE";
_off setUnitCombatMode "BLUE";
private _free = [{ !([_off,"move"] call bcombat_fnc_owner_holds) && { currentCommand _off != "STOP" } },8] call BCT_waitUntil;
[_free,format ["Q1 hand-back clears the STOP %1",[_off] call BCT_ownerEntries]] call BCT_assertTrue;

// Q2 and Q3. Catch the attack before the watcher can expose what it hides.
private _at = [_stay] call _start;
private _original = [_stay] call bcombat_fnc_cover_hold;
private _goal = ([_order] call _start) vectorAdd [0,-19,0];
private _both = [{ [_stay] call bcombat_fnc_in_engine_attack && { [_order] call bcombat_fnc_in_engine_attack } },12,0.02] call BCT_waitUntil;
[_both,format ["Q2 real attacks against cover %1",call _trace]] call BCT_assertTrue;
private _since = time;
isNil {
	_order doMove _goal;
	[[_order] call bcombat_fnc_in_engine_attack,"Q3 the Move is hidden under ATTACK"] call BCT_assertTrue;
	bcombat_halt_keep = true;
	private _g = group _stay;
	private _duty = [_g,leader _stay,currentWaypoint _g,count waypoints _g,_g call bcombat_fnc_group_get_waypoint];
	private _may = { [_stay,_original,_duty,[_stay] call bcombat_fnc_cover_halt_epoch] call bcombat_fnc_halt_may_keep };
	if (count _original >= 9) then {
		[call _may,format ["Q6 free before vetoes %1",call _trace]] call BCT_assertTrue;
		private _led = bcombat_fnc_is_player_led;
		bcombat_fnc_is_player_led = { true };
		[call _may,"Q6 player Engage stands"] call BCT_assertFalse;
		bcombat_fnc_is_player_led = _led;
		_stay disableAI "TARGET";
		[call _may,"Q6 targeting lock stands"] call BCT_assertFalse;
		_stay enableAI "TARGET";
		bcombat_dev_cover = false;
		[call _may,"Q6 dev switch off"] call BCT_assertFalse;
		bcombat_dev_cover = true;
		private _cap = _original select 4;
		_original set [4,time];
		[call _may,"Q6 never past the cap"] call BCT_assertFalse;
		_original set [4,_cap];
	};
};
private _released = [{ !([_order,"move"] call bcombat_fnc_owner_holds) },6] call BCT_waitUntil;
[_released,format ["Q3 the hidden Move wins %1",[_order] call BCT_ownerEntries]] call BCT_assertTrue;
private _arrived = [{ _order distance2D _goal < 4 },19] call BCT_waitUntil;
private _distance = _order distance2D _goal;
[_arrived,format ["Q3 he obeys the Move %1 %2",_order distance2D _goal,call _trace]] call BCT_assertTrue;
[{ time - _since >= 30 },32] call BCT_waitUntil;
private _n = _stay call _pulses;
[_n > 0 && { ([_stay] call bcombat_fnc_cover_hold) isEqualRef _original } && { _stay distance2D _at <= 3 }
	&& { unitCombatMode _stay == "RED" } && { combatMode group _stay == "RED" },
	format ["Q2 same spot and mode after 30 s %1 %2",call _trace,[_stay] call BCT_ownerEntries]] call BCT_assertTrue;
diag_log text format ["[BCOMBAT_TEST] INFO quiet keep after %1 s %2 m pulses %3 private Move %4 m",time - _since,_stay distance2D _at,_n,_distance];

private _lead = leader _stay;
_lead enableAI "PATH";
private _when = time;
private _wp = (group _stay) addWaypoint [_post vectorAdd [0,-30,0],0];
_wp setWaypointType "MOVE";
(group _stay) setCurrentWaypoint _wp;
private _ended = [{ ([_stay] call bcombat_fnc_cover_hold) isEqualTo [] },8] call BCT_waitUntil;
private _delay = time - _when;
private _gone = [{ _lead distance2D _at > 9 && { _stay distance2D _at > 2 } },10 - _delay] call BCT_waitUntil;
[_ended && { _stay call _pulses == _n },"Q5 no pulse after a waypoint"] call BCT_assertTrue;
[_gone,format ["Q5 the waypoint ends the hold %1",call _trace]] call BCT_assertTrue;
diag_log text format ["[BCOMBAT_TEST] INFO quiet waypoint release %1 s moving %2 s %3",_delay,time - _when,call _trace];

// Q4. Only the leader gets a new view. A different follower's next ATTACK
// may still receive the single ordinary pause.
private _screen = createVehicle ["Land_CncWall4_F",getPosATL _view vectorAdd [0,2.5,0],[],0,"CAN_COLLIDE"];
_screen setDir 0;
_objects pushBack _screen;
deleteVehicle _block;
_foe setPosATL (_post vectorAdd [0,78,0]);
private _leader = leader _view;
_leader doWatch _foe;
private _sight = [{ [_leader,_foe,false] call bcombat_fnc_blind_sighted && { !([_view] call bcombat_fnc_halt_quiet) } },10] call BCT_waitUntil;
[_sight,"Q4 a squad mate sees him"] call BCT_assertTrue;
[([_view,"VIEW",_foe] checkVisibility [eyePos _view,eyePos _foe]) <= bcombat_visibility_threshold,
	"Q4 the holder himself is blind"] call BCT_assertTrue;
// A brief view can end before the focus observer has saved its stamp.
// The personal sight date must still protect the attack.
isNil {
	private _shut = createVehicle ["Land_CncWall4_F",getPosATL _leader vectorAdd [0,1,0],[],0,"CAN_COLLIDE"];
	_shut setDir 0;
	_leader setVariable ["bcombat_last_sight",nil];
	_leader setVariable ["bcombat_position_sight",nil];
	[([_leader,"VIEW",_foe] checkVisibility [eyePos _leader,eyePos _foe]) <= bcombat_visibility_threshold,
		"Q4 his mate just lost the line"] call BCT_assertTrue;
	[[_view] call bcombat_fnc_halt_quiet,"Q4 losing the line does not erase the recent sight"] call BCT_assertFalse;
	deleteVehicle _shut;
};
[_view] call _start;
private _next = [{ [_view] call bcombat_fnc_in_engine_attack },12,0.05] call BCT_waitUntil;
[_next,"Q4 attack while in sight"] call BCT_assertTrue;
private _sample = time;
[{ time - _sample > 5 },7] call BCT_waitUntil;
[_view call _pulses == 0 && { count ([_view,"paused"] call BCT_ownerEntries) <= 1 },
	format ["Q4 ordinary pause only %1",[_view] call BCT_ownerEntries]] call BCT_assertTrue;

// Q8. Capture the callback scheduled by one spent check without
// replacing the scheduler. The positive control uses the very same hold.
isNil {
	bcombat_halt_keep = false;
	private _p = getPosATL _mate;
	[_mate,_p,"halt",0] call bcombat_fnc_cover_begin;
	[_mate,leader _mate,_p,[]] call bcombat_fnc_cover_claim_move;
	[_mate] call bcombat_fnc_cover_end_move;
	[_mate,_p,"STOP"] call bcombat_fnc_owner_move_order;
	[_mate,time+5,time+20,5,_foe] call bcombat_fnc_cover_hold_begin;
	private _h = [_mate] call bcombat_fnc_cover_hold;
	private _check = bcombat_fnc_cover_attack_check;
	bcombat_fnc_cover_attack_check = { (_this select 0) setVariable ["BCT_liveWatch",true]; };
	[_mate,_h,_p,[],-1,-1,objNull,true] call _check;
	_mate allowDamage true;
	_mate setDamage 1;
	[!alive _mate && { local _mate && { ([_mate] call bcombat_fnc_cover_hold) isEqualRef _h } },
		"Q8 the dead soldier still has the same record"] call BCT_assertTrue;
	bcombat_fnc_cover_attack_check = { (_this select 0) setVariable ["BCT_deadWatch",true]; };
	[_mate,_h,_p,[],-1,-1,objNull,true] call _check;
	bcombat_fnc_cover_attack_check = _check;
};
private _live = [{ _mate getVariable ["BCT_liveWatch",false] },2] call BCT_waitUntil;
[_live,"Q8 the living holder gets another check"] call BCT_assertTrue;
[_mate getVariable ["BCT_deadWatch",false],"Q8 no check scheduled after death"] call BCT_assertFalse;
[_objects] call BCT_cleanup;
bcombat_allowed_sides = _saved select 6;
bcombat_cover_mode = _saved select 5;
bcombat_allow_grenades = _saved select 4;
bcombat_allow_halt_cover = _saved select 3;
bcombat_halt_keep = _saved select 2;
bcombat_halt_combat = _saved select 1;
bcombat_dev_cover = _saved select 0;
