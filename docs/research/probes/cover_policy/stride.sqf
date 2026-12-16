// Observe only pre-existing group callbacks. Never add a listener for the trial.
CP_strideOwner = bcombat_fnc_owner_on_command_changed;
bcombat_fnc_owner_on_command_changed = {
	_this params ["_group",["_cmd",""]];
	private _team = _group getVariable ["CP_actors",[]];
	if (_cmd != "MOVE" || { _team isEqualTo [] }) exitWith { _this call CP_strideOwner };
	private _u = _team select 0;
	private _hop = _u getVariable ["bcombat_hop",createHashMap];
	private _old = "detachedMove" in _hop;
	private _before = [_team] call CR_roster;
	_this call CP_strideOwner;
	[_u,"hopMove",[_before,_old,"detachedMove" in _hop,[_u] call bcombat_fnc_hop_active]] call CR_event;
};
// Cues
		(group _u) setVariable ["CP_actors",_team];
		private _path = switch (_name) do {
			case "wholeLeg": {"whole"};
			case "openingLeg": {"partial"};
			default {"ordinary"};
		};
		private _pos = getPosATL _u;
		[_pos vectorAdd [[19,8] select (_path == "whole"),2.3,0]] call _wall;
		private _accepted = [_u,_path,"control",{},true] call BCT_submitCoverLaunch;
		[_u,"supplied",[_path,_accepted,_pos,[_u] call bcombat_fnc_cover_target]] call CR_event;
// Clocks
		if !("changed" in _st) then {
			isNil {
				private _issues = _u getVariable ["BCB_issues",[]];
				private _first = _issues param [0,[]];
				private _gain = if (_first isEqualTo []) then { 0 } else {
					((_first select 2) distance2D (_first select 3)) - (_u distance2D (_first select 3))
				};
				if (_gain >= 1 || { _elapsed >= 2.2 }) then {
					_st set ["changed",true];
					private _hop = _u getVariable ["bcombat_hop",createHashMap];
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
