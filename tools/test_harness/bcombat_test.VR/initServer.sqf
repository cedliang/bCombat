// bCombat Headless Automated Test Suite Entrypoint
// Executed automatically on the server at mission start (scheduled environment).

if (!isServer) exitWith {};

// Capture PreInit readiness immediately on frame 0 before any sleep/wait.
BCT_bootInitDoneImmediate = !isNil "bcombat_init_done" && { bcombat_init_done };

call compile preprocessFileLineNumbers "tests\helpers.sqf";

diag_log "[BCOMBAT_TEST] SUITE_START";

private _tests = [
	["test_smoke_init", "tests\test_smoke_init.sqf"],
	["test_settings_init", "tests\test_settings_init.sqf"],
	["test_degradation", "tests\test_degradation.sqf"],
	["test_danger_queue", "tests\test_danger_queue.sqf"],
	["test_fallback_scope", "tests\test_fallback_scope.sqf"],
	["test_bullet_sensor", "tests\test_bullet_sensor.sqf"],
	["test_evasive_cover", "tests\test_evasive_cover.sqf"],
	["test_suppression_fsm", "tests\test_suppression_fsm.sqf"],
	["test_skill_baseline", "tests\test_skill_baseline.sqf"],
	["test_alertness", "tests\test_alertness.sqf"],
	["test_hold_fire", "tests\test_hold_fire.sqf"],
	["test_fire_order", "tests\test_fire_order.sqf"],
	["test_waypointless_movement", "tests\test_waypointless_movement.sqf"],
	["test_tasks", "tests\test_tasks.sqf"],
	["test_cover_launch", "tests\test_cover_launch.sqf"],
	["test_cover_cooldown", "tests\test_cover_cooldown.sqf"],
	["test_wounded_cover_time", "tests\test_wounded_cover_time.sqf"],
	["test_cover_launch_waypoints", "tests\test_cover_launch_waypoints.sqf"],
	["test_cover_convention", "tests\test_cover_convention.sqf"],
	["test_cover_followers", "tests\test_cover_followers.sqf"],
	["test_cover_behind_leader", "tests\test_cover_behind_leader.sqf"],
	["test_cover_run_interrupted", "tests\test_cover_run_interrupted.sqf"],
	["test_smoke_evidence", "tests\test_smoke_evidence.sqf"],
	["test_smoke_scores", "tests\test_smoke_scores.sqf"],
	["test_smoke_decision", "tests\test_smoke_decision.sqf"],
	["test_smoke_release", "tests\test_smoke_release.sqf"],
	["test_throwables", "tests\test_throwables.sqf"],
	["test_throw_over_wall", "tests\test_throw_over_wall.sqf"],
	["test_evidence", "tests\test_evidence.sqf"],
	["test_contact_loss", "tests\test_contact_loss.sqf"],
	["test_chase_orders", "tests\test_chase_orders.sqf"],
	["test_peek_return", "tests\test_peek_return.sqf"],
	["test_peek_completion", "tests\test_peek_completion.sqf"],
	["test_peek_arrival", "tests\test_peek_arrival.sqf"],
	["test_search_return", "tests\test_search_return.sqf"],
	["test_waypoint_activation", "tests\test_waypoint_activation.sqf"],
	["test_recovery_measurements", "tests\test_recovery_measurements.sqf"],
	["test_formation_refresh", "tests\test_formation_refresh.sqf"],
	["test_long_strides", "tests\test_long_strides.sqf"],
	["test_combat_order", "tests\test_combat_order.sqf"],
	["test_combat_order_fire", "tests\test_combat_order_fire.sqf"],
	["test_hearing_evidence", "tests\test_hearing_evidence.sqf"],
	["test_close_awareness", "tests\test_close_awareness.sqf"],
	["test_perception", "tests\test_perception.sqf"],
	["test_t9_suppression", "tests\test_t9_suppression.sqf"],
	["test_lof_safety", "tests\test_lof_safety.sqf"],
	["test_lof_safety_crossing", "tests\test_lof_safety_crossing.sqf"],
	["test_cover_geometry", "tests\test_cover_geometry.sqf"],
	["test_phase2_cover_stance", "tests\test_phase2_cover_stance.sqf"],
	["test_hc_locality", "tests\test_hc_locality.sqf"],
	["test_hc_cover_launch", "tests\test_hc_cover_launch.sqf"],
	["test_hc_long_strides", "tests\test_hc_long_strides.sqf"],
	["test_hc_combat_order", "tests\test_hc_combat_order.sqf"],
	["test_hc_cover_convention", "tests\test_hc_cover_convention.sqf"],
	["test_hc_attack_codex", "tests\test_hc_attack_codex.sqf"],
	["test_hc_steady_travel", "tests\test_hc_steady_travel.sqf"],
	["test_hc_action_records", "tests\test_hc_action_records.sqf"],
	["test_hc_corner", "tests\test_hc_corner.sqf"],
	["test_hc_skill_baseline", "tests\test_hc_skill_baseline.sqf"],
	["test_mp_hearing", "tests\test_mp_hearing.sqf"],
	["test_mission_compat", "tests\test_mission_compat.sqf"],
	["test_task_invariants", "tests\test_task_invariants.sqf"],
	["test_ownership", "tests\test_ownership.sqf"],
	["test_ownership_rules", "tests\test_ownership_rules.sqf"],
	["test_ownership_fight", "tests\test_ownership_fight.sqf"],
	["test_ownership_fight_leader", "tests\test_ownership_fight_leader.sqf"],
	["test_cover_hold", "tests\test_cover_hold.sqf"],
	["test_cover_reassessment", "tests\test_cover_reassessment.sqf"],
	["test_successive_cover", "tests\test_successive_cover.sqf"],
	["test_voluntary_positioning", "tests\test_voluntary_positioning.sqf"],
	["test_cover_route", "tests\test_cover_route.sqf"],
	["test_cover_intents", "tests\test_cover_intents.sqf"],
	["test_initiative", "tests\test_initiative.sqf"],
	["test_initiative_guards", "tests\test_initiative_guards.sqf"],
	["test_combat_stress", "tests\test_combat_stress.sqf"],
	["test_fire_bearing", "tests\test_fire_bearing.sqf"],
	["test_contact_cover", "tests\test_contact_cover.sqf"],
	["test_contact_cover_hold", "tests\test_contact_cover_hold.sqf"],
	["test_contact_cover_guards", "tests\test_contact_cover_guards.sqf"],
	["test_wall_route", "tests\test_wall_route.sqf"],
	["test_hop_ends", "tests\test_hop_ends.sqf"],
	["test_house_walls", "tests\test_house_walls.sqf"],
	["test_halt_cover", "tests\test_halt_cover.sqf"],
	["test_halt_position", "tests\test_halt_position.sqf"],
	["test_opening", "tests\test_opening.sqf"],
	["test_edge_response", "tests\test_edge_response.sqf"],
	["test_lean", "tests\test_lean.sqf"],
	["test_halt_cover_leader", "tests\test_halt_cover_leader.sqf"],
	["test_halt_cover_guards", "tests\test_halt_cover_guards.sqf"],
	["test_halt_cover_rules", "tests\test_halt_cover_rules.sqf"],
	["test_halt_player_squad", "tests\test_halt_player_squad.sqf"],
	["test_fire_pause", "tests\test_fire_pause.sqf"],
	["test_fire_pause_ownership", "tests\test_fire_pause_ownership.sqf"],
	["test_order_ends_pause", "tests\test_order_ends_pause.sqf"],
	["test_hc_order_ends_pause", "tests\test_hc_order_ends_pause.sqf"],
	["test_ai_locks", "tests\test_ai_locks.sqf"],
	["test_framework_guards", "tests\test_framework_guards.sqf"],
	["test_hc_framework_guards", "tests\test_hc_framework_guards.sqf"],
	["test_frame_watch", "tests\test_frame_watch.sqf"],
	["test_leaderless_cover", "tests\test_leaderless_cover.sqf"],
	["test_leaderless_motion", "tests\test_leaderless_motion.sqf"],
	["test_body_orders", "tests\test_body_orders.sqf"],
	["test_cover_lock", "tests\test_cover_lock.sqf"],
	["test_night", "tests\test_night.sqf"],
	["test_c3_direct_hop", "tests\test_c3_direct_hop.sqf"],
	["test_c3_hop_guards", "tests\test_c3_hop_guards.sqf"],
	["test_c3_hop_extensions", "tests\test_c3_hop_extensions.sqf"],
	["test_hop_motion", "tests\test_hop_motion.sqf"],
	["test_wounded_hop", "tests\test_wounded_hop.sqf"],
	["test_hop_silent_handler", "tests\test_hop_silent_handler.sqf"],
	["test_moving_start", "tests\test_moving_start.sqf"],
	["test_upright_start", "tests\test_upright_start.sqf"],
	["test_screened_stop", "tests\test_screened_stop.sqf"],
	["test_walk_arrival", "tests\test_walk_arrival.sqf"],
	["test_step", "tests\test_step.sqf"],
	["test_corner_find", "tests\test_corner_find.sqf"],
	["test_corner", "tests\test_corner.sqf"],
	["test_corner_moment", "tests\test_corner_moment.sqf"],
	["test_corner_guard", "tests\test_corner_guard.sqf"],
	["test_corner_silent_handler", "tests\test_corner_silent_handler.sqf"],
	["test_corner_claims", "tests\test_corner_claims.sqf"],
	["test_corner_others", "tests\test_corner_others.sqf"],
	["test_corner_orders", "tests\test_corner_orders.sqf"],
	["test_corner_permission", "tests\test_corner_permission.sqf"],
	["test_corner_handover", "tests\test_corner_handover.sqf"],
	["test_step_limits", "tests\test_step_limits.sqf"],
	["test_cover_slope", "tests\test_cover_slope.sqf"],
	["test_cover_slot", "tests\test_cover_slot.sqf"],
	["test_attack_cover", "tests\test_attack_cover.sqf"],
	["test_halt_keep", "tests\test_halt_keep.sqf"],
	["test_attack_codex", "tests\test_attack_codex.sqf"],
	["test_cover_decide", "tests\test_cover_decide.sqf"],
	["test_evade_posture", "tests\test_evade_posture.sqf"],
	["test_grenade_evade", "tests\test_grenade_evade.sqf"],
	["test_cover_path", "tests\test_cover_path.sqf"],
	["test_steady_travel", "tests\test_steady_travel.sqf"],
	["test_overlay_paths", "tests\test_overlay_paths.sqf"],
	["test_overlay_routines", "tests\test_overlay_routines.sqf"],
	["test_long_frame_retry", "tests\test_long_frame_retry.sqf"],
	["test_long_frame_landing", "tests\test_long_frame_landing.sqf"],
	["test_action_records", "tests\test_action_records.sqf"],
	["test_blind_hold_trace", "tests\test_blind_hold_trace.sqf"],
	["test_blind_rise", "tests\test_blind_rise.sqf"],
	["test_blind_hold", "tests\test_blind_hold.sqf"],
	["test_sight_memory", "tests\test_sight_memory.sqf"],
	["test_corner_watch", "tests\test_corner_watch.sqf"],
	["test_look_memory", "tests\test_look_memory.sqf"]
];

// Opt-in A/B benchmarks for `run_tests.py ab`. They measure behaviour and are never part of the
// default suite; a manifest must name them.
private _bench = [
	["bench_detour", "bench\bench_detour.sqf"],
	["bench_hop", "bench\bench_hop.sqf"],
	["bench_wounded_hop", "bench\bench_wounded_hop.sqf"],
	["bench_moving_start", "bench\bench_moving_start.sqf"],
	["bench_evasive_cover", "bench\bench_evasive_cover.sqf"],
	["bench_contact_loss", "bench\bench_contact_loss.sqf"],
	["bench_close_awareness", "bench\bench_close_awareness.sqf"],
	["bench_lull", "bench\bench_lull.sqf"],
	["bench_cover_hold", "bench\bench_cover_hold.sqf"],
	["bench_cover_reassessment", "bench\bench_cover_reassessment.sqf"],
	["bench_successive_cover", "bench\bench_successive_cover.sqf"],
	["bench_cover_launch", "bench\bench_cover_launch.sqf"],
	["bench_cover_waypoint", "bench\bench_cover_waypoint.sqf"],
	["bench_launch_reaction", "bench\bench_launch_reaction.sqf"],
	["bench_launch_repeat", "bench\bench_launch_repeat.sqf"],
	["bench_cover_route", "bench\bench_cover_route.sqf"],
	["bench_opening", "bench\bench_opening.sqf"],
	["bench_edge_response", "bench\bench_edge_response.sqf"],
	["bench_lean", "bench\bench_lean.sqf"],
	["bench_hold_posture", "bench\bench_hold_posture.sqf"],
	["bench_fighting_from_cover", "bench\bench_fighting_from_cover.sqf"],
	["bench_peek_return", "bench\bench_peek_return.sqf"],
	["bench_peek_completion", "bench\bench_peek_completion.sqf"],
	["bench_peek_arrival", "bench\bench_peek_arrival.sqf"],
	["bench_search_return", "bench\bench_search_return.sqf"],
	["bench_cover_intents", "bench\bench_cover_intents.sqf"],
	["bench_fire_bearing", "bench\bench_fire_bearing.sqf"],
	["bench_halt_cover", "bench\bench_halt_cover.sqf"],
	["bench_advance", "bench\bench_advance.sqf"],
	["bench_fire_pause_ownership", "bench\bench_fire_pause_ownership.sqf"],
	["bench_waypoint", "bench\bench_waypoint.sqf"],
	["bench_formation", "bench\bench_formation.sqf"],
	["bench_stride", "bench\bench_stride.sqf"],
	["bench_first_contact", "bench\bench_first_contact.sqf"],
	["bench_combat_order", "bench\bench_combat_order.sqf"],
	["bench_night", "bench\bench_night.sqf"],
	["bench_prefire", "bench\bench_prefire.sqf"],
	["bench_contact", "bench\bench_contact.sqf"],
	["bench_attack", "bench\bench_attack.sqf"],
	["bench_attack_authority", "bench\bench_attack_authority.sqf"],
	["bench_attack_codex", "bench\bench_attack_codex.sqf"],
	["bench_throw", "bench\bench_throw.sqf"],
	["bench_smoke_cost", "bench\bench_smoke_cost.sqf"],
	["bench_smoke_cover", "bench\bench_smoke_cover.sqf"],
	["bench_route_exposure", "bench\bench_route_exposure.sqf"],
	["bench_steady_travel", "bench\bench_steady_travel.sqf"],
	["bench_corner", "bench\bench_corner.sqf"],
	["bench_doorway", "bench\bench_doorway.sqf"],
	["bench_teamfight", "bench\bench_teamfight.sqf"],
	["bench_close_fight", "bench\bench_close_fight.sqf"],
	["bench_teamfight_cal", "bench\bench_teamfight_cal.sqf"]
];

// Opt-in real-terrain benchmarks (selected via `run_tests.py ab --world Altis`).
private _bench_altis = [
	["bench_teamfight_altis", "bench\bench_teamfight_altis.sqf"]
];

if (fileExists "bench_manifest.sqf") then {
	BCB_scenarioManifest = call compile preprocessFileLineNumbers "bench_manifest.sqf";
};

// Optional per-shard test manifest injected into ephemeral PBOs by tools/run_tests.py (-j / -k).
if (fileExists "test_manifest.sqf") then {
	private _manifest = call compile preprocessFileLineNumbers "test_manifest.sqf";
	if (_manifest isEqualType [] && { count _manifest > 0 }) then {
		private _byName = createHashMap;
		{ _byName set [_x select 0, _x]; } forEach (_tests + _bench + _bench_altis);
		private _ordered = [];
		{
			private _entry = _byName get _x;
			if (!isNil "_entry") then { _ordered pushBack _entry; };
		} forEach _manifest;
		_tests = _ordered;
	};
};

private _passed = 0;
private _failed = 0;
private _skipped = 0;

// Wait for both bCombat preInit and CBA's PostInit settings initialization so CBA never overwrites a test's
// setting overrides mid-flight on slow server boots.
private _bootReady = [{
	!isNil "bcombat_init_done" && { bcombat_init_done } && { missionNamespace getVariable ["cba_settings_ready", false] }
}, 20, 0.1] call BCT_waitUntil;

if (!_bootReady) then {
	diag_log "[BCOMBAT_TEST] FAIL bootstrap: timed out waiting for bcombat_init_done";
	_failed = 1;
	diag_log format ["[BCOMBAT_TEST] SUITE_DONE total=%1 passed=%2 failed=%3 skipped=%4", 1, _passed, _failed, _skipped];
} else {
	// Briefly observe if an HC1 entity is present and already connected.
	private _hcConnected = !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 };
	diag_log format ["[BCOMBAT_TEST] INFO bcombat_init_done=true hc1_connected=%1", _hcConnected];

	// The conditions each test ran under, for the runner's report and history: frame rate, simulated against real
	// time (the waits in these tests count real seconds), how late in simulated time a scheduled script woke, and
	// what earlier tests left in the mission. The sampler wakes every half second and only reads.
	BCT_perfWindow = [diag_tickTime, time, 1e9, 1e9, 0];
	// The longest frame of a test in ms and the second of the test it ended, from its second second on. The first second is
	// left out because the frame that loads the mission or tears down the test before is not the test's own.
	// The engine's own minimum (diag_fpsMin) covers only its last 16 frames, half a second at 30 frames a second and
	// less above, so it can miss a long frame between two samples. This counts every frame.
	BCT_perfSettle = 1;
	BCT_frameLongest = [-1, -1];
	BCT_frameFrom = diag_tickTime;
	// Only the scheduled sampler diagnoses a stall. These callbacks just leave stamps.
	BCT_frameNative = diag_frameNo;
	BCT_frameProbes = [];
	BCT_frameLanes = [];
	BCT_frameReports = 0;
	BCT_frameFresh = -1;
	BCT_frameLost = [];
	BCT_framePending = [];
	BCT_frameAdd = {
		params ["_name", "_delay"];
		private _p = [_name, _delay, -1, diag_frameNo, diag_tickTime];
		isNil {
			_p set [2, [{
				private _stamp = _this select 0;
				_stamp set [3, diag_frameNo];
				_stamp set [4, diag_tickTime];
			}, _delay, _p] call CBA_fnc_addPerFrameHandler];
			BCT_frameProbes pushBack _p;
		};
		_p
	};
	if ((_tests findIf { ((_x select 0) select [0,5]) == "test_" }) >= 0) then {
		["zero", 0] call BCT_frameAdd;
		["timed", 0.5] call BCT_frameAdd;
	};
	BCT_frameClocks = {
		[diag_frameNo, time, diag_tickTime, BCT_frameNative,
			missionNamespace getVariable ["cba_common_lastTickTime", -1],
			missionNamespace getVariable ["cba_common_nextFrameNo", -1],
			missionNamespace getVariable ["CBA_missionTime", -1]]
	};
	BCT_framePrevious = call BCT_frameClocks;
	BCT_frameFlush = {
		if (BCT_framePending isEqualTo []) exitWith {};
		BCT_framePending params ["_lines", "_reply"];
		{ diag_log text ("[BCOMBAT_TEST] INFO frame " + _x); } forEach _lines;
		BCT_frameFresh = _reply select 0;
		diag_log text format ["[BCOMBAT_TEST] INFO frame end freshNextFrame=%1 now=%2 probes=%3", BCT_frameFresh, call BCT_frameClocks, BCT_frameProbes];
		BCT_framePending = [];
		BCT_frameReports = BCT_frameReports + 1;
	};
	BCT_checkFrames = {
		if (BCT_frameProbes isEqualTo []) exitWith {};
		call BCT_frameFlush;
		private _prev = BCT_framePrevious;
		private _now = call BCT_frameClocks;
		BCT_framePrevious = _now;
		_now params ["_f", "_t", "_tick", "_native"];
		private _lost = [];
		if (_f - _native > 4) then { _lost pushBack "native"; };
		{
			_x params ["_name", "_delay", "", "_last", "_at"];
			if (_f - _last > 4 && { _tick - _at > _delay + 0.35 }) then { _lost pushBack _name; };
		} forEach BCT_frameProbes;
		{
			_x params ["_label", "_u"];
			private _hop = _u getVariable "bcombat_hop";
			if (!isNil "_hop" && { _t - (_hop get "start") > 0.4 } && { _f - (_hop getOrDefault ["LLC_frame", -1]) > 4 }) then {
				_lost pushBack ("hop " + _label);
			};
		} forEach BCT_frameLanes;
		if (_lost isEqualTo []) exitWith { BCT_frameLost = []; };
		if (BCT_frameLost isNotEqualTo []) exitWith {};
		BCT_frameLost = _lost;

		// Freeze the evidence before asking whether fresh work still gets through.
		private _lines = [format ["begin test=%1 silent=%2", BCT_currentTest, _lost],
			"clocks [frame,time,tick,native,lastTick,nextFrame,CBA] previous=" + str _prev + " fault=" + str _now,
			"probes [name,delay,id,frame,tick]=" + str BCT_frameProbes];
		_lines pushBack format ["suppression/lof/burst=%1", ["bcombat_suppression_pfh", "bcombat_lof_pfh", "bcombat_suppress_burst_pfh"] apply { missionNamespace getVariable [_x,-1] }];
		private _map = missionNamespace getVariable ["cba_common_PFHhandles", []];
		{
			private _table = _x;
			private _rows = missionNamespace getVariable ["cba_common_" + _table + "HandlerArray", []];
			private _remove = missionNamespace getVariable ["cba_common_" + _table + "HandlersToRemove", []];
			_lines pushBack format ["%1 rows=%2 pending=%3", _table, count _rows, _remove];
			{
				if (_x isEqualType [] && { count _x >= 6 }) then {
					private _id = _x param [5,-1,[0]];
					private _index = if (_id < 0) then { "invalid" } else { _map param [_id,"missing"] };
					private _expected = if (_table == "eachFrame") then { -1 - _forEachIndex } else { _forEachIndex };
					_lines pushBack format ["%1 id=%2 map=%3 expected=%4 empty=%5 delay=%6 due=%7",
						_table, _id, _index, _expected, (_x select 0) isEqualTo {}, _x select 1, _x select 2];
				} else { _lines pushBack format ["%1 bad row %2 type=%3", _table, _forEachIndex, typeName _x]; };
			} forEach _rows;
		} forEach ["perFrame", "eachFrame"];
		{
			_x params ["_label", "_u"];
			private _hop = _u getVariable "bcombat_hop";
			if (!isNil "_hop") then {
				_lines pushBack format ["hop %1 id=%2 frame=%3 brake=%4 at=%5 due=%6 result=%7 speed=%8 MOVE=%9",
					_label, _hop get "pfh", _hop getOrDefault ["LLC_frame",-1], _hop get "braking", _hop get "brakeAt",
					_hop get "deadline", _hop get "result", getForcedSpeed _u, _u checkAIFeature "MOVE"];
			};
		} forEach BCT_frameLanes;
		_lines pushBack format ["queues A/B/wait/until=%1 sorted=%2", ["nextFrameBufferA", "nextFrameBufferB",
			"waitAndExecArray", "waitUntilAndExecArray"] apply { count (missionNamespace getVariable ["cba_common_" + _x, []]) },
			missionNamespace getVariable ["cba_common_waitAndExecArrayIsSorted", "missing"]];
		private _reply = [-2];
		BCT_framePending = [_lines, _reply];
		if (!isNil "cba_common_nextFrameNo" && { !isNil "cba_common_nextFrameBufferA" } && { !isNil "cba_common_nextFrameBufferB" }) then {
			_reply set [0,-1];
			[{ _this set [0, diag_frameNo]; }, _reply] call CBA_fnc_execNextFrame;
		};
	};
	addMissionEventHandler ["EachFrame", {
		BCT_frameNative = diag_frameNo;
		if (diag_tickTime - BCT_frameFrom >= BCT_perfSettle && { diag_deltaTime * 1000 > BCT_frameLongest select 0 }) then {
			BCT_frameLongest = [diag_deltaTime * 1000, diag_tickTime - BCT_frameFrom];
		};
	}];
	// The ground each test's soldiers stood on, in 250 m cells. The engine can keep state tied to a place after
	// the units that made it are gone, so a later test on the same ground does not start clean. The mission's
	// own units stand on one spot throughout and are left out. `run_tests.py --ground-cell` asks for a finer grid.
	BCT_groundCell = missionNamespace getVariable ["BCT_groundCellAsked", 250];
	BCT_groundStanding = +allUnits;
	BCT_groundCells = createHashMap;
	// Soldiers seen in the pose for dragging a wounded man. No test drags anyone, and a soldier held there cannot
	// walk forward, so every movement check of the mission fails: the mission, not the test, is broken.
	BCT_dragUnits = [];
	BCT_dragFirst = -1;
	// The settings a run really had. Players get CBA's defaults, so every bCombat setting is held against its default, and the
	// arrays and lists the code reads against what they held before the first test. A benchmark logs what differs when a scenario
	// starts and whenever it changes ("none" when nothing does). The runner puts it in the report and the manifest.
	BCT_settingsLists = ["bcombat_debug_levels", "bcombat_suppressive_fire_duration", "bcombat_suppressive_fire_distance", "bcombat_grenades_distance",
		"bcombat_grenades_timeout", "bcombat_smoke_grenades_distance", "bcombat_smoke_grenades_timeout", "bcombat_cover_radius",
		"bcombat_targeting_max_distance", "bcombat_overwatch_max_distance", "bcombat_allowed_sides", "bcombat_allowed_groups", "bcombat_allowed_units"];
	BCT_settingsText = { (((str _this) splitString " ") joinString "_") select [0, 60] };
	BCT_settingsBase = createHashMap;
	{ BCT_settingsBase set [_x, (cba_settings_default getVariable [_x, []]) param [0, "<nil>"]]; } forEach (cba_settings_allSettings select { _x select [0, 8] == "bcombat_" });
	BCT_settingsLog = {
		params ["_tag", "_where", "_items"];
		_items sort true;
		if (_items isEqualTo []) then { _items = ["none"]; };
		// The RPT cuts a line at about 1 kB.
		for "_i" from 0 to (count _items - 1) step 10 do {
			diag_log text format ["[BCOMBAT_TEST] %1 %2 %3", _tag, _where, (_items select [_i, 10]) joinString " "];
		};
	};
	if (_tests findIf { (_x select 0) select [0, 6] == "bench_" } >= 0) then {
		private _defaults = [];
		{ _defaults pushBack format ["%1=%2", _x, _y call BCT_settingsText]; } forEach BCT_settingsBase;
		["DEFAULTS", "boot", _defaults] call BCT_settingsLog;
	};
	{ if (!isNil _x) then { BCT_settingsBase set [_x, +(missionNamespace getVariable _x)]; }; } forEach BCT_settingsLists;
	BCT_settingsDiffer = {
		private _out = [];
		{
			private _now = missionNamespace getVariable [_x, "<nil>"];
			if !(_now isEqualTo _y) then { _out pushBack format ["%1=%2(%3)", _x, _now call BCT_settingsText, _y call BCT_settingsText]; };
		} forEach BCT_settingsBase;
		_out
	};
	["SETTINGS", "boot", call BCT_settingsDiffer] call BCT_settingsLog;
	BCB_scenario = "";
	BCT_settingsLast = [];
	BCT_settingsNote = {
		if (BCB_scenario == "") exitWith {};
		private _now = [BCT_currentTest + "/" + BCB_scenario, call BCT_settingsDiffer];
		if (_now isEqualTo BCT_settingsLast) exitWith {};
		BCT_settingsLast = +_now;
		(["SETTINGS"] + _now) call BCT_settingsLog;
	};
	BCT_perfSampler = [] spawn {
		while { true } do {
			sleep 0.5;
			isNil {
				call BCT_checkFrames;
				call BCT_settingsNote;
				BCT_perfWindow params ["_tick", "_time", "_fpsMin", "_ratioMin", "_lagMax"];
				private _real = diag_tickTime - _tick;
				private _sim = time - _time;
				BCT_perfWindow = [diag_tickTime, time, [_fpsMin, _fpsMin min diag_fpsMin] select (diag_tickTime - BCT_frameFrom >= BCT_perfSettle),
					[_ratioMin, _ratioMin min (_sim / (_real max 0.001))] select (_real > 0), _lagMax max (_sim - 0.5)];
				{
					if !(_x in BCT_groundStanding) then {
						private _p = getPosATL _x;
						BCT_groundCells set [format ["%1:%2", floor ((_p select 0) / BCT_groundCell), floor ((_p select 1) / BCT_groundCell)], true];
					};
					if ((animationState _x) select [0, 4] == "acin" && { (BCT_dragUnits pushBackUnique _x) >= 0 } && { BCT_dragFirst < 0 }) then {
						BCT_dragFirst = time;
					};
				} forEach allUnits;
			};
		};
	};
	// Units, dead, groups, mission objects, spawned scripts, agents and CBA per-frame handlers.
	BCT_perfCensus = { [count allUnits, count allDeadMen, count allGroups, count allMissionObjects "All", diag_activeScripts select 0,
		count agents, count (missionNamespace getVariable ["cba_common_perFrameHandlerArray", []])] joinString "/" };
	// Shared state a test must give back: bCombat's settings and functions, side relations and the date.
	// bCombat's own running state (caches, counters, queues) changes legitimately and is left out.
	BCT_stateSkip = ["bcombat_cache_", "bcombat_stats", "bcombat_debug_", "bcombat_owner_", "bcombat_danger_queue", "bcombat_maintenance_",
		"bcombat_reservation", "bcombat_last_", "bcombat_pfh", "bcombat_suppression_pfh", "bcombat_lof_pfh", "bcombat_frame", "bcombat_hearing_",
		"bcombat_player_positions", "bcombat_ammo_loudness", "bcombat_search_generation", "bcombat_suppression_units", "bcombat_hop_anim_cache",
		"bcombat_suppress_burst_", "bcombat_position_frame", "bcombat_position_scans",
		// The action records' counters and lists. Their level, bcombat_action_record, is a test's to give back.
		"bcombat_action_seq", "bcombat_action_opened", "bcombat_action_closed", "bcombat_action_moves", "bcombat_action_effects",
		"bcombat_action_pfh", "bcombat_action_counts"];
	BCT_stateSnapshot = {
		private _out = createHashMap;
		{
			private _name = _x;
			if (_name select [0, 8] == "bcombat_" && { BCT_stateSkip findIf { _name select [0, count _x] == _x } < 0 }) then {
				private _value = missionNamespace getVariable [_name, "<nil>"];
				// A copy, so that a change made in place still shows.
				if (_value isEqualType [] || { _value isEqualType createHashMap }) then { _value = +_value; };
				_out set [_name, _value];
			};
		} forEach allVariables missionNamespace;
		_out set ["(sides)", [west, east, independent, civilian] apply { private _s = _x; [west, east, independent, civilian] apply { _s getFriend _x } }];
		_out set ["(date)", date select [0, 3]];
		_out
	};
	BCT_stateChanged = {
		params ["_before", "_after"];
		private _changed = [];
		{
			private _now = _after getOrDefault [_x, "<nil>"];
			if !(_y isEqualTo _now) then {
				// A number or flag shows its values, enough to tell which save or restore went wrong.
				_changed pushBack ([_x, format ["%1=%2>%3", _x, _y, _now]] select ({ _x isEqualTypeAny [0, true] } count [_y, _now] == 2));
			};
		} forEach _before;
		{ if !(_x in _before) then { _changed pushBack ("+" + _x); }; } forEach (keys _after);
		_changed
	};

	{
		_x params ["_testName", "_testPath"];
		BCT_currentTest = _testName;
		BCB_scenario = "";
		BCT_currentFailures = [];
		BCT_currentSkipped = "";
		private _state0 = createHashMap;
		isNil { _state0 = call BCT_stateSnapshot; };
		private _perfStart = [diag_tickTime, time, diag_frameNo, call BCT_perfCensus];
		isNil { BCT_perfWindow = [diag_tickTime, time, 1e9, 1e9, 0]; BCT_frameFrom = diag_tickTime; BCT_frameLongest = [-1, -1]; BCT_groundCells = createHashMap; BCT_dragUnits = []; BCT_dragFirst = -1; };
		// `run_tests.py --action-records N`: the mod's action records for this test, on every machine and under its name.
		private _actionRecords = missionNamespace getVariable ["BCT_actionRecordsAsked", 0];
		if (_actionRecords > 0) then { ["bcombat_actionRecord", [_actionRecords, _testName]] call CBA_fnc_globalEvent; };

		call compile preprocessFileLineNumbers _testPath;
		if (_actionRecords > 0) then { ["bcombat_actionRecord", [0]] call CBA_fnc_globalEvent; };

		isNil {
			_perfStart params ["_tick0", "_time0", "_frame0", "_census0"];
			BCT_perfWindow params ["", "", "_fpsMin", "_ratioMin", "_lagMax"];
			private _real = diag_tickTime - _tick0;
			diag_log format ["[BCOMBAT_TEST] PERF %1 t0=%2 real=%3 sim=%4 fps=%5 fpsmin=%6 ratiomin=%7 lag=%8 before=%9 after=%10 maxms=%11 maxat=%12",
				_testName, _time0 toFixed 1, _real toFixed 2, (time - _time0) toFixed 2,
				// A test can finish within one frame: never divide by zero.
				([0, (diag_frameNo - _frame0) / (_real max 0.001)] select (_real > 0)) toFixed 1,
				([-1, _fpsMin] select (_fpsMin < 1e9)) toFixed 1, ([-1, _ratioMin] select (_ratioMin < 1e9)) toFixed 2,
				_lagMax toFixed 2, _census0, call BCT_perfCensus,
				(BCT_frameLongest select 0) toFixed 1, (BCT_frameLongest select 1) toFixed 1];
			if (count BCT_groundCells > 0) then {
				if (BCT_groundCell == 250) then {
					diag_log text format ["[BCOMBAT_TEST] GROUND %1 %2", _testName, ((keys BCT_groundCells) joinString " ") select [0, 900]];
				} else {
					// A finer grid has too many cells for one line, which the RPT would cut: several lines, each naming the size.
					private _cells = keys BCT_groundCells;
					for "_i" from 0 to (count _cells - 1) step 80 do {
						diag_log text format ["[BCOMBAT_TEST] GROUND %1 cell=%2 %3", _testName, BCT_groundCell, (_cells select [_i, 80]) joinString " "];
					};
				};
			};
			// A smoke grenade burns on for about a minute after its test, and AI on that ground cannot see through the
			// cloud: a later test's soldiers never find their enemy. Delete what still burns (the cloud goes within
			// seconds) and name the cells.
			private _smoke = [];
			{
				private _p = getPosATL _x;
				_smoke pushBackUnique format ["%1:%2", floor ((_p select 0) / 250), floor ((_p select 1) / 250)];
				deleteVehicle _x;
			} forEach ([4096, 4096, 0] nearObjects ["SmokeShell", 7000]);
			if (_smoke isNotEqualTo []) then {
				diag_log text format ["[BCOMBAT_TEST] SMOKE %1 left burning, deleted: %2", _testName, (_smoke joinString " ") select [0, 900]];
			};
			if (BCT_dragUnits isNotEqualTo []) then {
				diag_log text format ["[BCOMBAT_TEST] POSE %1 drag=%2 first=%3 units=%4", _testName, count BCT_dragUnits, BCT_dragFirst toFixed 1,
					(BCT_dragUnits apply { [str _x, side _x, animationState _x, (_x in BCT_groundStanding)] }) select [0, 12]];
			};
			private _changed = [_state0, call BCT_stateSnapshot] call BCT_stateChanged;
			if (_changed isNotEqualTo []) then {
				diag_log text format ["[BCOMBAT_TEST] STATE %1 left changed: %2", _testName, (_changed joinString ",") select [0, 900]];
			};
		};

		if (BCT_currentSkipped != "" && { count BCT_currentFailures == 0 }) then {
			_skipped = _skipped + 1;
			diag_log format ["[BCOMBAT_TEST] SKIP %1 (%2)", _testName, BCT_currentSkipped];
		} else {
			if (count BCT_currentFailures == 0) then {
				_passed = _passed + 1;
				diag_log format ["[BCOMBAT_TEST] PASS %1", _testName];
			} else {
				_failed = _failed + 1;
				// The RPT cuts a line at about 1 kB, which used to drop the end of long messages and traces.
				// Each failure is logged in full first, in numbered parts.
				{
					private _msg = _x;
					private _parts = ceil (count _msg / 900);
					for "_i" from 0 to (_parts - 1) do {
						diag_log text format ["[BCOMBAT_TEST] DETAIL %1 %2.%3/%4: %5", _testName, _forEachIndex + 1, _i + 1, _parts, _msg select [_i * 900, 900]];
					};
				} forEach BCT_currentFailures;
				diag_log format ["[BCOMBAT_TEST] FAIL %1: %2", _testName, BCT_currentFailures joinString "; "];
			};
		};
	} forEach _tests;

	isNil { call BCT_frameFlush; };
	private _total = _passed + _failed + _skipped;
	diag_log format ["[BCOMBAT_TEST] SUITE_DONE total=%1 passed=%2 failed=%3 skipped=%4", _total, _passed, _failed, _skipped];
};
