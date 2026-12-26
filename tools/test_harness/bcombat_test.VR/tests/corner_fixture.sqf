// Soldiers in cover holds near a corner, each in a walled lane of his own, with an enemy 40 m off along the far face who
// does nothing and cannot be hurt. They know him by a report, as from their leader, and have not seen him.
// params [[ [label, kind, mirror, combat mode, seconds of the hold], ... ], first site]
// Returns the lanes, each a HashMap: "label", "origin", "mirror", "u", "e", "hits" (rounds of his that struck the enemy),
// "rounds" (all he fired), "hidden" (those he fired while seated and hidden), "things".
// "begin" on the array's owner is separate: BCT_cornerHold starts the holds, so that a test can set switches first.
params ["_cases", ["_site", [4000, 5200, 0]], ["_range", 40]];
call compile preprocessFileLineNumbers "tests\corner_helpers.sqf";
private _lanes = [];
{
	_x params ["_label", ["_kind", "corner"], ["_mirror", 1], ["_mode", "YELLOW"], ["_seconds", 40]];
	private _origin = _site vectorAdd [45 * (_forEachIndex mod 12), 150 * floor (_forEachIndex / 12), 0];
	private _things = ([_kind, _origin, _mirror] call BCT_cornerBuild) + ([_origin, _range] call BCT_cornerScreen);
	private _from = [_origin, _mirror, -1.1, -1.7] call BCT_cornerAt;
	private _where = [_origin, _mirror, [2, 1] select (_kind == "wall"), _range] call BCT_cornerAt;
	private _u = [west, ASLToATL _from] call BCT_spawnUnit;
	private _e = [east, ASLToATL _where] call BCT_spawnUnit;
	{
		private _man = _x;
		{ _man removeMagazines _x; } forEach (magazines _man select {
			_x isKindOf ["SmokeShell", configFile >> "CfgMagazines"] || { _x isKindOf ["HandGrenade", configFile >> "CfgMagazines"] }
		});
		_man allowDamage false;
		_man allowFleeing 0;
		_man setPosASL ([_from, _where] select _forEachIndex);
		_man setDir ([0, 180] select _forEachIndex);
	} forEach [_u, _e];
	{ _e disableAI _x; } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM", "COVER", "SUPPRESSION", "AUTOCOMBAT"];
	_e setUnitPos "UP";
	(group _e) setCombatMode "BLUE";
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_u setVariable ["bcombat_disposition", 0.5];
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	doStop _u;
	private _lane = createHashMapFromArray [["label", _label], ["origin", _origin], ["mirror", _mirror], ["mode", _mode], ["seconds", _seconds],
		["u", _u], ["e", _e], ["hits", 0], ["rounds", 0], ["hidden", 0], ["things", _things]];
	_u setVariable ["BCT_lane", _lane];
	_e setVariable ["BCT_lane", _lane];
	_u addEventHandler ["Fired", {
		params ["_unit", "_weapon"];
		private _lane = _unit getVariable "BCT_lane";
		_unit setAmmo [_weapon, 30];
		_lane set ["rounds", (_lane get "rounds") + 1];
		// Another enemy who has him in view takes the hold off his fire.
		private _open = (_unit getVariable ["bcombat_corner", createHashMap]) getOrDefault ["open", false];
		if (!_open && { ([_unit] call bcombat_fnc_corner_state) in ["hold", "wait"] }) then { _lane set ["hidden", (_lane get "hidden") + 1]; };
	}];
	// One round strikes several parts. Only his own count.
	_e addEventHandler ["HitPart", {
		(_this select 0) params ["_target", "_shooter", "_bullet"];
		private _lane = _target getVariable "BCT_lane";
		if (_shooter != (_lane get "u") || { _bullet getVariable ["BCT_struck", false] }) exitWith {};
		_bullet setVariable ["BCT_struck", true];
		_lane set ["hits", (_lane get "hits") + 1];
	}];
	_lanes pushBack _lane;
} forEach _cases;

// The hold as a run to cover under fire leaves it, and leave to fire. Unscheduled for all lanes at once.
BCT_cornerHold = {
	params ["_lane"];
	private _u = _lane get "u";
	private _e = _lane get "e";
	private _at = getPosATL _u;
	_u reveal [_e, 4];
	[_u, _at, "incoming fire", -1] call bcombat_fnc_cover_begin;
	[_u, leader _u, _at, []] call bcombat_fnc_cover_claim_move;
	[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
	[_u] call bcombat_fnc_cover_end_move;
	[_u, time + (_lane get "seconds"), time + (_lane get "seconds"), 4, _e] call bcombat_fnc_cover_hold_begin;
	(group _u) setCombatMode (_lane get "mode");
	_lane set ["record", _u getVariable "bcombat_corner"];
	_lane set ["heldAt", time];
};
BCT_cornerState = {
	params ["_lane"];
	private _u = _lane get "u";
	private _r = _lane getOrDefault ["record", createHashMap];
	format ["%1: state %2, why '%3', seats %4, turns %5, rounds %6, hits %7, hidden %8, at %9, %10, command %11, result '%12'", _lane get "label",
		_r getOrDefault ["state", "none"], _r getOrDefault ["why", ""], _r getOrDefault ["seats", 0], _r getOrDefault ["turns", 0],
		_lane get "rounds", _lane get "hits", _lane get "hidden",
		([_lane get "origin", _lane get "mirror", getPosASL _u] call BCT_cornerRel) apply { _x toFixed 2 }, animationState _u, currentCommand _u, _r getOrDefault ["result", ""]]
};
_lanes
