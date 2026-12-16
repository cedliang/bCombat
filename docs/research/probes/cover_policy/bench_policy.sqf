// Decision probes only. Each scenario has its own fresh server in the study.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
call compile preprocessFileLineNumbers "bench\return_watch.sqf";
call compile preprocessFileLineNumbers "bench\policy_watch.sqf";
private _scenarios = [
	["synchronous", 62, 9, ["leader","partner","leader","partner","leader","partner","trio","six","alone"]],
	["walking", 62, 9, ["leader","partner","leader","partner","leader","partner","trio","six","alone"]],
	["delayed", 62, 9, ["brief","brief","brief","long","long","leave","lateMove","lateStop","lateLock"]],
	["second", 96, 9, ["away","away","team","personal","offset","detached","split","again","apart"]],
	["control", 96, 9, ["away","away","team","personal","offset","detached","split","again","apart"]],
	["revision", 62, 9, ["edit","advance","replace","shift","settled","delete","gain","team","private"]],
	["restriction", 62, 9, ["edit","lock","stop","cross","gone","twice","newer","busy","occupied"]],
	["inherit", 71, 9, ["acting","acting","acting","matePrivate","mateOffset","later","oldStop","spare","oldPoint"]],
	["untouched", 71, 9, ["acting","acting","acting","matePrivate","mateOffset","later","oldStop","spare","oldPoint"]],
	["rivals", 62, 9, ["smoke","vanish","smoke","ignore","teamNow","privateNow","hold","skip","switch"]],
	["recheck", 62, 9, ["another","earlyTeam","earlyPersonal","other","clear","stay","continue","recent","shift"]],
	["battle", 87, 9, ["live","live","live","live","live","live","live","live","live"]],
	["column", 87, 4, ["patrol","patrol","patrol","patrol"]]
];
private _saved = [bcombat_degradation_distance,bcombat_allow_direct_hop,bcombat_debug_enable,bcombat_allow_halt_cover,
	bcombat_allow_initiative,bcombat_allow_smoke_grenades,bcombat_danger_max_distance];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_debug_enable = true;
{
	_x params ["_name","", "_n","_roles"];
	if !([_name] call BCB_runScenario) then { continue };
	private _town = worldName == "Altis";
	private _live = _town || _name in ["battle","column"];
	private _second = _name in ["second","control"];
	private _revise = _name in ["revision","restriction","rivals","recheck"];
	private _inherit = _name in ["inherit","untouched"];
	private _stop = if (_live) then {35} else { [16,49] select _second };
	private _edit = if (_live) then {58} else { [36,70] select _second };
	if (_inherit) then { _stop = 29; _edit = 46; };
	bcombat_allow_direct_hop = (_saved select 1) && { _name != "walking" };
	bcombat_allow_halt_cover = _live && (_saved select 3);
	bcombat_allow_initiative = _live && (_saved select 4);
	bcombat_allow_smoke_grenades = (_live && (_saved select 5)) || _name == "rivals";
	call compile preprocessFileLineNumbers "bench\policy_field.sqf";
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_direct_hop = _saved select 1;
bcombat_debug_enable = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
bcombat_allow_initiative = _saved select 4;
bcombat_allow_smoke_grenades = _saved select 5;
bcombat_danger_max_distance = _saved select 6;
