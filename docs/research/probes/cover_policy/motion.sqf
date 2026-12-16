// Observe only pre-existing group callbacks. Never add a listener for the trial.
CP_strideOwner = bcombat_fnc_owner_on_command_changed;
bcombat_fnc_owner_on_command_changed = {
	_this params ["_group",["_cmd",""]];
	private _team = _group getVariable ["CP_actors",[]];
	if (!(_cmd in ["NO CMD","MOVE"]) || { _team isEqualTo [] }) exitWith { _this call CP_strideOwner };
	private _u = _team select 0;
	private _hop = _u getVariable ["bcombat_hop",createHashMap];
	private _old = ("detachedMove" in _hop || { "routeReplacement" in _hop });
	private _before = [_team] call CR_roster;
	_this call CP_strideOwner;
	[_u,["hopMove","hopClear"] select (_cmd == "NO CMD"),[_before,_old,("detachedMove" in _hop || { "routeReplacement" in _hop }),[_u] call bcombat_fnc_hop_active]] call CR_event;
};
// Cues
		(group _u) setVariable ["CP_actors",_team];
		private _path = switch (_name) do {
			case "wholeLeg": {"whole"};
			case "openingLeg": {"partial"};
			default {"ordinary"};
		};
		private _pos = getPosATL _u;
		private _distance = [19,8] select (_path == "whole");
		private _spot = _pos vectorAdd [0,_distance,0];
		_spot set [2,0];
		[_spot vectorAdd [0,2.5,0]] call _wall;
		[_u,"pace",[velocity _u,vectorMagnitude velocity _u,[_team] call CR_roster]] call CR_event;
		_u setVariable ["BCT_launchCase",[_path,"control",{}]];
		private _trigger = ["request","incoming fire"] select (_path == "partial");
		private _s = [_u,objNull,false,_trigger,0,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
		private _accepted = ([_s,[_spot,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch) == "move";
		[_u,"supplied",[_path,_accepted,_pos,[_u] call bcombat_fnc_cover_target]] call CR_event;
// Clocks
		if !("changed" in _st) then {
			isNil {
				private _issues = _u getVariable ["BCB_issues",[]];
				private _first = _issues param [0,[]];
				private _gain = if (_first isEqualTo []) then { 0 } else {
					((_first select 2) distance2D (_first select 3)) - (_u distance2D (_first select 3))
				};
				private _hop = _u getVariable ["bcombat_hop",createHashMap];
				private _playing = _first isNotEqualTo [] && { _first select 0 == "hop" }
					&& { [_u] call bcombat_fnc_hop_active }
					&& { (_hop get "braking") == "" && { (_hop get "animAt") >= 0 } }
					&& { (_hop get "ownMoveDest") isEqualTo [] && { (_hop get "moveOff") == 0 } }
					&& { (_hop get "moveL") == toLowerANSI animationState _u };
				if (!_playing) then { _st deleteAt "onStride"; };
				if (_playing && { !("onStride" in _st) }) then {
					_st set ["onStride",[time,_gain,getPosATL _u,_hop get "moveL",toLowerANSI animationState _u]];
				};
				private _from = _st getOrDefault ["onStride",[]];
				private _actual = _playing && { _gain - (_from select 1) >= 1 };
				if ((_gain >= 2 && { _name == "nativeLeg" || { _actual } }) || { _elapsed >= 2.2 }) then {
					_st set ["changed",true];
					[_u,"strideInterval",[_from,_actual]] call CR_event;
					[_u,"strideState",[(_hop getOrDefault ["ownMoveDest",[]]) isEqualTo [],
						_hop getOrDefault ["moveOff",-1],_hop getOrDefault ["moveL",""],toLowerANSI animationState _u]] call CR_event;
					[_u,"inFlight",[_role,_gain,_first,[_team] call CR_roster,[_u] call bcombat_fnc_hop_active,
						_hop getOrDefault ["animAt",-1],_hop getOrDefault ["braking",""],
						_hop getOrDefault ["ledCover",false],_u getVariable ["BCT_launchSeen",[]]]] call CR_event;
					switch (_role) do {
						case "personal"; case "offset": { _u doMove _goal; };
						case "team": { _team doMove _goal; };
						case "matePrivate"; case "mateOffset": { _p doMove _goal; };
						case "refresh": { [_g,currentWaypoint _g] setWaypointPosition [_north,0]; };
						case "edited": { [_g,currentWaypoint _g] setWaypointPosition [_st get "next",0]; };
					};
					[_u,"afterOrder",[[_team] call CR_roster]] call CR_event;
				};
			};
		};
		if (_elapsed >= 3.8 && { !("inspect" in _st) }) then {
			_st set ["inspect",true];
			[_u,"inspect",[[_team] call CR_roster,[_u] call CR_free]] call CR_event;
		};
