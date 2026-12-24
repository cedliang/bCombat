// The team fight with all 48 soldiers on the Headless Client, and the sweep measured there. Loaded at the end of
// teamfight_observer.sqf (prepare_sweep.py CHECKOUT client): replaces the observer, which reads local state on the server.
SW_fromClient = { diag_log text _this; if ("[SW] stop" in _this) then { SW_clientDone = true; }; };
BTF_runObservedFight = {
	params ["_spec"];
	private _squads = _spec get "squads";
	BTF_origin = _spec get "origin";
	private _men = [];
	{ _men append (_x get "units"); } forEach _squads;
	private _client = owner HC1;
	{ (_x get "group") setGroupOwner _client; } forEach _squads;
	[[{ _men findIf { owner _x != _client } < 0 }, 20, 0.1] call BCT_waitUntil, "every soldier belongs to the client"] call BCT_assertTrue;
	sleep 1;
	[[], {
		// As the benchmark sets them on the server.
		bcombat_degradation_distance = -1;
		bcombat_danger_max_distance = -1;
		bcombat_player_positions_until = -1;
		bcombat_allowed_sides = [west, east];
		call compile preprocessFileLineNumbers "bench\sweep.sqf";
		SW_say = { ("[SW] " + (_this joinString " ")) remoteExecCall ["SW_fromClient", 2]; };
		call SW_start;
	}] remoteExec ["spawn", _client];
	private _begun = time;
	private _events = _spec get "events";
	private _run = [];
	while { time - _begun < (_spec get "window") } do {
		sleep 0.5;
		{
			_x params ["_at", "_code"];
			if (time - _begun >= _at && { !(_forEachIndex in _run) }) then { _run pushBack _forEachIndex; [_squads, [], time - _begun] call _code; };
		} forEach _events;
	};
	SW_clientDone = false;
	[_spec get "scenario", { [_this] call SW_stop; }] remoteExec ["spawn", _client];
	[[{ SW_clientDone }, 30, 0.2] call BCT_waitUntil, "the client reported"] call BCT_assertTrue;
};
