// Dispatcher for cover_participation opt-in research missions.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "observer.sqf";

private _design = call compile preprocessFileLineNumbers "design.sqf";
_design params ["_panel", "_light", "_hops", "_seed"];

CP_light = _light;
private _loaded = !isNil "bcombat_enable";
private _saved = [];
if (_loaded) then {
	_saved = [
		bcombat_degradation_distance,
		bcombat_danger_max_distance,
		bcombat_allow_direct_hop,
		bcombat_allow_halt_cover,
		bcombat_allow_contact_cover,
		bcombat_allow_initiative
	];
	bcombat_degradation_distance = -1;
	bcombat_danger_max_distance = -1;
	bcombat_player_positions_until = -1;
	bcombat_allow_direct_hop = _hops;
	["settings", worldName, bcombat_enable, bcombat_cover_mode, bcombat_cover_radius,
		bcombat_allow_direct_hop, bcombat_allow_halt_cover, bcombat_allow_contact_cover,
		bcombat_allow_initiative, bcombat_allow_suppressive_fire, bcombat_allow_smoke_grenades,
		bcombat_degradation_distance, bcombat_danger_max_distance, _light] call BCR_log;
} else {
	["settings", worldName, false, _light] call BCR_log;
};

call CP_installHooks;

private _ok = call compile preprocessFileLineNumbers "scene.sqf";
call CP_flushRows;

if (_loaded) then {
	bcombat_degradation_distance = _saved select 0;
	bcombat_danger_max_distance = _saved select 1;
	bcombat_allow_direct_hop = _saved select 2;
	bcombat_allow_halt_cover = _saved select 3;
	bcombat_allow_contact_cover = _saved select 4;
	bcombat_allow_initiative = _saved select 5;
};

["end", _panel, _light, _hops, _seed] call BCR_log;
_ok
