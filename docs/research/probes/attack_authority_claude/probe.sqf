// Native ATTACK authority probes. The case prefix selects the scene; see README.md for each case.
if !(call BCR_clearStock) exitWith { false };
call compile preprocessFileLineNumbers "aa_common.sqf";
["case", _mode, _case, _window, _cycles, productVersion] call AA_log;
private _scene = (_case splitString "_") select 0;
private _ok = switch (_scene) do {
	case "incid": { [_window] call compile preprocessFileLineNumbers "aa_incid.sqf" };
	case "incidv1": { [_window] call compile preprocessFileLineNumbers "aa_incid_v1.sqf" };
	case "mech": { [_window, _case] call compile preprocessFileLineNumbers "aa_mech.sqf" };
	case "fight": { [_window, _case] call compile preprocessFileLineNumbers "aa_fight.sqf" };
	default { false };
};
call AA_flush;
_ok
