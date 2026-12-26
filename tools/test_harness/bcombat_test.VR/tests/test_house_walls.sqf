// Small house raised 10 cm so Arma can enter it even on level ground.
// The south wall runs from 2 m east of the soldier across his line of fire.
// He can get into its lee on a short clear lateral run.
private _saved = [bcombat_degradation_distance, bcombat_danger_max_distance, bcombat_allow_smoke_grenades,
	bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_cover_radius, bcombat_allow_driven_movement];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_cover_radius = [25,25];

private _home = [7825,6785,0];
private _houseAt = _home vectorAdd [6,5,0.1];
private _put = {
	params ["_at"];
	private _h = createVehicle ["Land_i_House_Small_02_V1_F", _at, [], 0, "CAN_COLLIDE"];
	_h setDir 0;
	_h setPosATL _at;
	_h
};
private _house = [_houseAt] call _put;
private _enemy = [east,_home vectorAdd [0,75,0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
[[_enemy,8] call BCT_waitUnitInit, "house threat ready"] call BCT_assertTrue;
private _new = {
	params [["_follower",false]];
	// A lone leader with no order has nothing to return to after
	// reacting to a pass. Only Halt can make him his own anchor.
	private _u = if (_follower) then {
		private _lead = [west,_home vectorAdd [-5,5,0]] call BCT_spawnUnit;
		_lead disableAI "PATH";
		_lead allowDamage false;
		(group _lead) createUnit ["B_Soldier_F",_home,[],0,"CAN_COLLIDE"]
	} else { [west,_home] call BCT_spawnUnit };
	_u allowDamage false;
	_u allowFleeing 0;
	(group _u) setCombatMode "BLUE";
	(group _u) setBehaviour "COMBAT";
	_u setPosATL _home;
	_u setDir 0;
	[[_u,8] call BCT_waitUnitInit, "house subject ready"] call BCT_assertTrue;
	_u reveal [_enemy,4];
	private _fresh = [{
		private _age = ([_u,_enemy] call bcombat_fnc_get_target_knowledge) select 1;
		_age >= 0 && { _age < 3 } && { ([_u,_enemy] call bcombat_fnc_get_threat_anchor) select 0 }
	}, 6, 0.1] call BCT_waitUntil;
	[_fresh, "the enemy should be in sight beside the house"] call BCT_assertTrue;
	_u
};
private _man = [] call _new;
private _point = ([_man,_enemy] call bcombat_fnc_get_threat_anchor) select 1;
private _places = {
	params [["_area",[]], ["_inside",25]];
	([_man,_enemy,25,_inside,_area,[],[getPosASL _man,[true,_point]]] call bcombat_fnc_cover_collect) select 4
};
private _wall = {
	(_this findIf { (_x select 1 select 1) == _house && { (_x select 1 select 2) == 2 } }) >= 0
};
private _both = [] call _places;
[_both call _wall, "the outside wall must compete with the room"] call BCT_assertTrue;
[_both findIf { (_x select 1 select 2) == 1 } >= 0, "the room stays in the search"] call BCT_assertTrue;
if (!isNil "bcombat_cover_house_walls") then {
	[bcombat_cover_house_walls, "house exteriors enabled by default"] call BCT_assertTrue;
	bcombat_cover_house_walls = false;
	private _old = [] call _places;
	[_old call _wall, "off excludes the outside wall"] call BCT_assertFalse;
	[_old, _both select { (_x select 1 select 2) == 1 }, "off leaves the same inside candidates with the same scores"] call BCT_assertEqual;
	private _oldWinner = [_man,_enemy,[25,25]] call bcombat_fnc_find_cover_pos;
	[!isNil "_oldWinner" && { _oldWinner select 2 == 1 }, "off the room wins as before"] call BCT_assertTrue;
	bcombat_cover_house_walls = true;
};
if (!isNil "bcombat_fnc_cover_house_spot") then {
	[([[],0] call _places) call _wall, "the outdoor reach is independent of the room radius"] call BCT_assertTrue;
	{
		private _pick = [_man,_enemy,[25,0],[],[],_x] call bcombat_fnc_find_cover_pos;
		[!isNil "_pick" && { (_pick select 1) == _house && { (_pick select 2) == 2 }
			&& { ((_pick select 3) get "class") == "hard" } && { ((_pick select 3) get "intent") == _x } },
			format ["%1 should admit a hard wall",_x]] call BCT_assertTrue;
	} forEach ["evade","fight","hold"];
	private _slots = [];
	private _anchor = [true,_point];
	[_man,_enemy,25,0,[_home,12,12,0,false],[_anchor,25,[],_slots],[getPosASL _man,_anchor],true] call bcombat_fnc_cover_collect;
	[_slots findIf { _x select 1 == _house && { _x select 2 == 2 } } >= 0, "voluntary slots include the wall"] call BCT_assertTrue;
	private _room = [_man,_enemy,[25,25],[_house buildingPos 0,0.9,0.9,0,false]] call bcombat_fnc_find_cover_pos;
	[!isNil "_room" && { _room select 2 == 1 }, "a room in bounds can still win"] call BCT_assertTrue;
	private _south = {
		[_man,_house,AGLToASL (_home vectorAdd [6,0,0]),[0,-1,0]] call bcombat_fnc_cover_house_spot
	};
	private _free = call _south;
	[_free isNotEqualTo [], "plain outside wall accepts a place"] call BCT_assertTrue;
	if (_free isNotEqualTo []) then {
		private _a = _free vectorAdd [0,0,0.9];
		private _face = lineIntersectsSurfaces [_a,_a vectorAdd [0,2,0],_man,objNull,true,1,"GEOM","FIRE"];
		[_face isNotEqualTo [] && { abs (((_face select 0 select 0) distance2D _free) - 0.85) < 0.02 },
			"measure from the wall itself"] call BCT_assertTrue;
		private _roof = [ASLToATL (_free vectorAdd [0,0,4])] call _put;
		[call _south, [], "no place under a roof"] call BCT_assertEqual;
		deleteVehicle _roof;
		sleep 0.2;
		private _step = createVehicle ["Land_VR_Block_05_F", ASLToATL _free, [], 0, "CAN_COLLIDE"];
		private _top = _step modelToWorldWorld [0,0,(boundingBoxReal _step) select 1 select 2];
		_step setPosASL (_free vectorAdd [0,0,0.5 - ((_top select 2) - ((getPosASL _step) select 2))]);
		[call _south, [], "no place on a raised step"] call BCT_assertEqual;
		deleteVehicle _step;
		sleep 0.2;
		[(call _south) isNotEqualTo [], "removing the step restores the place"] call BCT_assertTrue;
	};
	private _door = { [_man,_house,AGLToASL (_home vectorAdd [0,2.88,0]),[-1,0,0]] call bcombat_fnc_cover_house_spot };
	[call _door, [], "a shut door does not count as a wall"] call BCT_assertEqual;
	_house animate ["Door_1_rot",1,true];
	sleep 0.2;
	[call _door, [], "no place in an open doorway"] call BCT_assertEqual;
	_house animate ["Door_1_rot",0,true];

	isNil {
		[([] call _places) call _wall, "wall available before locks"] call BCT_assertTrue;
		_man disableAI "PATH";
		[([] call _places) call _wall, "PATH lock excludes wall travel"] call BCT_assertFalse;
		_man enableAI "PATH";
		_man disableAI "MOVE";
		[([] call _places) call _wall, "MOVE lock excludes wall travel"] call BCT_assertFalse;
		_man enableAI "MOVE";
		_man setVariable ["bcombat_garrisoned",true];
		[([] call _places) call _wall, "leave the garrison alone"] call BCT_assertFalse;
		_man setVariable ["bcombat_garrisoned",nil];
		private _led = bcombat_fnc_is_player_led;
		private _allowed = bcombat_allow_player_group_cover;
		bcombat_fnc_is_player_led = { true };
		bcombat_allow_player_group_cover = false;
		[([] call _places) call _wall, "player group cover off"] call BCT_assertFalse;
		bcombat_allow_player_group_cover = _allowed;
		bcombat_fnc_is_player_led = _led;
	};
	private _grp = group _man;
	private _wp = _grp addWaypoint [_home,0];
	_wp setWaypointType "HOLD";
	_wp setWaypointCompletionRadius 1;
	_grp setCurrentWaypoint _wp;
	[([] call _places) call _wall, "no wall beyond the HOLD area"] call BCT_assertFalse;
	_wp setWaypointCompletionRadius 25;
	[([] call _places) call _wall, "a wider HOLD area permits the wall"] call BCT_assertTrue;
	_man setPosATL (_house buildingPos 0);
	[([] call _places) call _wall, "never draw an indoor guard out to a wall"] call BCT_assertFalse;
};
[[_man]] call BCT_cleanup;

if (_both call _wall) then {
	{
		_x params ["_label","_driven","_halt"];
		bcombat_allow_driven_movement = _driven;
		private _u = [!_halt] call _new;
		if (_halt) then {
			private _settled = [{ ([group _u] call bcombat_fnc_group_halt_state) select 0 &&
				{ vectorMagnitude velocity _u < 0.5 } }, 12, 0.1] call BCT_waitUntil;
			[_settled, "the leader should settle"] call BCT_assertTrue;
		};
		_u setPosATL _home;
		_u reveal [_enemy,4];
		private _at = time;
		private _anchor = ([_u,_enemy] call bcombat_fnc_get_threat_anchor) select 1;
		[([_u,_anchor,_enemy] call bcombat_fnc_unit_in_cover) select 0, _label + " starts exposed"] call BCT_assertFalse;
		if (_halt) then {
			isNil {
				bcombat_allow_halt_cover = true;
				[[_u,_enemy,false] call bcombat_fnc_halt_try, "move", "halt should admit a short move"] call BCT_assertEqual;
				bcombat_allow_halt_cover = false;
			};
		} else {
			[_u,_enemy,getPosATL _enemy,1] call bcombat_fnc_bullet_incoming;
		};
		private _hop = false;
		private _held = [{
			if ([_u] call bcombat_fnc_hop_active) then { _hop = true; };
			([_u] call bcombat_fnc_cover_hold) param [4,-1] >= 0
		}, 12, 0.05] call BCT_waitUntil;
		private _dest = ([_u] call bcombat_fnc_cover_hold) param [1,[]];
		diag_log format ["[BCOMBAT_TEST] INFO house %1 time=%2 hop=%3 destination=%4 stopped=%5 log=%6",_label,time-_at,_hop,_dest,getPosATL _u,[_u] call BCT_ownerEntries];
		[_held && { _dest isNotEqualTo [] && { (_dest select 1) < (_home select 1) + 1 } && { [_u,"move"] call bcombat_fnc_owner_holds } },
			_label + " should hold at the outside wall"] call BCT_assertTrue;
		[!([_u,getPosASL _u] call bcombat_fnc_cover_house_roof) &&
			{ ([_anchor,(getPosASL _u) vectorAdd [0,0,0.60],_u,_enemy] call bcombat_fnc_is_hard_occluded) },
			_label + " should end protected outdoors"] call BCT_assertTrue;
		if (!_halt) then { [_hop,_driven,_label + " travel method"] call BCT_assertEqual; };
		[units group _u] call BCT_cleanup;
	} forEach [["driven",true,false],["native",false,false],["halt",true,true]];
};

[[_enemy,_house]] call BCT_cleanup;
_saved params ["_detail","_danger","_smoke","_allow","_initiative","_radius","_drive"];
bcombat_allow_driven_movement = _drive;
bcombat_cover_radius = _radius;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _allow;
bcombat_allow_smoke_grenades = _smoke;
bcombat_danger_max_distance = _danger;
bcombat_degradation_distance = _detail;
