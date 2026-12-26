// Where a run to cover leaves a soldier, and what the corner routine makes of that place (docs/plans/corner_routine.md#the-merged-build).
// Lanes as in bench_corner: he stands in the open past the corner of a house or the end of a wall, an enemy 50 m off along its far face
// fires at him, and he chooses his cover and goes there by the mod's own decisions. When he holds, the enemy stops firing. Half the
// lanes may not dash and walk. In half of either the two parts that decide where he stops are off: the walk whose goal lies past the spot
// and the last stride chosen for a hidden stop. The coin between them falls anew in every mission.
//   [CMT] [1 if the spot was given to him, his cover: [why he went, its class, was it against this enemy, where he took him to be], arm (1 both parts on), "walk" or "run" as asked, "dash" or "walk" as done, "corner" or "wall", side, start in the lane;
//         seconds until he holds, his place then, a second later: [metres inside the edge, metres behind the face, share of him the enemy
//         sees, are both shoulders hidden]; the spot he had chosen in the lane; was his walk's goal past the spot, or did he run one stride more; looks for a corner, seconds from
//         the hold until one was found, its place, why none; seconds until he set off for it, was seated, came out; how far he had to go; the
//         most of him seen on the way there, seconds of that with anything seen, seen when seated, the most in the ten seconds after when hidden;
//         why the routine did not send him, last state, result]
// The lane's frame: the foot of the edge is the origin, x runs towards the open side, the face lies at y = 0, he behind it.
private _names = ["bcombat_dev_body", "bcombat_dev_cover", "bcombat_degradation_distance", "bcombat_allow_grenades", "bcombat_allow_smoke_grenades"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_dev_body = true;
bcombat_dev_cover = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_smoke_grenades = false;
call compile preprocessFileLineNumbers "tests\corner_helpers.sqf";
CM_was = [bcombat_fnc_hop_eligibility, bcombat_fnc_cover_walk_goal, bcombat_fnc_hop_run_on];
bcombat_fnc_hop_eligibility = { if ((_this select 0) getVariable ["CM_walks", false]) exitWith { ["disabled"] }; _this call (CM_was select 0) };
CM_note = { params ["_u", "_did"]; if (_did) then { (_u getVariable ["CM_l", createHashMap]) set ["on", true]; }; };
bcombat_fnc_cover_walk_goal = {
	if ((_this select 0) getVariable ["CM_off", false]) exitWith { [] };
	private _to = _this call (CM_was select 1);
	[_this select 0, _to isNotEqualTo []] call CM_note;
	_to
};
bcombat_fnc_hop_run_on = {
	if ((_this select 0) getVariable ["CM_off", false]) exitWith { false };
	private _more = _this call (CM_was select 2);
	[_this select 0, _more] call CM_note;
	_more
};
CM_range = 50;
CM_shown = {
	params ["_u", "_e"];
	private _eye = eyePos _e;
	({ (lineIntersectsSurfaces [_eye, _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]), _u, _e, true, 1, "FIRE", "GEOM"]) isEqualTo [] } count ["pelvis", "spine3", "head"]) / 3
};
CM_place = {
	params ["_l"];
	private _u = _l get "u";
	private _e = _l get "e";
	(([_l get "origin", _l get "side", getPosASL _u] call BCT_cornerRel) apply { parseNumber ((-_x) toFixed 2) })
		+ [parseNumber (([_u, _e] call CM_shown) toFixed 2), parseNumber ([_u, getPosASL _u, eyePos _e, _e] call bcombat_fnc_cover_shoulders_hidden)]
};
CM_rel = { params ["_l", "_at"]; ([_l get "origin", _l get "side", _at] call BCT_cornerRel) apply { parseNumber ((-_x) toFixed 2) } };
private _all = [];
private _lanes = [];
private _coin = floor random 2;
// In half the missions he does not choose: he is sent to a spot just inside the edge, from the open side, and the enemy never fires.
private _given = random 1 < 0.5;
{
	private _way = _x;
	{
		private _kind = _x;
		{
			private _side = _x;
			{
				private _n = count _lanes;
				private _origin = [1200 + 45 * (_n mod 16), 5000 + 500 * floor (_n / 16), 0];
				_all append ([_kind, _origin, _side] call BCT_cornerBuild);
				_all append ([_origin, CM_range] call BCT_cornerScreen);
				private _man = {
					params ["_who", "_x", "_y", "_dir", ["_group", grpNull]];
					private _at = ASLToATL ([_origin, _side, _x, _y] call BCT_cornerAt);
					private _u = if (isNull _group) then { [_who, _at] call BCT_spawnUnit } else { _group createUnit ["B_Soldier_F", _at, [], 0, "CAN_COLLIDE"] };
					_u setPosATL _at;
					_u setDir _dir;
					_u allowDamage false;
					_u allowFleeing 0;
					{ if (_x call BIS_fnc_isThrowable) then { _u removeMagazines _x } } forEach (magazines _u arrayIntersect magazines _u);
					_all pushBack _u;
					_u
				};
				private _start = [_x, [6.5, -1.6]] select _given;
				private _spot = [[], [-0.35 - 0.2 * _forEachIndex, -0.85]] select _given;
				private _u = [west] + _start + [0] call _man;
				private _e = [east, 2, CM_range, 180] call _man;
				{ _x disableAI "PATH"; } forEach [_u, _e];
				_e setUnitPos "UP";
				(group _e) setBehaviour "COMBAT";
				(group _e) setCombatMode "BLUE";
				private _chief = [west, -3, -14, 0, group _u] call _man;
				(group _u) selectLeader _chief;
				_chief disableAI "PATH";
				(group _u) enableAttack false;
				(group _u) setBehaviour "COMBAT";
				(group _u) setCombatMode "BLUE";
				private _arm = (_n + floor (_n / 4) + floor (_n / 8) + floor (_n / 16) + _coin) mod 2;
				_u setVariable ["CM_walks", _way == "walk"];
				_u setVariable ["CM_off", _arm == 0];
				private _l = createHashMapFromArray [["u", _u], ["e", _e], ["origin", _origin], ["side", _side], ["kind", _kind], ["way", _way], ["arm", _arm], ["start", _start], ["hold", -1], ["at", []], ["later", []], ["given", _spot], ["cover", []],
					["spot", []], ["found", -1], ["anchor", []], ["go", -1], ["seated", -1], ["out", -1], ["far", -1], ["most", 0], ["open", 0], ["shown", -1], ["after", 0], ["last", ""], ["asks", 0], ["result", ""], ["why", ""], ["barred", []]];
				_u setVariable ["CM_l", _l];
				_lanes pushBack _l;
			} forEach [[4, -4], [5, -2.5], [6, -4], [3, -5]];
		} forEach [1, -1];
	} forEach ["corner", "wall"];
} forEach ["walk", "run"];
[(_all select { _x isKindOf "CAManBase" }) findIf { !([_x] call BCT_waitUnitInit) } < 0, "all soldiers initialized"] call BCT_assertTrue;
sleep 3;
private _zero = time;
isNil {
	{
		(_x get "u") enableAI "PATH";
		(group (_x get "u")) setCombatMode "YELLOW";
		(group (_x get "e")) setCombatMode "RED";
		(_x get "e") reveal [_x get "u", 4];
		(group (_x get "u")) reveal [_x get "e", 4];
	} forEach _lanes;
	if (_given) then {
		{
			private _u = _x get "u";
			private _e = _x get "e";
			(group _e) setCombatMode "BLUE";
			private _to = ASLToATL (([_x get "origin", _x get "side"] + (_x get "given")) call BCT_cornerAt);
			private _meta = createHashMapFromArray [["threatASL", eyePos _e], ["class", "hard"], ["height", "high"]];
			[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_to, objNull, 2, _meta], _e, "incoming fire"]] call bcombat_fnc_task_set;
		} forEach _lanes;
	};
};
CM_tick = {
	params ["_l", "_zero"];
	private _u = _l get "u";
	private _e = _l get "e";
	if ((_l get "hold") < 0) exitWith {
		private _task = _u getVariable ["bcombat_task", []];
		if ((_task param [1, ""]) == "bcombat_fnc_task_move_to_cover" || { ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }) then {
			(_task param [3, []]) params [["_cover", []], ["_threat", objNull], ["_trigger", ""]];
			private _to = _cover param [0, []];
			private _meta = _cover param [3, createHashMap];
			if (_meta isEqualType createHashMap) then {
				private _from = _meta getOrDefault ["threatASL", []];
				_l set ["cover", [_trigger, typeOf (_cover param [1, objNull]), _threat isEqualTo _e, if (_from isEqualTo []) then { [] } else { ([_l, _from] call CM_rel) + [(_from select 2) toFixed 1] }]];
			};
			if (_to isEqualType [] && { count _to == 3 }) then { _l set ["spot", [_l, _to] call CM_rel]; };
		};
		if !([_u] call bcombat_fnc_cover_at_hold && { count ([_u] call bcombat_fnc_cover_hold) >= 5 }) exitWith {};
		_l set ["hold", time];
		_l set ["at", [_l] call CM_place];
		_e disableAI "FIREWEAPON";
		_l set ["r", _u getVariable ["bcombat_corner", createHashMap]];
		private _log = str ([_u] call BCT_ownerEntries);
		_l set ["dash", "direct hop" in _log];
	};
	private _since = time - (_l get "hold");
	if (_since >= 1 && { (_l get "later") isEqualTo [] }) then { _l set ["later", [_l] call CM_place]; };
	private _r = _l get "r";
	private _state = _r getOrDefault ["state", ""];
	_l set ["last", _state];
	_l set ["asks", _r getOrDefault ["asks", 0]];
	private _why = _r getOrDefault ["why", ""];
	if (_why != "" && { (_l get "seated") < 0 }) then { (_l get "barred") pushBackUnique _why; };
	if ((_l get "found") < 0 && { "anchor" in (_r getOrDefault ["offer", createHashMap]) }) then {
		_l set ["found", _since];
		_l set ["anchor", [_l, (_r get "offer") get "anchor"] call CM_rel];
	};
	if (_state in ["wait", "seat"] && { (_l get "seated") < 0 }) then {
		if ((_l get "go") < 0) then { _l set ["go", _since]; _l set ["far", _u distance2D ((_r get "offer") get "anchor")]; };
		private _shown = [_u, _e] call CM_shown;
		_l set ["most", (_l get "most") max _shown];
		if (_shown > 0) then { _l set ["open", (_l get "open") + (time - (_l getOrDefault ["tick", time]))]; };
	};
	if (_state in ["hold", "out", "fire", "back", "fix"] && { (_l get "seated") < 0 }) then { _l set ["seated", _since]; _l set ["shown", [_u, _e] call CM_shown]; };
	if (_state in ["out", "fire"] && { (_l get "out") < 0 }) then { _l set ["out", _since]; };
	if (_state == "hold" && { _since < (_l get "seated") + 10 }) then { _l set ["after", (_l get "after") max ([_u, _e] call CM_shown)]; };
	_l set ["tick", time];
};
private _until = _zero + 45;
while { time < _until } do {
	isNil { { [_x, _zero] call CM_tick; } forEach _lanes; };
	sleep 0.05;
};
{
	private _u = _x get "u";
	private _dash = _x getOrDefault ["dash", false];
	private _on = _x getOrDefault ["on", false];
	private _sec = { parseNumber (_this toFixed 2) };
	private _line = [parseNumber _given, _x get "cover", _x get "arm", _x get "way", ["walk", "dash"] select _dash, _x get "kind", _x get "side", _x get "start",
		if ((_x get "hold") < 0) then { -1 } else { ((_x get "hold") - _zero) call _sec }, _x get "at", _x get "later", _x get "spot", _on,
		_x get "asks", (_x get "found") call _sec, _x get "anchor", _x get "barred", (_x get "go") call _sec, (_x get "seated") call _sec, (_x get "out") call _sec, (_x get "far") call _sec,
		(_x get "most") call _sec, (_x get "open") call _sec, (_x get "shown") call _sec, (_x get "after") call _sec, _x get "last", (_x getOrDefault ["r", createHashMap]) getOrDefault ["result", ""]];
	diag_log text format ["[CMT] %1", str _line];
} forEach _lanes;
[_all] call BCT_cleanup;
{ _x params ["_name", "_value"]; missionNamespace setVariable [_name, _value]; } forEach _saved;
CM_was params ["_a", "_b", "_c"];
bcombat_fnc_hop_eligibility = _a;
bcombat_fnc_cover_walk_goal = _b;
bcombat_fnc_hop_run_on = _c;
bcombat_player_positions_until = -1;
[true, "probe"] call BCT_assertTrue;
