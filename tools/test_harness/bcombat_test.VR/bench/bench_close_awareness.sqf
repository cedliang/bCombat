// Settings trials. Each fresh pair has two measured openings separated by a screen.
// Never seed first contact. The heard lane receives one event before the opening.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["off_off", 14, 4, false, false, false],
	["boost_only", 14, 4, true, false, false],
	["scan_only", 14, 4, false, true, false],
	["both", 14, 4, true, true, false],
	["off_off_mobile", 14, 4, false, false, true],
	["boost_only_mobile", 14, 4, true, false, true],
	["scan_only_mobile", 14, 4, false, true, true],
	["both_mobile", 14, 4, true, true, true],
	["no_chase", 14, 4, true, false, true],
	["brief_off", 9, 4, false, false, true],
	["brief_boost", 9, 4, true, false, true],
	["brief_scan", 9, 4, false, true, true],
	["brief_both", 9, 4, true, true, true],
	["brief_excluded", 9, 4, false, false, true],
	["excluded", 14, 4, false, false, false]
];
private _keys = ["bcombat_allow_reveal","bcombat_allow_cqb_radar","bcombat_allow_pursuit","bcombat_allowed_sides",
	"bcombat_degradation_distance","bcombat_danger_max_distance","bcombat_allow_investigate","bcombat_allow_grenades"];
private _saved = _keys apply { missionNamespace getVariable [_x,false] };
private _haveBoost = !isNil "bcombat_fnc_reveal";
// Only historical builds have a scanning loop. Keep the comparison reproducible.
private _haveScan = !isNil "bcombat_fnc_targets";
{
	_x params ["_name","_window","_trials","_boost","_scan","_mobile"];
	if !([_name] call BCB_runScenario) then { continue };
	private _settings = [_boost && _haveBoost,_scan && _haveScan,_mobile && { _name != "no_chase" },[[],[civilian]] select ("excluded" in _name),-1,-1,false,false];
	{ if (!isNil _x) then { missionNamespace setVariable [_x,_settings select _forEachIndex] } } forEach _keys;
	private _brief = "brief" in _name;
	call BCB_beginIsolationCheck;
	if (_haveScan) then {
		BCB_scan = bcombat_fnc_targets;
		bcombat_fnc_targets = {
			private _start = diag_tickTime;
			private _list = _this call BCB_scan;
			private _u = _this select 0;
			_u setVariable ["scans",1 + (_u getVariable ["scans",0])];
			_u setVariable ["candidates",count _list + (_u getVariable ["candidates",0])];
			_u setVariable ["scanMS",1000*(diag_tickTime-_start) + (_u getVariable ["scanMS",0])];
			_list
		};
	};
	call compile preprocessFileLineNumbers "bench\openings.sqf";
	if (_haveScan) then { bcombat_fnc_targets = BCB_scan; BCB_scan = nil };
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
{ if (!isNil _x) then { missionNamespace setVariable [_x,_saved select _forEachIndex] } } forEach _keys;
