// Log-only observer for benchmark missions: what becomes of the cover moves that reach the ordinary time limit.
// Load it at the top of initServer.sqf, after helpers.sqf, in a throwaway checkout (README.md). It gives no order.
// With WCT_wound > 0 it is not log-only: that share of the soldiers starts the fight with legs wounded beyond running.
//
// [WCT] W <who> <seconds>                      the soldier's legs were wounded at the start
// [WCT] M [who, trigger, metres, wounded at the request, at the end, asked at, seconds, end, its reason, order at the end]
// [WCT] F [who, wound, marked at, metres left, metres at the start, still on the move, seconds observed, dead after (-1),
//          move's end after, its reason, seconds in view of an enemy, of them standing, metres travelled, nearest metres to
//          the spot, rounds fired, second cover moves asked for, seconds from the mark until first out of view (-1)]
// [WCT] D <who> <seconds>                      a death
// "wound": 0 whole, 1 damage of 0.5 or more with sound legs, 2 legs of 0.5 or more.
// F follows the first mark of each soldier for 60 s and is repeated every 5 s: the last one counts. The mark is the moment the ordinary limit ends a doMove leg: 10 s after it went out, 8 s more once a moveTo leg went out.
// "In view" reads the true positions of living enemies within 400 m. It measures; no soldier hears of it.
[] spawn {
	waitUntil { sleep 0.05; !isNil "bcombat_init_done" && { bcombat_init_done } };
	WCT_open = [];
	WCT_follow = [];
	WCT_wounded = { params ["_u"]; if ((_u getHitPointDamage "hitLegs") >= 0.5) exitWith { 2 }; [0, 1] select (damage _u >= 0.5) };
	WCT_seen = {
		params ["_u"];
		private _eye = aimPos _u;
		((allUnits select { side group _x getFriend side group _u < 0.6 && { alive _x } && { _x distance2D _u < 400 } })
			findIf { ([_u, "FIRE", _x] checkVisibility [eyePos _x, _eye]) > 0.3 }) >= 0
	};
	WCT_end = {
		params ["_u", "_r", "_why", ["_reason", ""], ["_outcome", ""]];
		WCT_open = WCT_open - [_u];
		_u setVariable ["WCT_r", nil];
		diag_log text format ["[WCT] M %1", str [str _u, _r get "trigger", (_r get "dist") toFixed 1, _r get "wound", [_u] call WCT_wounded,
			(_r get "t0") toFixed 2, (time - (_r get "t0")) toFixed 2, _why, _reason, _outcome]];
		private _f = _u getVariable "WCT_f";
		if (!isNil "_f" && { (_f get "end") < 0 }) then { _f set ["end", time - (_f get "at")]; _f set ["why", [_reason, _why] select (_reason == "" || { _why in ["holding", "arrived"] })]; };
	};
	WCT_close = {
		params ["_f"];
		diag_log text format ["[WCT] F %1", str [_f get "who", _f get "wound", (_f get "at") toFixed 2, (_f get "left") toFixed 1, (_f get "dist") toFixed 1, _f get "open",
			(time - (_f get "at")) toFixed 1, (_f get "dead") toFixed 1, (_f get "end") toFixed 1, _f get "why", (_f get "seen") toFixed 1, (_f get "still") toFixed 1,
			(_f get "went") toFixed 1, (_f get "near") toFixed 1, _f get "rounds", _f get "again", (_f get "hidden") toFixed 1]];
	};
	WCT_mark = {
		params ["_u", "_r", "_open"];
		// Only his first: what follows a second one is already the rule's own doing.
		if (!isNil { _u getVariable "WCT_f" }) exitWith {};
		private _w = [_u] call WCT_wounded;
		private _f = createHashMapFromArray [["who", str _u], ["u", _u], ["wound", _w], ["at", time], ["left", _u distance2D (_r get "spot")], ["dist", _r get "dist"],
			["open", _open], ["spot", _r get "spot"], ["dead", -1], ["end", -1], ["why", ""], ["seen", 0], ["still", 0], ["went", 0], ["pos", getPosATL _u],
			["near", _u distance2D (_r get "spot")], ["rounds", 0], ["again", 0], ["hidden", -1], ["next", time], ["said", 0]];
		_u setVariable ["WCT_f", _f];
		WCT_follow pushBack _f;
		_u addEventHandler ["Fired", { private _f = (_this select 0) getVariable "WCT_f"; _f set ["rounds", (_f get "rounds") + 1]; }];
	};
	WCT_orig = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		_this call WCT_orig;
		params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""], ["_trigger", ""]];
		if (_activity != "cover") exitWith {};
		private _r = _unit getVariable "WCT_r";
		if (_phase == "requested") exitWith {
			if (!isNil "_r") then { [_unit, _r, "superseded"] call WCT_end; };
			private _f = _unit getVariable "WCT_f";
			if (!isNil "_f") then { _f set ["again", (_f get "again") + 1]; };
			private _spot = [_unit] call bcombat_fnc_cover_target;
			if (_spot isEqualTo []) exitWith {};
			_unit setVariable ["WCT_r", createHashMapFromArray [["t0", time], ["trigger", ((_unit getVariable ["bcombat_owner_log", []]) select -1) select 3], ["spot", _spot],
				["dist", _unit distance2D _spot], ["wound", [_unit] call WCT_wounded], ["mark", -1], ["extra", false]]];
			WCT_open pushBack _unit;
		};
		if (isNil "_r") exitWith {};
		if (_phase == "moving" && { _outcome in ["doMove", "moveTo"] }) then {
			if ((_r get "mark") < 0) then { _r set ["mark", time + 10]; };
			if (_outcome == "moveTo" && { !(_r get "extra") }) then { _r set ["extra", true]; _r set ["mark", (_r get "mark") + 8]; };
		};
		if (_phase in ["holding", "arrived", "abandoned", "released"]) then {
			// The reference build ends the move at the mark itself, up to a scheduler step early or late.
			if (_phase == "abandoned" && { _reason == "timed out" } && { !("marked" in _r) }) then { [_unit, _r, false] call WCT_mark; };
			[_unit, _r, _phase, _reason, _outcome] call WCT_end;
		};
	};
	addMissionEventHandler ["EntityKilled", { params ["_u"]; if (_u isKindOf "CAManBase") then { diag_log text format ["[WCT] D %1 %2", str _u, time toFixed 2]; }; }];
	addMissionEventHandler ["EachFrame", {
		{
			private _r = _x getVariable "WCT_r";
			if (isNil "_r") then { continue };
			if (isNull _x || { !alive _x }) then { [_x, _r, "died"] call WCT_end; continue };
			if ((_r get "mark") >= 0 && { time >= (_r get "mark") } && { !("marked" in _r) }) then { _r set ["marked", true]; [_x, _r, true] call WCT_mark; };
		} forEach +WCT_open;
		{
			if (time < (_x get "next")) then { continue };
			private _u = _x get "u";
			private _step = 0.5;
			_x set ["next", time + _step];
			private _age = time - (_x get "at");
			if (isNull _u || { !alive _u }) then { _x set ["dead", _age]; };
			// The mission may end first. Say it every 5 s, the last one counts.
			if (_age >= (_x get "said") + 5) then { _x set ["said", 5 * floor (_age / 5)]; [_x] call WCT_close; };
			if ((_x get "dead") >= 0 || { _age >= 60 }) then { [_x] call WCT_close; _x set ["closed", true]; continue };
			private _pos = getPosATL _u;
			private _went = _pos distance2D (_x get "pos");
			_x set ["went", (_x get "went") + _went];
			_x set ["pos", _pos];
			_x set ["near", (_x get "near") min (_pos distance2D (_x get "spot"))];
			if (_age <= 30) then {
				if ([_u] call WCT_seen) then {
					_x set ["seen", (_x get "seen") + _step];
					if (_went < 0.25) then { _x set ["still", (_x get "still") + _step]; };
				} else { if ((_x get "hidden") < 0) then { _x set ["hidden", _age]; }; };
			};
		} forEach WCT_follow;
		// Neither array subtraction nor a copied list works with hash maps: + copies the maps too.
		WCT_follow = WCT_follow select { !("closed" in _x) };
	}];
	if (missionNamespace getVariable ["WCT_wound", 0] > 0) then {
		waitUntil { sleep 0.1; !isNil "BTF_t0" };
		{
			if (alive _x && { (_x getVariable ["BTF_uid", -1]) >= 0 } && { random 1 < WCT_wound }) then {
				_x setHitPointDamage ["hitLegs", 0.6];
				diag_log text format ["[WCT] W %1 %2", str _x, time toFixed 2];
			};
		} forEach allUnits;
	};
};
