// Fixed spots pair a real dispatch and an untouched group. Edit on return
// from the scheduled route probe or independently on the next frame, then
// turn again. The shelter panel instead measures the actual incoming choice.
// A logged start can end before the first animated stride.
// "sameTeam" and "split" intentionally challenge a limit of the observations.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _scenarios = [
	["route_edit", 35, 8, ["edit","replace","advance","type","delete","settled","hold","gain"]],
	["route_unchanged", 35, 8, ["steady","append","refresh","radius","index","reuse","shape","sibling"]],
	["route_roles", 35, 7, ["solo","isolated","acting","private","team","sameTeam","split"]],
	["route_pending", 35, 8, ["edit","type","delete","team","gain","steady","index","radius"]],
	["route_shelter", 45, 8, ["steady","append","edit","advance","private","team","gain","solo"]],
	["route_hops", 35, 6, ["hop","hopClear","opening","openingClear","cross","fallback"]]
];
{
	_x params ["_scenario", "", "_trials", "_cases"];
	if !([_scenario] call BCB_runScenario) then { continue };
	if (_scenario == "route_shelter") then {
		[_scenario, _cases] call compile preprocessFileLineNumbers "bench\waypoint_shelter.sqf";
		continue
	};
	private _results = [_cases, _scenario] call BCT_routePanel;
	[count _results, _trials, _scenario + " complete pairs"] call BCT_assertEqual;
	{
		private _row = _x;
		private _metrics = ["case","first","approach","delay","offset","gain","controlGain"] apply { [_x, _row get _x] };
		_metrics append (["started","arrived","replay","control","obeyed","roster","clean"] apply { [_x, parseNumber (_row get _x)] });
		_metrics pushBack ["alignment", parseNumber ((_row get "refusal") == "waypoint alignment changed")];
		_metrics pushBack ["orderChanged", parseNumber ((_row get "refusal") == "new order before launch")];
		_metrics pushBack ["pendingAfterVeto", parseNumber (!(_row get "started") && { !(_row get "early") })];
		_metrics pushBack ["matches", parseNumber ((_row get "control") && { _row get "obeyed" } && { _row get "roster" })];
		[_scenario, _forEachIndex, _metrics] call BCB_emit;
	} forEach _results;
} forEach _scenarios;
