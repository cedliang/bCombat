
// ---- Appended to tests\helpers.sqf by docs/research/probes/true_arma_arms/run.py when no soldier runs bCombat: with the
// setting off, or on a server without mods. No soldier is ever set up by bCombat there, so nothing waits for it.
BCT_waitUnitInit = { true };
if (!isClass (configFile >> "CfgPatches" >> "bcombat")) then {
	// Without the mod the benchmarks still save settings, wrap functions and read measures. These stand in and do nothing.
	bcombat_init_done = true;
	cba_settings_ready = true;
	bcombat_allowed_sides = [];
	bcombat_degradation_distance = -1;
	bcombat_danger_max_distance = -1;
	bcombat_player_positions_until = -1;
	bcombat_allow_long_strides = true;
	{ missionNamespace setVariable [_x, {}]; } forEach ["bcombat_fnc_hearing_leader", "bcombat_fnc_alert_raise", "bcombat_fnc_fsm_trigger",
		"bcombat_fnc_suppression_accumulate", "bcombat_fnc_suppression_recover", "bcombat_fnc_try_chase_target", "bcombat_fnc_move_team",
		"bcombat_fnc_scout_begin", "bcombat_fnc_scout_expire", "bcombat_fnc_initiative_try"];
	bcombat_fnc_alertness = { 0 };
	bcombat_fnc_suppression_recovery_factor = { 1 };
	bcombat_fnc_get_target_knowledge = { [false, -1, -1, []] };
	bcombat_fnc_task_get_name = { "" };
	bcombat_fnc_is_visible = { true };
	bcombat_fnc_in_engine_attack = { false };
	bcombat_fnc_scout_active = { false };
};
diag_log text format ["[TAA] plain mod=%1 enable=%2", isClass (configFile >> "CfgPatches" >> "bcombat"), missionNamespace getVariable ["bcombat_enable", "none"]];
