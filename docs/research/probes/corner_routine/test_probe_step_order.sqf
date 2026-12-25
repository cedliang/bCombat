// An order given in the middle of a step, just before or just after the step's own look at him in the same frame
// (docs/plans/corner_routine.md#the-merged-build). Nobody shoots and nobody is seen.
//   [CSO] [when in the step, "before" or "after" its look, "doMove" or "moveTo", result of the step, what he read as a frame later: command, mode, metres
//         from his place to where he is bound; the same 0.5 s later; metres gone after 6 s]
private _saved = [bcombat_dev_body, bcombat_degradation_distance];
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
private _lanes = [];
{
	private _when = _x;
	{
		private _side = _x;
		{
			private _how = _x;
			for "_i" from 1 to 6 do {
				private _n = count _lanes;
				private _at = [1200 + 40 * (_n mod 24), 5200 + 60 * floor (_n / 24), 0];
				private _u = [west, _at] call BCT_spawnUnit;
				_u setPosATL _at;
				_u setDir 0;
				_u allowFleeing 0;
				(group _u) setBehaviour "COMBAT";
				_u setUnitPosWeak "Middle";
				_u setVariable ["bcombat_stance", "Middle"];
				doStop _u;
				private _l = createHashMapFromArray [["u", _u], ["when", _when], ["side", _side], ["how", _how], ["at", -1], ["frame", -1], ["first", []], ["then", []], ["gone", -1]];
				_u setVariable ["CS_l", _l];
				_lanes pushBack _l;
			};
		} forEach ["doMove", "moveTo"];
	} forEach ["before", "after"];
} forEach ["turn", "asked", "walking", "stopping"];
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
[{ _lanes findIf { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } < 0 }, 14] call BCT_waitUntil;
CS_read = {
	params ["_u"];
	(expectedDestination _u) params ["_to", "_mode"];
	[currentCommand _u, _mode, parseNumber ((_u distance2D _to) toFixed 1)]
};
CS_order = {
	params ["_step", "_side"];
	private _u = _step get "unit";
	private _l = _u getVariable ["CS_l", createHashMap];
	if (count _l == 0 || { (_l get "at") >= 0 } || { (_l get "side") != _side }) exitWith {};
	private _phase = switch (true) do {
		case ((_step get "stopAt") >= 0): { "stopping" };
		case ((_step get "shownAt") >= 0): { "walking" };
		case ((_step get "orderAt") >= 0): { "asked" };
		default { "turn" };
	};
	if (_phase != (_l get "when")) exitWith {};
	_l set ["at", time];
	_l set ["frame", diag_frameNo];
	_l set ["from", getPosASL _u];
	private _to = _u getRelPos [25, 180];
	if ((_l get "how") == "doMove") then { _u doMove _to; } else { _u moveTo _to; };
};
CS_was = bcombat_fnc_step_tick;
bcombat_fnc_step_tick = { private _s = _this; [_s, "before"] call CS_order; _s call CS_was; [_s, "after"] call CS_order; };
isNil {
	{
		private _u = _x get "u";
		private _here = getPosATL _u;
		[_u, _here, "incoming fire", -1] call bcombat_fnc_cover_begin;
		[_u, leader _u, _here, []] call bcombat_fnc_cover_claim_move;
		[_u, "move", ["STOP", _here]] call bcombat_fnc_owner_note_issued;
		[_u] call bcombat_fnc_cover_end_move;
		[_u, time + 40, time + 40, 4, objNull] call bcombat_fnc_cover_hold_begin;
		[_u, "probe"] call bcombat_fnc_corner_release;
		private _mark = AGLToASL (_u getRelPos [0.9, 90]);
		_mark set [2, getTerrainHeightASL _mark];
		_x set ["step", [_u, _mark, [0, 60] select ((_x get "when") == "turn"), createHashMapFromArray [["boxes", false], ["pose", "Middle"]]] call bcombat_fnc_step_start];
	} forEach _lanes;
};
private _until = time + 12;
while { time < _until } do {
	isNil {
		{
			private _u = _x get "u";
			private _at = _x get "at";
			if (_at >= 0) then {
				if ((_x get "first") isEqualTo [] && { diag_frameNo > (_x get "frame") }) then { _x set ["first", [_u] call CS_read]; };
				if ((_x get "then") isEqualTo [] && { time > _at + 0.5 }) then { _x set ["then", [_u] call CS_read]; };
				if ((_x get "gone") < 0 && { time > _at + 6 }) then { _x set ["gone", parseNumber ((_u distance2D (_x get "from")) toFixed 1)]; };
			};
		} forEach _lanes;
	};
	sleep 0.01;
};
bcombat_fnc_step_tick = CS_was;
{ diag_log text format ["[CSO] %1", str [_x get "when", _x get "side", _x get "how", (_x get "step") get "result", _x get "first", _x get "then", _x get "gone"]]; } forEach _lanes;
[_lanes apply { _x get "u" }] call BCT_cleanup;
bcombat_dev_body = _saved select 0;
bcombat_degradation_distance = _saved select 1;
bcombat_player_positions_until = -1;
[true, "probe"] call BCT_assertTrue;
