// ----------------------------------------
// bCombat PostInit
// ----------------------------------------
// Emits explicit role startup telemetry, guards interface-only startup UI,
// warns if a legacy \@bcombat\config.sqf override is present, and launches
// the maintenance loop unconditionally (allowing runtime false -> true toggle).

if (!isNil "bcombat_postinit_done") exitWith {};
bcombat_postinit_done = true;

private _role = call bcombat_fnc_get_role;

diag_log format [
	"[bcombat] role=%1 version=%2 config=CBA enable=%3 detector=native debugEnable=%4 debugChat=%5 debugLevels=%6 filePatching=%7",
	_role, bcombat_version, bcombat_enable, bcombat_debug_enable, bcombat_debug_chat, bcombat_debug_levels, isFilePatchingEnabled
];

if (isServer && { isFilePatchingEnabled } && { fileExists "\@bcombat\config.sqf" }) then {
	diag_log "[bcombat] Legacy \@bcombat\config.sqf detected and ignored; migrate overrides to CBA Settings (cba_settings.sqf / Eden Addon Options).";
};

if (hasInterface && { bcombat_enable } && { bcombat_dev_mode }) then {
	call bcombat_fnc_debug_balloons;
	call bcombat_fnc_stats;
};

if (bcombat_enable && { bcombat_debug_enable }) then {
	[format ["%1 v%2 started (%3)", bcombat_short_name, bcombat_version, _role], 0] call bcombat_fnc_debug;
};

if (hasInterface && { bcombat_enable } && { bcombat_startup_hint }) then {
	hintSilent format ["%1 v%2 started", bcombat_short_name, bcombat_version];
};

// Register authoritative class event handlers once per machine (excluding VirtualMan_F / HCs / Curators)
["CAManBase", "InitPost", { _this call bcombat_fnc_on_unit_init_post; }, true, ["VirtualMan_F"], true] call CBA_fnc_addClassEventHandler;
["CAManBase", "Local", { _this call bcombat_fnc_on_unit_local; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;
["CAManBase", "Hit", { _this call bcombat_fnc_eh_hit; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;
["CAManBase", "FiredMan", { _this call bcombat_fnc_eh_fired; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;

// Launch the maintenance loop (body extracted to lib/maintenance.sqf in R8)
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\bcombat.sqf";
