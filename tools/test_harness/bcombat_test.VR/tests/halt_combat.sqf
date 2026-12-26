// Four men at a low wall. One sighting, then a screen at the enemy's end.
// C1 both switches, knowledge and orders. C2 the same four holds over
// the leader and member caps. C3 a round, quiet, mission stance and
// hold fire. C4 an order for the squad to leave. C5 an unfinished
// march at admission and release. C6 a hidden weak request.
private _save = [bcombat_dev_cover, bcombat_halt_combat, bcombat_halt_hold_max, bcombat_halt_threat_memory,
	bcombat_allow_player_group_halt_cover, bcombat_allow_grenades, bcombat_halt_threat_fresh];
bcombat_allow_halt_cover = false;
bcombat_allow_grenades = false;
bcombat_allow_player_group_halt_cover = false;
// One tenth the threat ages and hold caps. The quiet window runs at its full ten seconds.
bcombat_halt_hold_max = [30,12];
bcombat_halt_threat_memory = 6;
bcombat_halt_threat_fresh = 3;
private _ground = [7850,6875,0];
private _squad = createGroup [west,true];
private _men = [];
private _sites = [0,3,-3,6] apply { _ground vectorAdd [_x,0,0] };
{
	private _man = _squad createUnit ["B_Soldier_F",_x,[],0,"NONE"];
	_men pushBack _man;
	_man allowDamage false;
	_man allowFleeing 0;
	_man setDir 0;
	_man disableAI "PATH";
	_man disableAI "SUPPRESSION";
	_man setUnitPos "UP";
} forEach _sites;
private _lead = _men select 0;
_squad selectLeader _lead;
_squad enableAttack false;
_squad setBehaviour "COMBAT";
_squad setCombatMode "BLUE";
_squad setFormation "LINE";
_squad setFormDir 0;
private _foe = [east,_ground vectorAdd [0,200,0]] call BCT_spawnUnit;
_foe disableAI "ALL";
_foe allowDamage false;
removeAllWeapons _foe;
private _objects = [_foe, group _foe, _squad] + _men;
{ [_x,8] call BCT_waitUnitInit; } forEach (_men + [_foe]);
{ _x reveal [_foe,4]; } forEach _men;
private _seen = [{
	(_men findIf { !(([_x,_foe] call bcombat_fnc_get_threat_anchor) select 0) || { ((_x targetKnowledge _foe) select 2) <= 0 } }) < 0
}, 8, 0.1] call BCT_waitUntil;
[_seen,"C1 everyone saw the enemy 200 m away"] call BCT_assertTrue;
private _screen = createVehicle ["Land_VR_Block_05_F",_ground vectorAdd [0,185,0],[],0,"CAN_COLLIDE"];
_objects pushBack _screen;
// Movement forces a new visibility test past 50 m.
_foe setPosATL (_ground vectorAdd [0,206,0]);
{
	private _piece = createVehicle ["Land_BagFence_Long_F",_ground vectorAdd [_x,1.5,0],[],0,"CAN_COLLIDE"];
	_piece setDir 0;
	_objects pushBack _piece;
} forEach [-6,-3,0,3,6];
{ _x setUnitPos "DOWN"; } forEach _men;
private _hiddenAt = time;
[(_men findIf { ([_x,"VIEW",_foe] checkVisibility [eyePos _x,eyePos _foe]) > bcombat_visibility_threshold }) < 0,
	"C1 the distant screen hides the enemy"] call BCT_assertTrue;
private _ready = [{
	([_squad] call bcombat_fnc_group_halt_state) select 0 && { time - _hiddenAt > 4 }
		&& { _men findIf { stance _x != "PRONE" || { vectorMagnitude velocity _x >= 0.5 } } < 0 }
}, 14, 0.1] call BCT_waitUntil;
[_ready,"C1 the squad settles prone"] call BCT_assertTrue;
private _held = {
	([_this] call bcombat_fnc_cover_halt_epoch) >= 0 && { [_this] call bcombat_fnc_cover_owns_stop }
		&& { [_this] call bcombat_fnc_cover_at_hold }
};
private _describe = {
	_men apply { [currentCommand _x,stance _x,unitPos _x,(_x getVariable ["bcombat_stance",""]),_x call _held,
		_x distance2D (_sites select (_men find _x)), (_x targetKnowledge _foe) select [0,4], [_x] call BCT_ownerLastEntry] }
};
private _here = [];
isNil {
	_squad setCombatMode "YELLOW";
	{
		_x setUnitCombatMode "YELLOW";
		_x setUnitPos "AUTO";
		_x enableAI "SUPPRESSION";
		_x enableAI "PATH";
		_x setPosATL (_sites select _forEachIndex);
		private _point = ([_x,_foe] call bcombat_fnc_get_threat_anchor) select 1;
		private _area = [_x,"hold"] call bcombat_fnc_leash_area;
		private _probe = [_x,_point,_foe] call bcombat_fnc_unit_in_cover;
		_here pushBack [(_probe select 3),_x distance2D (_area select 0),_area select 1];
		[_probe select 0, "C1 close hard cover"] call BCT_assertTrue;
	} forEach _men;
	diag_log text format ["[BCOMBAT_TEST] INFO quiet wall [hit, slot gap, radius] %1",_here];
	bcombat_allow_halt_cover = true;
	private _sub = _men select 1;
	private _raw = +(_sub targetKnowledge _foe);
	_raw set [3,-1];
	// The dates are relative to an explicit read time. Never move the soldier's own sight clock.
	_raw set [2,-1];
	private _try = {
		private _s = createHashMapFromArray [["raw",_raw],["report",true],["options",[]]];
		[_sub,_foe,false,_s] call bcombat_fnc_halt_try;
		"haltHere" in _s
	};
	bcombat_dev_cover = false;
	bcombat_halt_combat = true;
	[call _try,"C1 Dev off leaves the screened man alone"] call BCT_assertFalse;
	bcombat_dev_cover = true;
	bcombat_halt_combat = false;
	[call _try,"C1 combat cover off leaves him alone"] call BCT_assertFalse;
	bcombat_halt_combat = true;
	// Hold the command and halt epoch fixed. The leader can be
	// stationary between orders even on an unfinished march.
	private _read = bcombat_fnc_group_get_waypoint;
	private _canStay = { [_this,[_this] call bcombat_fnc_order_snapshot,true] call bcombat_fnc_cover_stay_free };
	[_lead call _canStay,"C5 a free leader may hold here"] call BCT_assertTrue;
	{
		private _march = [_ground vectorAdd [0,-80,0],0,_x,false];
		bcombat_fnc_group_get_waypoint = { _march };
		[_lead call _canStay,"C5 no Halt in place interrupts " + _x] call BCT_assertFalse;
		[_sub call _canStay,"C5 follower still admitted on " + _x] call BCT_assertTrue;
	} forEach ["MOVE","SAD","DESTROY"];
	bcombat_fnc_group_get_waypoint = _read;
	private _player = bcombat_fnc_is_player_led;
	bcombat_fnc_is_player_led = { true };
	[call _try,"C1 a player's follower requires permission"] call BCT_assertFalse;
	bcombat_fnc_is_player_led = _player;
	[call _try,"C1 the place gives him a hold option"] call BCT_assertTrue;
	_raw set [2,10];
	private _old = [_sub,_foe,_raw,100] call bcombat_fnc_halt_knowledge;
	[_old select 1,90,"C1 the date stays old"] call BCT_assertEqual;
	[([_sub,_old,true] call bcombat_fnc_anchor_from_knowledge) select 0,"C1 the direction lasts"] call BCT_assertTrue;
	[([_sub,_old] call bcombat_fnc_anchor_from_knowledge) select 0,"C1 no such exception for fire"] call BCT_assertFalse;
	private _none = +_raw;
	_none set [0,false];
	_none set [1,false];
	_none set [6,[0,0,0]];
	private _mate = [_sub,_foe,_none,time] call bcombat_fnc_halt_knowledge;
	[_mate select 3,(_lead targetKnowledge _foe) select 6,"C1 an absent estimate uses a squad place"] call BCT_assertEqual;
	// C1m. Nobody offers a usable estimate. Give only the ordinary memory
	// reader the squad's old sighting, with the other sources isolated.
	private _eyes = bcombat_fnc_squad_eyes;
	private _body = bcombat_dev_body;
	private _memory = bcombat_halt_memory;
	private _savedRaw = +_raw;
	bcombat_fnc_squad_eyes = { [_this select 0] };
	bcombat_dev_body = true;
	_raw set [5,1000];
	[_lead,_foe,+(_raw select 6),time - 45,east] call bcombat_fnc_memory_note;
	bcombat_halt_memory = false;
	[call _try,"C1m the failed estimate alone cannot admit a hold"] call BCT_assertFalse;
	bcombat_halt_memory = true;
	[call _try,"C1m memory supplies shelter against the old bearing"] call BCT_assertTrue;
	[([_sub] call bcombat_fnc_memory_known) select 0 select 3,[],"C1m other readers still get only a bearing"] call BCT_assertEqual;
	[([_sub,[_sub,_foe,_raw,time] call bcombat_fnc_halt_knowledge,true] call bcombat_fnc_anchor_from_knowledge) select 0,
		"C1m renewal gains no estimate"] call BCT_assertFalse;
	bcombat_dev_body = false;
	[call _try,"C1m no memory without Body"] call BCT_assertFalse;
	_squad setVariable ["bcombat_memory",nil];
	_lead setVariable ["bcombat_memory",nil];
	_raw = _savedRaw;
	bcombat_halt_memory = _memory;
	bcombat_dev_body = _body;
	bcombat_fnc_squad_eyes = _eyes;
	_raw set [7,true];
	[call _try,"C1 an ignored target gives no direction"] call BCT_assertFalse;
	// One direct call exercises the dispatch that rechecks the date. Give
	// the others the ordinary maintenance comparison, including one with
	// no nearest enemy of his own.
	[[_sub,_foe] call bcombat_fnc_halt_try,"halt","C1 the direct commit accepts a screened soldier"] call BCT_assertEqual;
	[_lead,_foe] call bcombat_fnc_try_combat_actions;
	[_men select 2,objNull] call bcombat_fnc_try_combat_actions;
	[_men select 3,_foe] call bcombat_fnc_try_combat_actions;
};
private _since = time;
[(_men findIf { !(_x call _held) }) < 0,"C2 the first maintenance comparison holds all four"] call BCT_assertTrue;
private _holds = _men apply { [_x] call bcombat_fnc_cover_hold };
private _same = {
	_men findIf { !(_x call _held) || { !(([_x] call bcombat_fnc_cover_hold) isEqualRef (_holds select (_men find _x))) }
		|| { stance _x != "CROUCH" } || { _x distance2D (_sites select (_men find _x)) > 0.5 } } < 0
};
diag_log text format ["[BCOMBAT_TEST] INFO quiet start %1",call _describe];
{
	[{ time - _since >= _x }, _x + 8, 0.2] call BCT_waitUntil;
	diag_log text format ["[BCOMBAT_TEST] INFO quiet wall %1 s %2",time - _since,call _describe];
	[call _same,format ["C2 four original holds, kneeling at %1 s",_x]] call BCT_assertTrue;
} forEach [12,36];
private _offsets = _men apply { ((getPosATL _x) select 0) - (_ground select 0) };
diag_log text format ["[BCOMBAT_TEST] INFO quiet wall offsets %1, span %2",_offsets,selectMax _offsets - selectMin _offsets];
[(_men findIf { time - ((_x targetKnowledge _foe) select 2) <= 30 }) < 0,"C2 no recent sight at renewal"] call BCT_assertTrue;
isNil {
	private _h = [_lead] call bcombat_fnc_cover_hold;
	if (count _h >= 9) then {
		bcombat_halt_combat = false;
		[[_lead,_h,_lead] call bcombat_fnc_cover_exit_reason,"threat lost","C2 off retains the old age exit"] call BCT_assertEqual;
		bcombat_halt_combat = true;
		[[_lead,_h,_lead] call bcombat_fnc_cover_exit_reason,"","C2 age alone no longer ends this hold"] call BCT_assertEqual;
		private _read = bcombat_fnc_group_get_waypoint;
		{
			private _march = [_ground vectorAdd [0,-80,0],0,_x,false];
			bcombat_fnc_group_get_waypoint = { _march };
			[[_lead,_h,_lead] call bcombat_fnc_cover_exit_reason,"threat lost","C5 release the march on " + _x] call BCT_assertEqual;
			[[_men select 1,_holds select 1,_lead] call bcombat_fnc_cover_exit_reason,"","C5 follower keeps his quiet hold"] call BCT_assertEqual;
		} forEach ["MOVE","SAD","DESTROY"];
		bcombat_fnc_group_get_waypoint = _read;
		[[_lead,(getPosASL _lead) vectorAdd [0,-150,1.5]] call bcombat_fnc_halt_stance,"","C2 no kneel facing open ground"] call BCT_assertEqual;
	};
};
private _man = _men select 1;
// Strong DOWN over a weak kneel. Then the strong order matches
// the last kneel, but refuses the next request to lie down.
isNil {
	// Put the two quiet soldiers through suppression's real hand-off.
	// The last idle refresh can still own their stance at this tick.
	private _drop = _men select 2;
	[_drop] call bcombat_fnc_suppression_end;
	private _cover = ([_drop] call bcombat_fnc_owner_record) get "cover";
	[_cover getOrDefault ["haltPose",""],"Middle","C6 Halt owns the kneel"] call BCT_assertEqual;
	_drop setUnitPos "DOWN";
	[_drop,_cover] call bcombat_fnc_cover_drop_stance;
	[toUpperANSI unitPos _drop,"DOWN","C6 the mission keeps its stance"] call BCT_assertEqual;
	_drop setUnitPos "AUTO";
	[toUpperANSI unitPos _drop,"AUTO","C6 the old kneel must not return"] call BCT_assertEqual;
	[_drop] call bcombat_fnc_cover_review_stance;

	private _u = _men select 3;
	[_u] call bcombat_fnc_suppression_end;
	private _last = _u getVariable ["bcombat_suppression_time",-1e6];
	_u setUnitPos "MIDDLE";
	_u setVariable ["bcombat_suppression_time",time];
	[[_u,0,0,0,true] call bcombat_fnc_stance_set,"Down","C6 the next weak request differs"] call BCT_assertEqual;
	[[_u] call bcombat_fnc_cover_review_stance,"C6 a refused request owns nothing"] call BCT_assertFalse;
	[[_u,"haltPose",""] call bcombat_fnc_cover_field,"","C6 forget the old pose"] call BCT_assertEqual;
	[_u getVariable ["bcombat_stance",""],"","C6 no tag for a rejected stance"] call BCT_assertEqual;
	[toUpperANSI unitPos _u,"MIDDLE","C6 the matching strong order stands"] call BCT_assertEqual;
	_u setUnitPos "AUTO";
	[toUpperANSI unitPos _u,"AUTO","C6 no refused prone request under the order"] call BCT_assertEqual;
	_u setVariable ["bcombat_suppression_time",_last];
	[_u] call bcombat_fnc_cover_review_stance;
};
private _shot = time;
{ [_man,_foe,getPosATL _man,_x] call bcombat_fnc_bullet_incoming; } forEach [1.5,1,0.5];
private _down = [{ stance _man == "PRONE" }, 4, 0.1] call BCT_waitUntil;
[_down && { _man call _held },"C3 the burst lays him down in his hold"] call BCT_assertTrue;
diag_log text format ["[BCOMBAT_TEST] INFO down %1 s, level %2",time - _shot,_man getVariable ["bcombat_suppression_level",0]];
private _up = [{ stance _man == "CROUCH" }, 32, 0.1] call BCT_waitUntil;
[_up && { time - _shot >= bcombat_halt_quiet_seconds && { _man call _held } }
	&& { (_man getVariable ["bcombat_suppression_level",0]) == 0 },"C3 he kneels again only after quiet"] call BCT_assertTrue;
diag_log text format ["[BCOMBAT_TEST] INFO up %1 s, level %2",time - _shot,_man getVariable ["bcombat_suppression_level",0]];
// Keep the original hold-fire clock from releasing the test subject while checking his posture.
bcombat_halt_threat_memory = 120;
private _ordered = _men select 2;
private _silent = _men select 3;
_ordered setUnitPos "DOWN";
_silent setUnitCombatMode "BLUE";
private _low = [{ stance _ordered == "PRONE" && { stance _silent == "PRONE" } }, 6, 0.1] call BCT_waitUntil;
[_low && { toUpperANSI unitPos _ordered == "DOWN" && { _silent call _held } },
	format ["C3 a mission stance stands and hold fire keeps him down %1 %2",unitCombatMode _silent,call _describe]] call BCT_assertTrue;
_silent setUnitCombatMode "YELLOW";
private _orderAt = time;
private _wp = _squad addWaypoint [_ground vectorAdd [0,-22,0],0];
_wp setWaypointType "MOVE";
_squad setCurrentWaypoint _wp;
private _left = [{ _men findIf { [_x,"move"] call bcombat_fnc_owner_holds || { currentCommand _x == "STOP" } } < 0 },8,0.1] call BCT_waitUntil;
[_left,format ["C4 all four give the order back %1",call _describe]] call BCT_assertTrue;
[toUpperANSI unitPos _ordered,"DOWN","C4 release leaves the mission stance"] call BCT_assertEqual;
diag_log text format ["[BCOMBAT_TEST] INFO quiet release after %1 s %2",time - _orderAt,call _describe];
private _moving = [{ _lead distance2D _ground > 3 },8,0.1] call BCT_waitUntil;
[_moving,"C4 the leader takes up his waypoint"] call BCT_assertTrue;
[_objects] call BCT_cleanup;
bcombat_allow_halt_cover = false;
bcombat_halt_threat_fresh = _save select 6;
bcombat_allow_grenades = _save select 5;
bcombat_allow_player_group_halt_cover = _save select 4;
bcombat_halt_threat_memory = _save select 3;
bcombat_halt_hold_max = _save select 2;
bcombat_halt_combat = _save select 1;
bcombat_dev_cover = _save select 0;
