// What the corner routine (lib/corner.sqf, dev feature Body) leaves alone or gives back when somebody else has a word in it. Each soldier
// holds cover near the corner of a house as in test_corner, and something happens to him in a state of the routine.
//   H1: A short moveTo while he only knows of the corner. He is not sent to it, and the way is carried out as without the routine
//       ("control").
//   H2: A waypoint whose area ends elsewhere, while he is out: he stays where he is, no step back is begun. If the area holds his place
//       behind the corner but not the one he comes out to, he goes home and that was the last turn.
//   H3: Captive in a lean: the routine's task goes in the same frame, no command is given on him, and once free he comes out of the lean.
//   H4: A fire task takes him: his kneel is given back before it begins.
//   H5: A TARGET lock while he is out, lifted before he is home: his fire is not held on the way, and the routine is over at home.
//   H6: A burst of suppressive fire that he has begun while somebody had him in view is not cut off when nobody has.
//   H7: A lean that has no room any more is left out of the comparison. If waiting beats the step he waits.
//   H8: His claims to the two places go with the routine. The hold's own on the same place stays, and claims made twice do not add up.
//   H9: An enemy who has him in view opens his fire also when more enemies than one look can ask are nearer, and it stays open.
private _names = ["bcombat_dev_body", "bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_grenades", "bcombat_allow_halt_cover", "bcombat_fnc_corner_weigh", "bcombat_fnc_corner_lean_free_now"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;

private _cases = [["short"], ["control"], ["area", "corner", -1], ["areaOut"], ["captive"], ["preempt", "corner", -1], ["target"], ["burst"], ["blocked", "corner", -1], ["claims"], ["many"]];
private _lanes = [_cases, [3200, 5900, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
private _of = { private _name = _this; _lanes select (_lanes findIf { (_x get "label") == _name }) };
{
	_all append ([_x get "u", _x get "e"] + (_x get "things"));
	[[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
} forEach _lanes;

private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, "every soldier kneels under his STOP"] call BCT_assertTrue;

// H9: nine who lie beside the house where it hides them, and one farther off in the open on his flank. The holder may have
// moved half a metre back from the edge when he is asked, so the angle to the one on the flank is wide.
private _many = "many" call _of;
private _crowd = [];
for "_i" from 0 to 9 do {
	private _at = ([_many get "origin", 1] + ([[-6.5, 4 + 0.4 * _i], [9.3, 3]] select (_i == 9))) call BCT_cornerAt;
	private _man = [east, ASLToATL _at] call BCT_spawnUnit;
	_man disableAI "ALL";
	_man allowDamage false;
	(group _man) setCombatMode "BLUE";
	_man setPosASL _at;
	_man setUnitPos (["DOWN", "UP"] select (_i == 9));
	_crowd pushBack _man;
};
_all append _crowd;

BCT_handoverReal = [bcombat_fnc_corner_weigh, bcombat_fnc_corner_lean_free_now];
bcombat_fnc_corner_weigh = {
	private _is = _this call (BCT_handoverReal select 0);
	params ["_r", "_unit"];
	if (((_unit getVariable "BCT_lane") get "label") != "blocked" || { (_r get "state") != "hold" }) exitWith { _is };
	// Fresh sight, right side, suppression 55, disposition 0.4, by bcombat_fnc_corner_choice.
	_r set ["weighed", (_r getOrDefault ["weighed", 0]) + 1];
	["lean", [["wait", 19.60], ["step", 19.53], ["lean", 19.63]]]
};
bcombat_fnc_corner_lean_free_now = {
	params ["", "_unit"];
	((_unit getVariable "BCT_lane") get "label") != "blocked" && { _this call (BCT_handoverReal select 1) }
};
isNil {
	{
		private _u = _x get "u";
		_u setUnitPosWeak "AUTO";
		_u setVariable ["bcombat_stance", nil];
		if (_x isEqualRef _many) then { { _u reveal [_x, 4]; } forEach _crowd; };
		[_x] call BCT_cornerHold;
	} forEach _lanes;
};

private _area = {
	params ["_u", "_at", "_radius"];
	private _wp = (group _u) addWaypoint [ASLToATL _at, -1];
	_wp setWaypointType "HOLD";
	_wp setWaypointCompletionRadius _radius;
	(group _u) setCurrentWaypoint _wp;
};
private _eye = [{
	params ["_args"];
	_args params ["_lanes", "_area"];
	{
		private _lane = _x;
		private _u = _lane get "u";
		private _r = _lane get "record";
		private _label = _lane get "label";
		private _state = [_u] call bcombat_fnc_corner_state;
		private _offer = _r get "offer";
		if (_label in ["area", "areaOut", "target"] && { _state in ["wait", "seat", "hold"] }) then { _offer set ["lean", false]; };
		if (_label == "burst" && { _state == "hold" }) then { _r set ["turnAt", time + 60]; };
		if !("acted" in _lane) then {
			private _now = switch (_label) do {
				case "short"; case "control": { _state == "watch" };
				case "area"; case "areaOut"; case "target": { _state == "fire" };
				case "captive": { _state == "fire" && { (_r get "method") == "lean" } };
				case "preempt": { _state == "hold" && { _r get "stance" } };
				case "burst": { _state == "hold" && { [_u] call bcombat_fnc_corner_down } };
				case "claims": { _state == "hold" };
				default { false };
			};
			if (!_now) exitWith {};
			_lane set ["acted", time];
			_lane set ["from", getPosASL _u];
			switch (_label) do {
				case "short"; case "control": {
					_lane set ["seats", _r get "seats"];
					if (_label == "control") then { [_r, "control"] call bcombat_fnc_corner_end; };
					private _goal = _u getRelPos [2.5, 180];
					_lane set ["goal", _goal];
					_u moveTo _goal;
				};
				case "area": { [_u, (getPosASL _u) vectorAdd [0, -50, 0], 5] call _area; };
				case "areaOut": {
					private _in = vectorNormalized ((_offer get "anchor") vectorDiff (_offer get "out"));
					[_u, (_offer get "anchor") vectorAdd (_in vectorMultiply 20), 20.3] call _area;
				};
				case "captive": { _u setCaptive true; };
				case "target": { _u disableAI "TARGET"; };
				case "preempt": {
					private _taken = [_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_lane get "e", 2]] call bcombat_fnc_task_set;
					_lane set ["handed", [_taken, [_u] call bcombat_fnc_corner_state, _r get "stance", (_u getVariable ["bcombat_stance", ""]) == "Middle" && { !([_u] call bcombat_fnc_suppression_is_active) }]];
				};
				case "burst": { _u setVariable ["bcombat_lof_suppress_until", time + 2]; };
				case "claims": {
					private _anchor = _offer get "anchor";
					private _count = { count (((group _u) getVariable ["bcombat_cover_blacklist", []]) select { (_x select 2) == _u && { (_x select 0) distance2D _anchor < 0.1 } }) };
					[_u] call bcombat_fnc_cover_blacklist_release;
					[_u, ASLToAGL _anchor, 60, true] call bcombat_fnc_cover_blacklist_add;
					private _counts = [call _count];
					{ [_r, _u] call bcombat_fnc_corner_reserve; } forEach [1, 2];
					_counts pushBack (call _count);
					[_r, _u] call bcombat_fnc_corner_unreserve;
					_counts pushBack (call _count);
					_lane set ["counts", _counts];
				};
			};
			continue;
		};
		private _since = time - (_lane get "acted");
		if ("goal" in _lane) then { _lane set ["nearest", (_lane getOrDefault ["nearest", 99]) min (_u distance2D (_lane get "goal"))]; };
		if (_label == "area" && { _state in ["back", "fix"] } && { ((_u getVariable ["bcombat_step", createHashMap]) getOrDefault ["orderAt", -1]) >= 0 }) then { _lane set ["strode", true]; };
		if (_label in ["target", "areaOut"] && { _state in ["back", "fix"] }) then {
			_lane set ["backed", true];
			if ([_u] call bcombat_fnc_corner_down) then { _lane set ["held", true]; };
			_u enableAI "TARGET";
		};
		if (_label == "burst" && { _since < 1.9 } && { [_u] call bcombat_fnc_corner_down }) then { _lane set ["cut", true]; };
		if (_label == "burst" && { _since > 2.1 } && { [_u] call bcombat_fnc_corner_down }) then { _lane set ["again", true]; };
		if ("result" in _r && { !("ended" in _lane) }) then {
			_lane set ["ended", [_since, [_u] call bcombat_fnc_task_get_name, _u distance2D (_offer getOrDefault ["anchor", [0, 0, 0]])]];
			if (_label == "captive") then { [_u] call bcombat_fnc_lean_guard; };
		};
	} forEach _lanes;
}, 0, [_lanes, _area]] call CBA_fnc_addPerFrameHandler;

// H9, asked by itself, so that the turns do not come into it.
private _views = [];
private _known = 0;
sleep 1;
isNil {
	private _u = _many get "u";
	private _r = _many get "record";
	private _first = [];
	_known = count ((_u targets [true, 400, [], bcombat_initiative_memory_seconds]) arrayIntersect _crowd);
	private _was = _r get "state";
	{ _r set _x; } forEach [["state", "seat"], ["viewer", objNull], ["skip", 0]];
	for "_i" from 1 to 6 do { _views pushBack ([_r, _u] call bcombat_fnc_corner_in_view); };
	_r set ["state", _was];
};
private _seen = ([_many get "u", getPosASL (_many get "u"), objNull, [_crowd select 9]] call bcombat_fnc_corner_viewers) apply { _crowd find (_x select 0) };

private _flank = {
	private _u = _many get "u";
	private _raw = _u targetKnowledge (_crowd select 9);
	format ["%1, he stands at %2, knows %3, placed %4, rays blocked %5", _seen, [_many get "origin", 1, getPosASL _u] call BCT_cornerRel, _raw,
		count ([_u, [_crowd select 9], 1, true] call bcombat_fnc_corner_threats), [getPosASL _u, _raw select 6, _u, _crowd select 9] call bcombat_fnc_corner_hidden]
};
private _flankSaid = call _flank;
private _by = time + 32;
[{ time > _by || { _lanes findIf { !((_x get "label") in ["blocked", "many"]) && { !("acted" in _x) || { time - (_x get "acted") < 7 } } } < 0 } }, 34, 0.1] call BCT_waitUntil;
[_eye] call CBA_fnc_removePerFrameHandler;
private _show = { format ["%1, acted %2, ended %3", [_this] call BCT_cornerState, _this getOrDefault ["acted", -1], _this getOrDefault ["ended", []]] };
{ diag_log text ("[BCT_CORNER] handover: " + (_x call _show)); } forEach _lanes;
{ if !((_x get "label") in ["blocked", "many"]) then { ["acted" in _x, "fixture, it came in its moment: " + (_x call _show)] call BCT_assertTrue; }; } forEach _lanes;

// --- H1 ---
private _short = "short" call _of;
private _control = "control" call _of;
private _left = [_short, _control] apply { (_x get "u") distance2D (_x getOrDefault ["goal", [0, 0, 0]]) };
[((_short get "record") get "seats"), _short getOrDefault ["seats", -1], "H1 he is not sent to the corner. " + (_short call _show)] call BCT_assertEqual;
[selectMax _left < 1.2, format ["H1 he ends %1 m from where he was sent, without the routine %2 m", _left select 0, _left select 1]] call BCT_assertTrue;

// --- H2, H5 ---
{
	_x params ["_label", "_result", "_near"];
	private _lane = _label call _of;
	(_lane getOrDefault ["ended", [99, "", 99]]) params ["", "", "_off"];
	[(_lane get "record") getOrDefault ["result", ""], _result, "H2, H5 how it ended: " + (_lane call _show)] call BCT_assertEqual;
	if (_near) then {
		[_off < 0.45, "H2, H5 at home. " + (_lane call _show)] call BCT_assertTrue;
		[[_lane getOrDefault ["backed", false], _lane getOrDefault ["held", false]], [true, false], "H2, H5 he goes home with his fire his own. " + (_lane call _show)] call BCT_assertEqual;
	};
} forEach [["area", "out of bounds", false], ["areaOut", "out of bounds", true], ["target", "target lock", true]];
[("area" call _of) getOrDefault ["strode", false], false, "H2 no step back to a place his orders forbid"] call BCT_assertEqual;

// --- H3 ---
private _taken = "captive" call _of;
private _body = _taken get "u";
[(_taken getOrDefault ["ended", [0, "none"]]) select 1, "", "H3 the routine's task goes with it"] call BCT_assertEqual;
private _commands = { ((_body getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "lean" }) apply { _x select 2 } };
[(call _commands) - ["deferred"], [], "H3 no lean command on a captive. " + (_taken call _show)] call BCT_assertEqual;
_body setCaptive false;
[[{ !([animationState _body] call bcombat_fnc_lean_adjusted) && { (_body getVariable ["bcombat_lean", []]) isEqualTo [] } }, bcombat_features_clock + 3, 0.1] call BCT_waitUntil,
	format ["H3 free again he comes out of the lean (%1, %2)", animationState _body, call _commands]] call BCT_assertTrue;

// --- H4, H6, H7, H8, H9 ---
[("preempt" call _of) getOrDefault ["handed", []], [true, "away", false, false], "H4 [taken, state, kneel the routine's, kneel left]"] call BCT_assertEqual;
private _burst = "burst" call _of;
[[_burst getOrDefault ["cut", false], _burst getOrDefault ["again", false]], [false, true], "H6 [cut off, held again afterwards]"] call BCT_assertEqual;
private _blocked = "blocked" call _of;
[((_blocked get "record") getOrDefault ["weighed", 0]) >= 2 && { ((_blocked get "record") get "turns") == 0 } && { !("outAt" in (_blocked get "record")) },
	format ["H7 he waits, asked %1 times. %2", (_blocked get "record") getOrDefault ["weighed", 0], _blocked call _show]] call BCT_assertTrue;
[("claims" call _of) getOrDefault ["counts", []], [1, 2, 1], "H8 claims to his place: the hold's, with the routine's made twice, after they went"] call BCT_assertEqual;
[_known, 10, "H9 fixture, he knows them all"] call BCT_assertEqual;
[9 in _seen, format ["H9 fixture, the one on his flank has him in view: %1", _flankSaid]] call BCT_assertTrue;
[(_views find true) >= 0 && { !(false in (_views select [_views find true, 99])) }, format ["H9 found within a few looks and not lost again: %1", _views]] call BCT_assertTrue;

[_all] call BCT_cleanup;
reverse _saved;
{ missionNamespace setVariable _x; } forEach _saved;
BCT_handoverReal = nil;
bcombat_player_positions_until = -1;
