// Several probes in one mission, one after another: FE_params is a list of [probe file, its FE_params].
private _jobs = FE_params;
private _all = true;
{
	_x params ["_file", ["_params", []]];
	FE_params = _params;
	diag_log text format ["[FE] job file=%1 params=%2", _file, _params];
	private _ok = call compile preprocessFileLineNumbers ("fe\" + _file);
	if (isNil "_ok" || { !(_ok isEqualTo true) }) then { _all = false; diag_log text format ["[FE] job-failed file=%1", _file] };
} forEach _jobs;
_all
