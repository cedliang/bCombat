// Observe ordinary requests, body progress and holds in the town fight.
// The two contact geometry functions come from the original clock.
HW_log = { diag_log text ("[WALL] " + str _this); };
HW_settings = {
	["settings",bcombat_dev_body,bcombat_dev_cover,bcombat_cover_house_walls,bcombat_allow_driven_movement] call HW_log;
};
HW_place = {
	if (_this isEqualTo []) exitWith { "none" };
	_this params ["","_building","_type"];
	if (_type == 1) exitWith { "room" };
	if (_type == 2 && { _building isKindOf "House" } && { ((_building buildingPos 0) select 0) != 0 }) exitWith { "wall" };
	"other"
};
HW_current = {
	private _h = HW_holds getOrDefault [_this,[]];
	if (_h isEqualTo [] || { !(([_h select 1] call bcombat_fnc_cover_hold) isEqualRef (_h select 2)) }) exitWith { 0 };
	_h select 0
};
HW_release = {
	private _h = HW_holds deleteAt _this;
	if (!isNil "_h") then { ["release",_h select 0,time] call HW_log; };
};
HW_finish = {
	private _state = HW_runs deleteAt _this;
	if (!isNil "_state") then { ["end run",_this,_state select 2,_state select 5] call HW_log; };
};

// In the optional comparison distinguish the assigned foot position
// from Arma's actual route and stopping point. A roof can also be a porch.
HW_under = {
	params ["_u","_foot","_house"];
	private _a = _foot vectorAdd [0,0,0.35];
	(lineIntersectsSurfaces [_a,_a vectorAdd [0,0,32],_u,objNull,true,4,"GEOM","FIRE"]) findIf {
		_house in (_x select [2,2])
	} >= 0
};
HW_probe = {
	params ["_u","_house","_goal","_when","_passed"];
	if (time >= _when && { !_passed }) then {
		_this set [3,time + 0.2];
		if ([_u,getPosASL _u,_house] call HW_under) then { _this set [4,true]; };
	};
};

// Follow a started failure through the last brake, even when the task
// closes first. Never charge the idle time of a new trip or a hold.
HW_follow = {
	private _r = HW_runs get _this;
	_r params ["_u","_uid","_ordered","_began","_since","_peak","_ended"];
	if (!_ordered) exitWith {};
	if (_ended >= 0 && { !alive _u || { _uid call HW_current > 0 } || { time > _ended + 2 && { _since < 0 } } }) exitWith {
		_this call HW_finish;
	};
	if (!alive _u) exitWith {};
	if (_this in HW_routes) then { (HW_routes get _this) call HW_probe; };
	if (!_began) then {
		private _a = _u getVariable ["bcombat_action",createHashMap];
		if ((_a getOrDefault ["id",""]) == _this && { (_a get "times") select 1 >= 0 }) then { _r set [3,true]; };
	};
	if !(_r select 3) exitWith {};
	private _v = velocity _u;
	if (vectorMagnitude [_v select 0,_v select 1,0] < 0.5) then {
		if (_since < 0) then { _r set [4,time]; } else { _r set [5,_peak max (time - _since)]; };
	} else {
		_r set [4,-1];
	};
};

HW_event = {
	_this params ["_tag","_id"];
	if (_tag == "DEF") exitWith { HW_live = true; ["begin",time,BTF_t0] call HW_log; };
	if (!HW_live) exitWith {};
	if (_tag == "END") exitWith {
		HW_live = false;
		{ _x call HW_finish; } forEach keys HW_runs;
		{ _x call HW_release; } forEach keys HW_holds;
		["end",time,HW_count] call HW_log;
	};
	if (_tag == "LEG" && { _this select 4 != "taken over" } && { _id in HW_runs }) exitWith {
		private _r = HW_runs get _id;
		if !(_r select 2) then {
			_r set [2,true];
			{
				private _old = HW_runs get _x;
				if ((_old select 1) == (_r select 1) && { (_old select 6) >= 0 }) then { _x call HW_finish; };
			} forEach keys HW_runs;
		};
	};
	if (_tag == "CLOSE" && { _id in HW_runs }) exitWith {
		private _r = HW_runs get _id;
		private _u = _r select 0;
		if (_id in HW_routes) then {
			private _route = HW_routes deleteAt _id;
			_route params ["","_house","_goal","","_passed"];
			private _at = getPosASL _u;
			private _inside = [_u,_at,_house] call HW_under;
			["route",_id,[_u,_goal] call bcombat_fnc_cover_house_roof,_passed,_inside,
				(_at select 2) - getTerrainHeightASL _at,[_at,_goal,_u] call bcombat_fnc_corner_shut,
				_at distance2D _goal,typeOf _house] call HW_log;
		};
		if ((_this select 3) == "arrived" && { _r select 7 == "wall" }) then {
			["arrival",_id,[_u,getPosASL _u] call bcombat_fnc_cover_house_roof] call HW_log;
		};
		if (_this select 3 != "arrived" && { _r select 2 } && { (_this select 5 select 1) isEqualType 0 }) then {
			_r set [3,true];
			_r set [6,time];
		} else { _id call HW_finish; };
	};
	if (_tag != "OPEN") exitWith {};
	private _trigger = _this select 5;
	if (_trigger in ["corner seat","corner turn"]) exitWith {};
	private _u = objectFromNetId (_this select 3);
	private _uid = _u getVariable ["BTF_uid",-1];
	// OPEN is synchronous. A free positioning walk borrows the halt trigger.
	private _ret = [];
	if (_trigger in ["incoming fire","hit","reconsider","request"] && { !isNil "_best" }
		&& { _best isEqualType [] && { _best param [0,""] == "cover" } }) then { _ret = _best select 2; };
	if (_trigger in ["halt","position","contact"]) then {
		if (!isNil "_chosen" && { _chosen isEqualType [] && { _chosen param [0,""] in ["halt","position","contact"] } }) then {
			_trigger = _chosen select 0;
			_ret = _chosen select 2;
		} else {
			if (!isNil "_cover" && { _cover isEqualType [] && { count _cover >= 4 } }) then { _ret = _cover; };
		};
	};
	private _kind = _ret call HW_place;
	private _blocked = _kind == "wall" && { [getPosASL _u,AGLToASL (_ret select 0),_u] call bcombat_fnc_corner_shut };
	if (bcombat_dev_cover && { _kind == "wall" }) then {
		HW_routes set [_id,[_u,_ret select 1,AGLToASL (_ret select 0),time,false]];
	};
	HW_runs set [_id,[_u,_uid,false,false,-1,0,-1,_kind]];
	["run",_id,_uid,_trigger,_kind,_blocked] call HW_log;
};

HW_batch = {
	params ["_sq"];
	private _live = (HW_men select [8 * _sq,8]) select { alive _x && { !isPlayer _x } && { isNull objectParent _x } };
	private _seen = HW_seen select _sq;
	if (_live isNotEqualTo []) then {
		private _witness = _live select 0;
		{
			private _age = [_witness,_x] call bcombat_fnc_squad_view_age;
			if (_age >= 0) then { _seen = _seen max (time - _age); };
		} forEach (_witness targets [true,0,[],30]);
		HW_seen set [_sq,_seen];
	};
	{
		private _uid = _x getVariable "BTF_uid";
		if (time - _seen > 30 && { time - (HW_incoming select _uid) > 15 }) then { continue };
		private _h = [_x] call bcombat_fnc_cover_hold;
		private _v = velocity _x;
		private _row = switch (true) do {
			case (count _h >= 9 && { _h select 3 >= 0 }): { 3 };
			case (vectorMagnitude [_v select 0,_v select 1,0] >= 0.5): { 0 };
			case ([_x,[_x,_h] call TC_point] call TC_screen == 1): { 2 };
			default { 1 };
		};
		HW_clock set [_row,1 + (HW_clock select _row)];
	} forEach _live;
};
HW_frame = {
	if (!HW_live) exitWith {};
	{
		if (!alive (HW_holds get _x select 1) || { _x call HW_current == 0 }) then { _x call HW_release; };
	} forEach keys HW_holds;
	{ _x call HW_follow; } forEach keys HW_runs;
	while { HW_next < 900 && { time - BTF_t0 >= (HW_next + 0.5) / 6 } } do {
		[HW_next mod 6] call HW_batch;
		HW_next = HW_next + 1;
	};
};

TC_start = {
	params ["_roster"];
	call HW_settings;
	HW_live = false;
	HW_men = +_roster;
	HW_incoming = HW_men apply { -999 };
	HW_seen = [-999,-999,-999,-999,-999,-999];
	HW_clock = [0,0,0,0];
	HW_runs = createHashMap;
	HW_routes = createHashMap;
	HW_holds = createHashMap;
	HW_count = 0;
	HW_next = 0;
	HW_handlers = HW_men apply {
		_x addEventHandler ["Suppressed", {
			params ["_man","","_gun","_instigator"];
			private _source = [_gun,_instigator] select (!isNull _instigator);
			if (!isNull _source && { _source getVariable ["BTF_isAtk",false] != (_man getVariable "BTF_isAtk") }) then {
				HW_incoming set [_man getVariable "BTF_uid",time];
			};
		}]
	};
	HW_tap = ["bcombat_actionLine",{ isNil { _this call HW_event; }; }] call CBA_fnc_addEventHandler;
	HW_handler = addMissionEventHandler ["EachFrame",HW_frame];
	HW_find = bcombat_fnc_find_cover_pos;
	HW_choose = bcombat_fnc_cover_choose;
	HW_begin = bcombat_fnc_corner_consider;
	HW_hit = bcombat_fnc_eh_hit;
	bcombat_fnc_find_cover_pos = {
		private _hwAt = diag_tickTime;
		private _hwResult = _this call HW_find;
		private _hwCost = 1000 * (diag_tickTime - _hwAt);
		if (HW_live) then {
			private _hwHere = (_this param [6,[]]) param [2,[]];
			private _hwKind = if (isNil "_hwResult") then { ["none","veto"] select (_hwHere param [0,false]) } else { _hwResult call HW_place };
			["solve","halt",_hwCost,_hwKind] call HW_log;
		};
		if (isNil "_hwResult") exitWith { nil };
		_hwResult
	};
	bcombat_fnc_cover_choose = {
		private _hwAt = diag_tickTime;
		private _hwResult = _this call HW_choose;
		private _hwCost = 1000 * (diag_tickTime - _hwAt);
		private _hwSituation = _this select 0;
		if (HW_live && { _hwSituation get "incoming" } && { _hwSituation get "search" == "ready" }) then {
			private _hwCover = _hwResult select 2;
			private _hwKind = if (_hwCover isEqualTo []) then { "none" } else { (_hwCover select 2) call HW_place };
			["solve","fire",_hwCost,_hwKind] call HW_log;
		};
		_hwResult
	};
	bcombat_fnc_corner_consider = {
		if (HW_live) then {
			private _hwMan = _this select 0;
			private _hwUid = _hwMan getVariable "BTF_uid";
			_hwUid call HW_release;
			HW_count = HW_count + 1;
			HW_holds set [_hwUid,[HW_count,_hwMan,[_hwMan] call bcombat_fnc_cover_hold]];
			["hold",HW_count,_hwUid,time,(_hwMan getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""]] call HW_log;
		};
		_this call HW_begin
	};
	bcombat_fnc_eh_hit = {
		if (HW_live && { !canSuspend } && { _this select 2 > 0.01 }) then {
			private _hwMan = _this select 0;
			private _hwUid = _hwMan getVariable ["BTF_uid",-1];
			private _hwId = (_hwMan getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""];
			private _hwLeg = HW_runs getOrDefault [_hwId,[]];
			["hit",_hwUid,time,_hwUid call HW_current,["",_hwId] select (_hwLeg param [2,false])] call HW_log;
		};
		_this call HW_hit
	};
};
TC_stop = {
	removeMissionEventHandler ["EachFrame",HW_handler];
	["bcombat_actionLine",HW_tap] call CBA_fnc_removeEventHandler;
	{ _x removeEventHandler ["Suppressed",HW_handlers select _forEachIndex]; } forEach HW_men;
	bcombat_fnc_find_cover_pos = HW_find;
	bcombat_fnc_cover_choose = HW_choose;
	bcombat_fnc_corner_consider = HW_begin;
	bcombat_fnc_eh_hit = HW_hit;
	["clock",HW_next,HW_clock] call HW_log;
	call HW_settings;
};
