// Cover-hold participation regressions: shared posture comparison (continue / recover / rise),
// strict perceived-knowledge controls (unseen moving opponents, rear blind spot, bearing change),
// tall-wall blocking, native attack command family, maintenance ordering and probe cost.

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedAllow = bcombat_allow_initiative;
private _savedLull = bcombat_initiative_lull;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedHalt = bcombat_allow_halt_cover;
private _savedContact = bcombat_allow_contact_cover;
private _savedDebug = bcombat_debug_enable;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_initiative_lull = 4;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_debug_enable = true;

private _cleanup = [];

// Spawns a 2-unit squad (pinned leader + subject) so cover holds have a real anchor, plus an unarmed
// target spotted in the open before cover is spawned.
private _makeHold = {
	params ["_base", "_wallSpecs", "_subOff", "_tgtOff", ["_mode", "YELLOW"], ["_crouch", true]];
	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", _base vectorAdd [-8, -6, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", _base vectorAdd _subOff, [], 0, "NONE"];
	private _tgt = [east, _base vectorAdd _tgtOff] call BCT_spawnUnit;
	_cleanup append [_ldr, _sub, _tgt, _grp];
	{
		_x allowDamage false;
		_x allowFleeing 0;
		_x disableAI "AUTOCOMBAT";
	} forEach [_ldr, _sub];
	_ldr disableAI "ALL";
	_sub disableAI "PATH";
	_sub setPosATL (_base vectorAdd _subOff);
	_sub setDir 0;
	_tgt allowDamage false;
	_tgt disableAI "ALL";
	removeAllWeapons _tgt;
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	_sub setUnitCombatMode "BLUE";
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _tgt];
	_sub reveal [_tgt, 4];
	[{ ((_sub targetKnowledge _tgt) select 2) >= 0 }, 8, 0.1] call BCT_waitUntil;
	private _objs = _wallSpecs apply {
		_x params ["_cls", "_off", ["_dir", 0]];
		private _pos = _base vectorAdd _off;
		private _o = createVehicle [_cls, _pos, [], 0, "CAN_COLLIDE"];
		_o setDir _dir;
		_o setPosATL _pos;
		_cleanup pushBack _o;
		_o
	};
	if (_crouch) then {
		_sub setUnitPosWeak "Middle";
		_sub setVariable ["bcombat_stance", "Middle"];
		[{ stance _sub == "CROUCH" }, 6, 0.05] call BCT_waitUntil;
	};
	[{ vectorMagnitude (velocity _sub) < 0.1 }, 4, 0.05] call BCT_waitUntil;
	doStop _sub;
	[{ currentCommand _sub == "STOP" }, 3, 0.05] call BCT_waitUntil;
	isNil {
		[_sub, _ldr, getPosATL _sub, []] call bcombat_fnc_cover_claim_move;
		[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
		[_sub, time + 5, time + 60, 5, _tgt] call bcombat_fnc_cover_hold_begin;
		_sub setVariable ["bcombat_suppression_level", 0];
		_sub setVariable ["bcombat_suppression_time", time - 30];
		_sub setVariable ["bcombat_fire_time", time - 30];
		_sub setVariable ["bcombat_task_end_time", time - 30];
		_sub setVariable ["bcombat_disposition", 0.5];
		_sub setVariable ["bcombat_initiative", nil];
	};
	_sub enableAI "PATH";
	_sub setVariable ["BCT_ffcMode", _mode];
	[_sub, _ldr, _tgt, _objs]
};

private _evalHold = {
	params ["_u", "_t", ["_runIni", false], ["_holdAfter", true]];
	private _res = ["", 0, [], createHashMap, ""];
	isNil {
		private _m = _u getVariable ["BCT_ffcMode", "YELLOW"];
		(group _u) setCombatMode _m;
		_u setUnitCombatMode _m;
		bcombat_allow_initiative = true;
		private _sit = [_u, _t] call bcombat_fnc_cover_hold_situation;
		private _ch = [_u, _sit] call bcombat_fnc_cover_hold_choice;
		private _act = if (_runIni) then { [_u, _t, true] call bcombat_fnc_initiative_try } else { "" };
		bcombat_allow_initiative = false;
		if (_holdAfter) then {
			(group _u) setCombatMode "BLUE";
			_u setUnitCombatMode "BLUE";
		};
		_res = [_ch select 0, _ch select 1, _ch select 2, _sit, _act];
	};
	_res
};

// =========================================================================
// Case 1: Already productive crouched opening behind 0.71 m barrier.
// Soldier must choose "continue", keep crouch, and not rise to Up.
// =========================================================================
([[4500, 1200, 0], [["Land_CncBarrier_F", [0, 0, 0]]], [0, -1.35, 0], [0, 75, 0]] call _makeHold) params ["_u1", "", "_t1"];
private _e1 = [_u1, _t1, true, true] call _evalHold;
_e1 params ["_w1", "", "_opts1", "_sit1", "_act1"];
[_w1, "continue", format ["case1: productive crouched opening should choose continue (opts=%1 curOpen=%2)", _opts1, _sit1 getOrDefault ["curOpen", false]]] call BCT_assertEqual;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "case1: productive crouched opening must not set a peek stance"] call BCT_assertEqual;
// Already firing recently: initiative should preserve existing engagement without starting a churn task.
[_u1] call bcombat_fnc_task_clear;
_u1 setVariable ["bcombat_fire_time", time - 0.5];
private _e1b = [_u1, _t1, true, true] call _evalHold;
[_e1b select 4, "", "case1b: recently firing soldier with working opening should not be churned"] call BCT_assertEqual;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "case1b: must remain crouched without peek override"] call BCT_assertEqual;

// =========================================================================
// Case 2: Heavy pressure -> recover -> rise -> engage -> duck on renewed fire.
// Behind 0.91 m Land_BagFence_Long_F, crouched muzzle (0.82 m) is blocked, Up clears.
// =========================================================================
([[4850, 1200, 0], [["Land_HBarrier_3_F", [0, 0, -0.23]]], [0, -1.55, 0], [0, 75, 0]] call _makeHold) params ["_u2", "", "_t2"];
// Ensure suppression is active so peek_clear restores Middle behind the fence.
[_u2, 1, 55, time + 30, time + 45, time + 60, _t2] call bcombat_fnc_fsm_trigger;
[{ stance _u2 == "CROUCH" }, 4, 0.05] call BCT_waitUntil;
_u2 setVariable ["bcombat_suppression_level", 55];
_u2 setVariable ["bcombat_suppression_time", time - 0.3];
private _e2Heavy = [_u2, _t2, true, true] call _evalHold;
[_e2Heavy select 0, "recover", format ["case2: heavy pressure must choose recover (opts=%1)", _e2Heavy select 2]] call BCT_assertEqual;
[_e2Heavy select 4, "", "case2: heavy pressure must not launch a rise task"] call BCT_assertEqual;
[_u2 getVariable ["bcombat_peek_stance", ""], "", "case2: heavy pressure must keep peek_stance empty"] call BCT_assertEqual;

// Suppression falls and recent incoming fire eases -> must choose "rise" and peek Up.
_u2 setVariable ["bcombat_suppression_level", 14];
_u2 setVariable ["bcombat_suppression_time", time - 4];
_u2 setVariable ["bcombat_initiative", nil];
private _e2Rise = [_u2, _t2, true, false] call _evalHold;
[_e2Rise select 0, "rise", format ["case2: recovered blind crouched hold should choose rise (opts=%1 curOpen=%2 riseStance=%3)", _e2Rise select 2, (_e2Rise select 3) getOrDefault ["curOpen", false], (_e2Rise select 3) getOrDefault ["riseStance", ""]]] call BCT_assertEqual;
[_e2Rise select 4, "fire", "case2: rise winner should start a fire task"] call BCT_assertEqual;
private _rose2 = [{ (_u2 getVariable ["bcombat_peek_stance", ""]) == "Up" && { stance _u2 == "STAND" } }, 6, 0.05] call BCT_waitUntil;
[_rose2, format ["case2: soldier should physically rise to STAND on peek (peek=%1 stance=%2 task=%3)", _u2 getVariable ["bcombat_peek_stance", ""], stance _u2, [_u2] call bcombat_fnc_task_get_name]] call BCT_assertTrue;
private _reacq2 = ([_u2, _t2, (_e2Rise select 3) getOrDefault ["focusASL", []]] call bcombat_fnc_reacquired_target) select 0;
[_reacq2, "case2: standing soldier looking over barrier should visually reacquire enemy"] call BCT_assertTrue;

// Renewed incoming fire pushing suppression > 65 must drop peek immediately back to Middle.
[_u2, 1, 60, time + 30, time + 45, time + 60, _t2] call bcombat_fnc_fsm_trigger;
[_u2 getVariable ["bcombat_peek_stance", ""], "", "case2: renewed heavy fire must immediately clear peek_stance"] call BCT_assertEqual;
[toUpper (unitPos _u2), "MIDDLE", "case2: renewed heavy fire must restore MIDDLE behind bag fence"] call BCT_assertEqual;
(group _u2) setCombatMode "BLUE";
_u2 setUnitCombatMode "BLUE";
[_u2] call bcombat_fnc_task_clear;

// Discretionary "threat lost" ordering: defer only "threat lost", never max hold or order/anchor exits.
isNil {
	_u2 setVariable ["bcombat_suppression_level", 0];
	_u2 setVariable ["bcombat_suppression_time", time - 30];
	[_u2, time - 5, time + 40, 5, objNull] call bcombat_fnc_cover_hold_begin;
	_u2 forgetTarget _t2;
	[_u2, true] call bcombat_fnc_task_rejoin;
};
// Wait: forgetTarget makes threat lost; deferred call must keep the hold for one-tick initiative check.
private _keptDeferred = [_u2, "move"] call bcombat_fnc_owner_holds;
[_u2, false] call bcombat_fnc_task_rejoin;
private _releasedNormal = !([_u2, "move"] call bcombat_fnc_owner_holds);
[_keptDeferred, "case2: deferred task_rejoin should defer threat-lost release within the tick"] call BCT_assertTrue;
[_releasedNormal, "case2: normal task_rejoin must release threat-lost immediately"] call BCT_assertTrue;

// Hard release (max hold reached) must NEVER be deferred.
isNil {
	doStop _u2;
	[_u2, group _u2 call { leader _this }, getPosATL _u2, []] call bcombat_fnc_cover_claim_move;
	[_u2, "move", ["STOP", getPosATL _u2]] call bcombat_fnc_owner_note_issued;
	[_u2, time - 20, time - 1, 5, objNull] call bcombat_fnc_cover_hold_begin;
	[_u2, true] call bcombat_fnc_task_rejoin;
};
[!([_u2, "move"] call bcombat_fnc_owner_holds), "case2: max-hold release must never be deferred"] call BCT_assertTrue;

// =========================================================================
// Case 3: Fully blocking 2.6 m tall wall. Never rises; releases cleanly.
// =========================================================================
([[5200, 1200, 0], [["Land_Stone_8m_F", [0, 0, 0]]], [0, -1.2, 0], [0, 60, 0]] call _makeHold) params ["_u3", "", "_t3"];
private _e3 = [_u3, _t3, true, true] call _evalHold;
[_e3 select 0, "recover", format ["case3: fully blocking tall wall must choose recover (opts=%1)", _e3 select 2]] call BCT_assertEqual;
[(_e3 select 3) getOrDefault ["riseStance", ""], "", "case3: tall wall must offer no rise stance"] call BCT_assertEqual;
[_u3 getVariable ["bcombat_peek_stance", ""], "", "case3: tall wall must never set peek_stance"] call BCT_assertEqual;

// =========================================================================
// Case 4a: Mandatory perceived-knowledge control — unseen move behind occlusion.
// Soldier sees enemy at P0, ducks behind bag fence; enemy teleports unseen behind
// a distant tall wall where aimPos is 100% occluded even from Up, while P0 stays open.
// Soldier must rise ONCE to inspect P0, fire 0 shots, drop back, mark inspected,
// and refuse to oscillate on a subsequent evaluation with backoff cleared.
// =========================================================================
private _base4 = [5550, 1200, 0];
private _hideWall = createVehicle ["Land_Stone_8m_F", _base4 vectorAdd [30, 88, 0], [], 0, "CAN_COLLIDE"];
_hideWall setDir 0;
_hideWall setPosATL (_base4 vectorAdd [30, 88, 0]);
_cleanup pushBack _hideWall;
([_base4, [["Land_HBarrier_3_F", [0, 0, -0.23]]], [0, -1.55, 0], [0, 75, 0]] call _makeHold) params ["_u4", "", "_t4"];
[_u4, 1, 20, time + 30, time + 45, time + 60, _t4] call bcombat_fnc_fsm_trigger;
[{ stance _u4 == "CROUCH" }, 4, 0.05] call BCT_waitUntil;
private _p0ASL = ([_u4, _t4] call bcombat_fnc_get_threat_anchor) select 1;

// Move target unseen behind the distant tall wall (no new sighting/reveal).
_t4 setPosATL (_base4 vectorAdd [30, 90, 0]);
sleep 0.2;
private _upEye4 = (getPosASL _u4) vectorAdd [0, 0, 1.53];
[([_u4, "VIEW", _t4] checkVisibility [_upEye4, aimPos _t4]) <= bcombat_visibility_threshold, "case4a fixture: relocated target aimPos must be occluded from Up"] call BCT_assertTrue;
[([_u4, "VIEW", _t4] checkVisibility [_upEye4, _p0ASL]) > bcombat_visibility_threshold, "case4a fixture: perceived P0 must remain visible from Up"] call BCT_assertTrue;

_u4 setVariable ["BCT_shots4", 0];
_u4 addEventHandler ["FiredMan", { params ["_who"]; _who setVariable ["BCT_shots4", (_who getVariable ["BCT_shots4", 0]) + 1]; }];

_u4 setVariable ["bcombat_suppression_level", 10];
_u4 setVariable ["bcombat_suppression_time", time - 5];
_u4 setVariable ["bcombat_initiative", nil];
private _e4 = [_u4, _t4, true, false] call _evalHold;
[_e4 select 0, "rise", format ["case4a: must rise once to inspect perceived P0 without cheating via aimPos (opts=%1)", _e4 select 2]] call BCT_assertEqual;
[_e4 select 4, "fire", "case4a: observation rise should start fire task"] call BCT_assertEqual;
private _rose4 = [{ (_u4 getVariable ["bcombat_peek_stance", ""]) == "Up" && { stance _u4 == "STAND" } }, 5, 0.05] call BCT_waitUntil;
[_rose4, format ["case4a: soldier must physically rise to inspect P0 (peek=%1 stance=%2)", _u4 getVariable ["bcombat_peek_stance", ""], stance _u4]] call BCT_assertTrue;

// Wait for observation window to finish and drop back into cover.
private _dropped4 = [{ (_u4 getVariable ["bcombat_peek_stance", ""]) == "" && { !([_u4] call bcombat_fnc_has_task) } }, 8, 0.1] call BCT_waitUntil;
[_dropped4, format ["case4a: observation rise must end and clear peek after failing to reacquire (peek=%1 task=%2)", _u4 getVariable ["bcombat_peek_stance", ""], [_u4] call bcombat_fnc_task_get_name]] call BCT_assertTrue;
[_u4 getVariable ["BCT_shots4", 0], 0, "case4a: must fire zero shots when P0 is visibly empty"] call BCT_assertEqual;
private _insp4 = [_u4, "inspected", []] call bcombat_fnc_cover_field;
[_insp4 isNotEqualTo [], "case4a: hold must record inspected anchor after empty look"] call BCT_assertTrue;

// Clear backoff timer and wait for crouch: must NOT bob up again for the same unchanged anchor!
(group _u4) setCombatMode "BLUE";
_u4 setUnitCombatMode "BLUE";
[{ stance _u4 == "CROUCH" }, 5, 0.05] call BCT_waitUntil;
_u4 setVariable ["bcombat_initiative", nil];
_u4 setVariable ["bcombat_task_end_time", time - 10];
private _e4Repeat = [_u4, _t4, true, true] call _evalHold;
[_e4Repeat select 0, "recover", format ["case4a: must not repeat rise for already-inspected anchor (opts=%1)", _e4Repeat select 2]] call BCT_assertEqual;
[_e4Repeat select 4, "", "case4a: repeat evaluation must not launch a second rise"] call BCT_assertEqual;

// Case 4b: Unseen move to open rear outside gaze cone (raw checkVisibility > 0.5).
private _base4b = [5900, 1200, 0];
([_base4b, [["Land_HBarrier_3_F", [0, 0, -0.23]]], [0, -1.55, 0], [0, 75, 0]] call _makeHold) params ["_u4b", "", "_t4b"];
private _p0bASL = ([_u4b, _t4b] call bcombat_fnc_get_threat_anchor) select 1;
_t4b setPosATL (_base4b vectorAdd [0, -40, 0]);
[{ ([_u4b, _u4b targetKnowledge _t4b, time] call bcombat_fnc_sight_fix) isEqualTo [] }, 4, 0.1] call BCT_waitUntil;
sleep 0.2;
[([_u4b, _t4b] call bcombat_fnc_visibility) > bcombat_visibility_threshold, "case4b fixture: raw omnidirectional checkVisibility to rear target should be > 0.5"] call BCT_assertTrue;
private _reacq4b = ([_u4b, _t4b, _p0bASL] call bcombat_fnc_reacquired_target) select 0;
[!_reacq4b, "case4b: unseen target behind soldier must not be treated as visually reacquired while watching north"] call BCT_assertTrue;

// Case 4c: Destroyed target yields no rise; changed bearing clears inspected lock.
_t4 allowDamage true;
_t4 setDamage 1;
private _e4Dead = [_u4, _t4, false, true] call _evalHold;
[_e4Dead select 0, "recover", "case4c: dead target must not produce rise"] call BCT_assertEqual;

// Record an old inspected anchor on _u4b and test a fresh personal sighting at a new bearing (> 2.5 m).
[_u4b, _t4b, _p0bASL vectorAdd [20, 0, 0], time - 5] call bcombat_fnc_cover_note_inspected;
private _sit4c = [_u4b, _t4b] call bcombat_fnc_cover_hold_situation;
[!(_sit4c getOrDefault ["alreadyInspected", true]), "case4c: bearing shift > 2.5 m must clear prior inspected flag"] call BCT_assertTrue;

// =========================================================================
// Case 5: Native ATTACK command family, target-role separation & probe cost.
// =========================================================================
private _base5 = [6250, 1200, 0];
([_base5, [["Land_HBarrier_3_F", [0, 0, -0.23]]], [0, -1.55, 0], [0, 75, 0], "RED"] call _makeHold) params ["_u5", "_ldr5", "_t5"];
// Separate cover-motivating threat to the south (where there is no fence) vs focus north, verifying
// screenThreat is preserved distinctly from focus when _holdThreat differs.
private _flank5 = [east, _base5 vectorAdd [0, -60, 0]] call BCT_spawnUnit;
_flank5 allowDamage false;
_flank5 disableAI "ALL";
removeAllWeapons _flank5;
_cleanup pushBack _flank5;
[_flank5, 8] call BCT_waitUnitInit;
_u5 reveal [_flank5, 4];
[{ ((_u5 targetKnowledge _flank5) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;
private _sit5 = createHashMap;
isNil {
	[_u5, time + 5, time + 60, 5, _flank5] call bcombat_fnc_cover_hold_begin;
	_sit5 = [_u5, _t5] call bcombat_fnc_cover_hold_situation;
};
[_sit5 getOrDefault ["screenThreat", objNull], _flank5, "case5: screenThreat should reflect hold-motivating threat when distinct"] call BCT_assertEqual;
[_sit5 getOrDefault ["focus", objNull], _t5, "case5: focus should keep engagement target distinct from screenThreat"] call BCT_assertEqual;

// Restore _t5 as hold threat and exercise live RED ATTACK stacked over buried STOP.
[_u5, time + 5, time + 60, 5, _t5] call bcombat_fnc_cover_hold_begin;
_ldr5 enableAI "TARGET";
_ldr5 enableAI "AUTOTARGET";
_ldr5 enableAI "FSM";
_ldr5 reveal [_t5, 4];
(group _u5) setCombatMode "RED";
_u5 setUnitCombatMode "RED";
_u5 doTarget _t5;
private _gotAtk5 = [{ [_u5] call bcombat_fnc_in_engine_attack }, 8, 0.1] call BCT_waitUntil;
if (_gotAtk5) then {
	private _sitAtk = [_u5, _t5] call bcombat_fnc_cover_hold_situation;
	[_sitAtk getOrDefault ["engineAttack", false], format ["case5: in_engine_attack should be true under %1", currentCommand _u5]] call BCT_assertTrue;
	[[_u5, "move"] call bcombat_fnc_owner_holds, "case5: cover hold claim must survive stacked ATTACK"] call BCT_assertTrue;
	// Release hold and confirm no buried STOP strands the unit once target dies.
	isNil {
		[_u5, time - 1, time - 1, 5, _t5] call bcombat_fnc_cover_hold_begin;
		[_u5, false] call bcombat_fnc_task_rejoin;
	};
	private _rel5 = [{ !([_u5, "move"] call bcombat_fnc_owner_holds) }, 5, 0.1] call BCT_waitUntil;
	[_rel5, "case5: cover hold under ATTACK should release on max hold"] call BCT_assertTrue;
} else {
	diag_log format ["[BCOMBAT_TEST] INFO case5: live RED fixture did not enter ATTACK (cmd=%1), skipping stacked-ATTACK check", currentCommand _u5];
};

// Runtime probe cost check over 10 synchronous evaluations.
private _tStart = diag_tickTime;
for "_i" from 1 to 10 do {
	private _s = [_u1, _t1] call bcombat_fnc_cover_hold_situation;
	[_u1, _s] call bcombat_fnc_cover_hold_choice;
};
private _msPerCall = ((diag_tickTime - _tStart) * 1000) / 10;
diag_log format ["[BCOMBAT_TEST] INFO cover_hold assessment cost=%1 ms/call", _msPerCall toFixed 3];
[_msPerCall < 15, format ["case5: cover_hold assessment should stay fast (< 15 ms/call, got %1)", _msPerCall toFixed 3]] call BCT_assertTrue;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allow_initiative = _savedAllow;
bcombat_initiative_lull = _savedLull;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_contact_cover = _savedContact;
bcombat_debug_enable = _savedDebug;
bcombat_player_positions_until = -1;
