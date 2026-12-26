// The same six-metre wall as the routine's recognition fixture. Its
// protected end spot is 1.5 m inside the edge, quite distinct from the
// anchor where he would kneel to take a turn.
private _saved = [bcombat_dev_cover, bcombat_dev_body, bcombat_degradation_distance, bcombat_allow_halt_cover,
	bcombat_allow_initiative, bcombat_corner_frame];
bcombat_dev_cover = true;
bcombat_dev_body = false;
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = true;
call compile preprocessFileLineNumbers "tests\corner_helpers.sqf";
private _home = [6625,7850,0];
private _origin = _home vectorAdd [3,5,0];
private _wall = (["wall",_origin] call BCT_cornerBuild) select 0;
private _man = [west,_home] call BCT_spawnUnit;
private _grp = group _man;
_man allowDamage false;
_grp setBehaviour "COMBAT";
_grp setCombatMode "YELLOW";
[[_man,8] call BCT_waitUnitInit, "the soldier is ready"] call BCT_assertTrue;
private _end = AGLToASL (_home vectorAdd [1.5,4,0]);
private _point = AGLToASL (_home vectorAdd [0,40,1.4]);
private _area = [_home,6,6,0,false];
private _solve = {
	params [["_intent","hold"], ["_bounds",_area]];
	bcombat_corner_frame = -1;
	[_man,objNull,[13,0],_bounds,[],_intent,[getPosASL _man,[true,_point],[]]] call bcombat_fnc_find_cover_pos
};
private _check = {
	params ["_expected","_why"];
	bcombat_corner_frame = -1;
	[[_man,_end,_point] call bcombat_fnc_corner_place,_expected,_why] call BCT_assertEqual;
};
private _cleanup = [_wall,_man,_grp];
private _finish = {
	[_man] call bcombat_fnc_corner_release;
	[_cleanup] call BCT_cleanup;
	bcombat_corner_frame = _saved select 5;
	bcombat_allow_initiative = _saved select 4;
	bcombat_allow_halt_cover = _saved select 3;
	bcombat_degradation_distance = _saved select 2;
	bcombat_dev_body = _saved select 1;
	bcombat_dev_cover = _saved select 0;
};
private _right = [_home vectorAdd [1.2,3,0],2.2,3,0,true];
private _middle = [];
private _winner = [];
isNil {
	bcombat_dev_cover = false;
	_middle = ["hold",_right] call _solve;
	bcombat_dev_cover = true;
	_winner = ["hold",_right] call _solve;
};
[!isNil "_middle" && { abs (((_middle select 0) select 0) - (_home select 0)) < 0.15 }, "switch off picks the middle"] call BCT_assertTrue;
private _won = !isNil "_winner" && { (_winner select 0) distance2D _end < 0.4 };
[_won,format ["Halt should prefer the protected end over the middle, got %1",_winner]] call BCT_assertTrue;
if (!_won || { isNil "_middle" }) exitWith { call _finish; };
private _meta = _winner select 3;
[_meta getOrDefault ["endSpot",false],"the additional finalist won"] call BCT_assertTrue;
[_meta getOrDefault ["corner",""],"fight","record the direct opportunity"] call BCT_assertEqual;
[(_meta get "terms") getOrDefault ["corner",0],8,"corner gain"] call BCT_assertEqual;
[_meta get "engage","","a corner is not a firing stance"] call BCT_assertEqual;
private _same = {
	params ["_why", ["_intent","hold"]];
	private _place = [_intent,_right] call _solve;
	bcombat_dev_cover = false;
	private _prior = [_intent,_right] call _solve;
	bcombat_dev_cover = true;
	[!isNil "_place" && { !isNil "_prior" } && { (_place select 0) isEqualTo (_prior select 0) }
		&& { (_place select 0) distance2D (_middle select 0) < 0.4 },
		format ["%1, baseline %2, now %3", _why, _prior select 0, _place select 0]] call BCT_assertTrue;
};
private _old = [[_end, time - 10, objNull]];
_grp setVariable ["bcombat_cover_blacklist", +_old];
isNil {
	["fight","the protected end has a corner"] call _check;
	[[_man,_end,_point] call bcombat_fnc_corner_place,"","the frame is already charged"] call BCT_assertEqual;
	[_grp getVariable "bcombat_cover_blacklist",_old,"testing the spot left even expired claims alone"] call BCT_assertEqual;
	_man disableAI "COVER";
	["","COVER lock"] call _check;
	_man enableAI "COVER";
	_man setUnitPos "DOWN";
	["","mission stance"] call _check;
	_man setUnitPos "AUTO";
	private _player = bcombat_fnc_is_player_led;
	bcombat_fnc_is_player_led = { true };
	["","player squad without Body"] call _check;
	["no end credit under a player without Body"] call _same;
	bcombat_fnc_is_player_led = _player;
	_grp setCombatMode "BLUE";
	["","hold fire"] call _check;
	["hold fire leaves the spot alone"] call _same;
	["evade has no end spots","evade"] call _same;
	_grp setCombatMode "YELLOW";
};
isNil {
	bcombat_cover_corner_worth = false;
	["no bonus leaves the middle first"] call _same;
	bcombat_cover_corner_worth = true;
	bcombat_cover_end_spots = false;
	["one finalist per object hides the end"] call _same;
	bcombat_cover_end_spots = true;
	private _wp = bcombat_fnc_group_get_waypoint;
	bcombat_fnc_group_get_waypoint = { [_middle select 0,2,"HOLD",false] };
	["the end lies inside the area but its anchor and way out do not"] call _same;
	bcombat_fnc_group_get_waypoint = _wp;
	private _mate = _grp createUnit ["B_Soldier_F", _home vectorAdd [-12,0,0], [], 0, "NONE"];
	_mate disableAI "ALL";
	private _spot = _end vectorAdd [2.45,-0.3,0];
	_grp setVariable ["bcombat_cover_blacklist",[[_spot,time + 5,_mate]]];
	["a squadmate has claimed the way out"] call _same;
	_grp setVariable ["bcombat_cover_blacklist",[]];
	deleteVehicle _mate;
};
private _next = (["wall",_origin vectorAdd [6,0,0]] call BCT_cornerBuild) select 0;
sleep 0.3;
isNil {
	["","the adjoining wall leaves no edge"] call _check;
	["the adjoining wall leaves the middle first"] call _same;
};
deleteVehicle _next;
sleep 0.3;
private _block = ["Land_VR_Block_05_F", _origin vectorAdd [-0.5,22,0]] call BCT_cornerPut;
sleep 0.3;
isNil {
	["","no direct view through a second house"] call _check;
	bcombat_dev_body = true;
	["watch","a lane beside the second house"] call _check;
	bcombat_dev_cover = false;
	private _without = ["hold",_right] call _solve;
	[(_without select 0) distance2D (_middle select 0) < 0.4,"Body alone gives no lane gain"] call BCT_assertTrue;
	bcombat_dev_cover = true;
	private _watch = ["hold",_right] call _solve;
	[(_watch select 3) getOrDefault ["corner",""],"watch","the lane wins at the end"] call BCT_assertEqual;
	[((_watch select 3) get "terms") getOrDefault ["corner",0],5,"the smaller lane gain"] call BCT_assertEqual;
	bcombat_dev_body = false;
};
deleteVehicle _block;
sleep 0.3;
// Two hard finalists on the same open ground, two points apart.
// Keep collection fixed. Exercise real line, stance and choice code.
isNil {
	private _collect = bcombat_fnc_cover_pool;
	private _cost = 2;
	private _near = (_middle select 0) vectorAdd [0,-0.9,0];
	private _extra = (_man distance2D (_winner select 0)) - (_man distance2D _near);
	[_extra > 1 && { _extra < 2 },"the end is between one and two metres farther"] call BCT_assertTrue;
	private _make = {
		params ["_at","_score"];
		private _data = createHashMapFromArray [["class","hard"],["height","full"],["parts",[55,0,_score - 55,0,0,0,0]]];
		[_score,[_at,_wall,2,_data]]
	};
	bcombat_fnc_cover_pool = {
		[getPosASL _man,[true,_point],13,[],[[_near,50] call _make,[_winner select 0,50 - _cost] call _make]]
	};
	private _s = createHashMapFromArray [
		["unit",_man],["enemy",objNull],["trigger","incoming fire"],["intent","fight"],["search","ready"],
		["drive",0],["pressure",0],["bold",0.5],["alert",0],["time",time],["pressAt",-50],
		["anchor",[true,_point]],["stances",[_man] call bcombat_fnc_cover_peek_stances]
	];
	private _compare = {
		bcombat_corner_frame = -1;
		([_s,[]] call bcombat_fnc_cover_choose) select 0 select 2
	};
	private _before = call _compare;
	[_before select 0,_near,"fire worth defaults off"] call BCT_assertEqual;
	bcombat_cover_corner_fire = true;
	bcombat_dev_cover = false;
	[(call _compare) select 0,_near,"dev off leaves reactive ranking alone"] call BCT_assertEqual;
	bcombat_dev_cover = true;
	private _after = call _compare;
	[_after select 0,_winner select 0,"one look can repay two points of travel under fire"] call BCT_assertEqual;
	[((_after select 3) get "terms") getOrDefault ["corner",0],5,"discounted gain under fire"] call BCT_assertEqual;
	private _held = createHashMapFromArray [["class","hard"],["height","full"],["terms",createHashMap]];
	bcombat_corner_frame = -1;
	private _stay = [_s,[["stay",54,[_near,objNull,0,_held],""]]] call bcombat_fnc_cover_choose;
	[(_stay select 0) select 0,"stay","the bonus may not turn staying into a run"] call BCT_assertEqual;
	[bcombat_corner_frame,-1,"no reactive look until a run wins"] call BCT_assertEqual;
	_cost = 9;
	[(call _compare) select 0,_near,"too far for the fire bonus"] call BCT_assertEqual;
	[bcombat_corner_frame,-1,"do not spend a look on an impossible win"] call BCT_assertEqual;
	_s set ["intent","hold"];
	[(call _compare) select 0,_near,"too far even with the full gain"] call BCT_assertEqual;
	_s set ["intent","fight"];
	_cost = 2;
	private _contact = [];
	bcombat_corner_frame = -1;
	[_man,objNull,"fight",call bcombat_fnc_cover_pool,_contact,_s get "stances",0,true] call bcombat_fnc_cover_evaluate;
	[bcombat_corner_frame,-1,"Contact requires a real firing stance"] call BCT_assertEqual;
	bcombat_cover_corner_fire = false;
	bcombat_fnc_cover_pool = _collect;
};

// Give the real move the winning solver destination and a perceived enemy.
// On arrival the routine must find its own anchor from the hold.
bcombat_allow_initiative = false;
private _enemy = [east,_home vectorAdd [0,40,0]] call BCT_spawnUnit;
_cleanup pushBack _enemy;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
_man reveal [_enemy,4];
_man setUnitPosWeak "Middle";
private _settled = [{
	([_grp] call bcombat_fnc_group_halt_state) select 0 && { stance _man == "CROUCH" }
		&& { ([_man,_enemy] call bcombat_fnc_get_threat_anchor) select 0 }
},10] call BCT_waitUntil;
[_settled,"fixture settles and perceives the threat"] call BCT_assertTrue;
isNil {
	_man setUnitPosWeak "AUTO";
	_man reveal [_enemy,4];
	bcombat_allow_initiative = true;
	bcombat_dev_body = true;
	private _epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
	[[_man,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_initiative,[_winner,_enemy,"halt",_epoch]] call bcombat_fnc_task_set,
		"admit the trip"] call BCT_assertTrue;
	[[_man] call bcombat_fnc_cover_target,_winner select 0,"keep the solver spot, inside the edge"] call BCT_assertEqual;
};
private _offered = [{
	private _r = _man getVariable ["bcombat_corner",createHashMap];
	count ([_man] call bcombat_fnc_cover_hold) >= 9 && { "anchor" in (_r getOrDefault ["offer",createHashMap]) }
},15,0.05] call BCT_waitUntil;
[_offered,format ["he holds and gets a corner after the trip, at %1, goal %2, last %3", getPosATL _man,
	_winner select 0, [_man] call BCT_ownerLastEntry]] call BCT_assertTrue;
call _finish;
