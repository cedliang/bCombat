// What can carry a soldier along a known route at any frame rate, with nothing in the engine working against it?
// bCombat is left out (mode excluded). Each arm gets the same route (lib/route.sqf) round a wall to a spot 25 m away.
//   domove      doMove to the spot (the engine alone)
//   direct      doMove, and setDestination "LEADER DIRECT" on every frame
//   stopdirect  doStop, and setDestination "LEADER DIRECT" on every frame
//   stopslow    doStop, and setDestination "LEADER DIRECT" ten times a second
//   stoponce    doStop, and setDestination only when the point has moved 2 m
//   stopmoveto  doStop, then one moveTo to the spot
//   stopaim     doStop, and moveTo to the next point of the route as he nears each
//   anim        a running animation, turned towards the route on every frame, with MOVE and PATH off
//   animmove    the same with only MOVE off
//   animpath    the same with only PATH off
//   animfree    the same with both on
// "locks" in the case name compares only the animation arms.
// Scenes: "peace", or "contact" (a watched captive turns hostile in the frame of the order, with rounds passing).
MX_arms = ["domove", "direct", "stopdirect", "stopslow", "stoponce", "stopmoveto", "stopaim", "anim"];
if ("locks" in _case) then { MX_arms = ["anim", "animmove", "animpath", "animfree"] };
private _all = [];
private _recs = [];
for "_i" from 0 to 23 do {
	private _start = [900 + (_i mod 6) * 1100, 900 + floor (_i / 6) * 1500, 0];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir (90 * floor (_i / 8));
	_u allowDamage false;
	_all pushBack _u;
	private _w = createVehicle ["Land_CncWall4_F", _start vectorAdd [12, 0, 0], [], 0, "CAN_COLLIDE"];
	_w setDir 90;
	_w setPosATL (_start vectorAdd [12, 0, 0]);
	_all pushBack _w;
	private _s = objNull;
	(group _u) setBehaviour (["AWARE", "COMBAT"] select ("contact" in _case));
	if ("contact" in _case) then {
		_s = [east, _start vectorAdd [0, 18, 0]] call BCT_spawnUnit;
		_s setPosATL (_start vectorAdd [0, 18, 0]);
		_s allowDamage false;
		_s setCaptive true;
		{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		_all pushBack _s;
	};
	_recs pushBack createHashMapFromArray [["u", _u], ["s", _s], ["arm", MX_arms select ((_i + _rotation) mod count MX_arms)], ["start", getPosASL _u], ["goal", _start vectorAdd [25, 0, 0]],
		["first", -1], ["still", 0], ["took", -1], ["wall", 0], ["pos", _start vectorAdd [25, 0, 0]], ["route", []], ["leg", 0], ["aim", []], ["at", 0], ["sent", []]];
};
sleep 4;
isNil {
	{
		private _u = _x get "u";
		private _s = _x get "s";
		private _goal = _x get "goal";
		private _from = getPosASL _u;
		if (!isNull _s) then { _s setCaptive false; (group _u) reveal [_s, 4]; [_u, _s, time + _window] call MX_stream };
		{ _u disableAI _x } forEach ["TARGET", "AUTOTARGET"];
		_u setUnitPosWeak "Up";
		_u forceSpeed 20;
		_x set ["boxes", [_u, (_from vectorAdd (AGLToASL _goal)) vectorMultiply 0.5, 22] call bcombat_fnc_hop_boxes_collect];
		_x set ["from", _from];
		_x set ["points", []];
		private _agent = calculatePath ["man", "CARELESS", ASLToATL _from, _goal];
		_agent setVariable ["bcombat_route_for", [_u, _x]];
		_agent addEventHandler ["PathCalculated", { _this call bcombat_fnc_route_on_path; }];
		private _arm = _x get "arm";
		if (_arm in ["domove", "direct"]) then { _u doMove _goal } else { doStop _u };
		if (_arm == "stopmoveto") then { _u moveTo _goal };
		if (_arm in ["anim", "animmove"]) then { _u disableAI "MOVE" };
		if (_arm in ["anim", "animpath"]) then { _u disableAI "PATH" };
		_x set ["t0", time];
		_x set ["last", time];
		_x set ["was", _from];
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u || { (_rec get "took") >= 0 }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _arm = _rec get "arm";
			private _t = time - (_rec get "t0");
			private _dt = time - (_rec get "last");
			_rec set ["last", time];
			private _p = getPosASL _u;
			if !([_u, _rec get "was", _p, 0, _rec get "boxes", true] call bcombat_fnc_hop_boxes_clear) then { _rec set ["wall", (_rec get "wall") + 1] };
			_rec set ["was", _p];
			if (_u distance2D (_rec get "goal") < 2.2) exitWith {
				_rec set ["took", _t];
				if ("anim" in _arm) then { _u playMoveNow "AmovPercMstpSrasWrflDnon"; _u enableAI "MOVE"; _u enableAI "PATH" };
				doStop _u;
			};
			if ((_rec get "first") < 0) then {
				if (_u distance2D (_rec get "start") >= 0.4) then { _rec set ["first", _t] };
			} else {
				if (vectorMagnitude velocity _u < 0.5) then { _rec set ["still", (_rec get "still") + _dt] };
			};
			if ((_rec get "route") isEqualTo []) then { _rec set ["route", _rec get "points"] };
			if (_arm in ["domove", "stopmoveto"] || { (_rec get "route") isEqualTo [] }) exitWith {};
			private _new = time >= (_rec get "at");
			if (_new) then { _rec set ["at", time + 0.1]; [_u, _rec] call bcombat_fnc_route_aim };
			private _aim = ASLToAGL (_rec get "aim");
			switch (_arm) do {
				case "direct"; case "stopdirect": { _u setDestination [_aim, "LEADER DIRECT", false] };
				case "stopslow": { if (_new) then { _u setDestination [_aim, "LEADER DIRECT", false] } };
				case "stoponce": { if ((_rec get "sent") isEqualTo [] || { (_rec get "sent") distance2D _aim > 2 }) then { _rec set ["sent", _aim]; _u setDestination [_aim, "LEADER DIRECT", false] } };
				case "stopaim": {
					private _route = _rec get "route";
					private _i = _rec getOrDefault ["node", 0];
					if (_i == 0 || { _i < count _route - 1 && { _u distance2D (_route select _i) < 2.5 } }) then { _i = _i + 1; _rec set ["node", _i]; _u moveTo ASLToATL (_route select _i) };
				};
				case "anim"; case "animmove"; case "animpath"; case "animfree": {
					if (animationState _u != "amovpercmrunsraswrfldf") then { if (time > (_rec getOrDefault ["play", 0])) then { _rec set ["play", time + 1]; _u playMoveNow "AmovPercMrunSrasWrflDf" } };
					private _off = (((_u getDir _aim) - getDir _u + 540) mod 360) - 180;
					private _step = 220 * _dt;
					_u setDir (getDir _u + ((_off max -_step) min _step));
				};
			};
		}, 0, _x] call CBA_fnc_addPerFrameHandler;
	} forEach _recs;
};
sleep _window;
{
	private _u = _x get "u";
	private _r = { (round (_this * 100)) / 100 };
	[["arm", _x get "arm"], ["first", (_x get "first") call _r], ["still", (_x get "still") call _r], ["took", (_x get "took") call _r], ["wall", _x get "wall"], ["fps", round diag_fps],
		["cmd", currentCommand _u], ["mode", (expectedDestination _u) select 1], ["left", (_u distance2D (_x get "goal")) call _r]] call MX_row;
} forEach _recs;
[_all] call BCT_cleanup;
true
