// The comparison-only workload uses real release functions without dispatch.
// Every call builds a new situation. It deliberately omits adapter throttling.
BCP_solve = {
	private _bcpState = _this call bcombat_fnc_cover_situation;
	private _bcpHeld = [_bcpState] call bcombat_fnc_cover_held;
	private _bcpChoice = [_bcpState, _bcpHeld] call bcombat_fnc_cover_choose;
	(_bcpChoice select 0) select 0
};

BCP_each = {
	private _tick = diag_tickTime;
	private _frame = diag_frameNo;
	private _index = BCP_index;
	if (_index == 0) then { BCP_wallStart = _tick; BCP_start = time; BCP_first = _frame; BCP_scheduled = canSuspend };
	if (_index >= BCP_frames) exitWith {
		if (!BCP_done) then {
			BCP_total = [_frame, time, 1000 * (_tick - BCP_wallStart)];
			BCP_done = true;
		};
	};
	BCP_index = _index + 1;
	private _phase = _index mod 4;
	if (BCP_irregular) then {
		private _block = floor (_index / 4);
		private _due = BCP_pattern select (_block mod count BCP_pattern);
		_phase = parseNumber (_phase != _due);
	};
	private _jobs = BCP_groups select _phase;
	// Match the stock runner's one initial cue, immediately before dispatch.
	if (BCP_runner && { _index < 4 }) then {
		{ (_x select 0) setVelocity [0,-4,0] } forEach _jobs;
	};
	// The bare arm retains dispatch and results but no per-frame data collection.
	if (BCP_meter == "bare") exitWith {
		private _out = [];
		{ _out pushBack (_x call BCP_run) } forEach _jobs;
		BCP_bare pushBack _out;
	};
	private _ms = 0;
	private _counts = [];
	private _costs = [];
	private _detail = [];
	private _out = [];
	if (_jobs isNotEqualTo []) then {
		BCP_n = BCP_saved apply { 0 };
		BCP_cost = BCP_saved apply { 0 };
		BCP_placed = 0; BCP_ready = 0; BCP_explicit = 0; BCP_motion = 0; BCP_finalists = 0;
		BCP_priced = 0; BCP_checked = 0; BCP_fight = 0; BCP_rays = 0; BCP_poses = 0;
		BCP_recording = true;
		private _start = diag_tickTime;
		{ _out pushBack (_x call BCP_run) } forEach _jobs;
		_ms = 1000 * (diag_tickTime - _start);
		BCP_recording = false;
		_counts = BCP_n;
		_costs = BCP_cost apply { 1000 * _x };
		_detail = [BCP_placed, BCP_ready, BCP_explicit, BCP_finalists, BCP_priced, BCP_checked, BCP_fight, BCP_rays, BCP_poses, BCP_motion];
		if (_ms > 40) then { BCP_slow = BCP_slow + 1 };
	};
	BCP_rows pushBack [_frame, time, 1000 * (_tick - BCP_wallStart), 1000 * diag_deltaTime,
		_ms, _out, _counts, _costs, _detail, diag_frameNo - _frame];
	if (BCP_slow >= 3) then { BCP_done = true };
};

// Independent clock study. Bracket the driver, including nominally quiet callbacks.
BCP_boundaries = {
	private _edgeEntry = diag_tickTime;
	if (BCP_done) exitWith {};
	private _edgeFrame = diag_frameNo;
	private _edgeDelta = diag_deltaTime;
	private _edgeSim = time;
	call BCP_each;
	private _edgeExit = diag_tickTime;
	BCP_edges pushBack [_edgeFrame,diag_frameNo,_edgeSim,time,1000 * (_edgeEntry - BCP_wallStart),
		1000 * (_edgeExit - BCP_wallStart),1000 * _edgeDelta,1000 * diag_deltaTime];
};
