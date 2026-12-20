// Mechanism probes on small AI-led groups facing one harmless contact. The driver never assigns the attack.
//   mech_rel_a, _b, _c   An established ATTACK on a subordinate (the subject), then one intervention. See AA_relSpecs.
//   mech_pre_a, _b       One subordinate treated before contact is revealed; the other two are controls.
//   mech_pre_c, _d       Every subordinate (or only the leader, for leader_*) treated before reveal.
//   mech_ind_y, _r, _y90 Contact at 220 m (90 m for _y90). One subordinate receives a command that bCombat itself
//                        uses, 6 s after reveal.
params ["_window", "_case"];
private _kind = (_case splitString "_") select 1;
private _set = (_case splitString "_") param [2, "a"];
// [name, doStop all subordinates before reveal, hidden doMove at t0, intervention at t0 (t0+1 if hidden),
//  command at t0+1 ("" none, "doMove", "moveTo"), undo after (s, -1 never), observe until (s)]
private _rel = {
	params ["_name", ["_move", "doMove"]];
	[_name, false, false, _name, _move, 9, 18]
};
AA_relSpecs = createHashMapFromArray [
	["a", [["none_doMove", false, false, "", "doMove", 9, 18], ["none_moveTo", false, false, "", "moveTo", 9, 18],
		["grp_noAttack"] call _rel, ["unit_yellow"] call _rel, ["unit_green"] call _rel, ["unit_blue"] call _rel,
		["target_off"] call _rel, ["follow"] call _rel, ["stop"] call _rel]],
	["b", [["none_none", false, false, "", "", 9, 18], ["aware"] call _rel, ["fsm_off"] call _rel, ["tgt_null"] call _rel,
		["cmd_stop"] call _rel, ["cmd_follow"] call _rel, ["join_temp"] call _rel, ["blue_pulse"] call _rel,
		["blue_pulse_follow"] call _rel]],
	["c", [["c_none_stay", false, false, "", "", -1, 30], ["c_pulse_stay", false, false, "blue_pulse", "", -1, 30],
		["c_pulse_moveTo", false, false, "blue_pulse", "moveTo", -1, 30], ["c_hold3_stay", false, false, "unit_blue", "", 3, 30],
		["c_prior_none", true, false, "", "", -1, 30], ["c_prior_pulse", true, false, "blue_pulse", "", -1, 30],
		["c_hidden_none", false, true, "", "", -1, 30], ["c_hidden_pulse", false, true, "blue_pulse", "", -1, 30],
		["c_white_pulse", false, false, "white_pulse", "", -1, 30]]],
	["d", [["d_none", false, false, "", "", -1, 30], ["d_pulse_doMove", false, false, "pulse_doMove", "", -1, 30],
		["d_pulse_doMove_far", false, false, "pulse_doMove_far", "", -1, 30], ["d_pulse_watch", false, false, "pulse_watch", "", -1, 30],
		["d_none_grpYellow", false, false, "grp_yellow_after", "", 3, 30], ["d_pulse_grpYellow", false, false, "pulse_grp_yellow", "", 3, 30],
		["d_leader_pulse", false, false, "leader_pulse", "", -1, 30], ["d_hidden_pulse", false, true, "pulse", "", -1, 30],
		["d_pulse_stay", false, false, "pulse", "", -1, 30]]]
];
private _plans = switch (_kind) do {
	case "rel": { (AA_relSpecs getOrDefault [_set, []]) apply { _x select 0 } };
	case "pre": {
		createHashMapFromArray [
			["a", ["none", "unit_yellow", "unit_green", "target_off", "target_only", "autotarget_only", "aware", "fsm_off", "own_doMove"]],
			["b", ["none", "own_doStop", "watch_pos", "speed0", "unit_white", "grp_noAttack", "own_moveTo", "pre_doTarget", "cover_off"]],
			["c", ["none", "unit_yellow", "unit_green", "target_off", "aware", "fsm_off", "own_doStop", "own_doMove", "grp_noAttack"]],
			["d", ["none", "unit_white", "speed0", "watch_pos", "cover_off", "own_moveTo", "unit_blue", "leader_yellow", "leader_target_off"]]
		] getOrDefault [_set, []]
	};
	case "ind": { ["none", "doTarget", "doWatch_obj", "doFire", "doTarget_doFire", "doTarget_suppress", "commandTarget", "reveal_watchPos", "doSuppressiveFire"] };
	default { [] };
};
if (_plans isEqualTo []) exitWith { false };
private _treatAll = _kind == "pre" && { _set in ["c", "d"] };
call AA_fullDetail;
call AA_wrapOwner;
AA_period = 0.25;
private _dist = [90, 220] select (_kind == "ind" && { _set != "y90" });
private _mode = ["RED", "YELLOW"] select (_kind == "ind" && { _set in ["y", "y90"] });
private _objects = [];
private _all = [];
private _sites = [];
for "_i" from 0 to 8 do {
	private _base = [_i] call AA_site;
	private _plan = _plans select ((_i + AA_cycle) mod 9);
	private _west = [west, _base, ["B_Soldier_TL_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F"]] call AA_squad;
	private _east = [east, _base vectorAdd [4, _dist, 0], ["O_Soldier_F"], AA_line, false, 180] call AA_squad;
	private _e = _east select 0;
	_e disableAI "MOVE";
	_e disableAI "FIREWEAPON";
	_e setUnitPos "UP";
	private _g = group (_west select 0);
	(_west select 0) disableAI "PATH";
	_g setCombatMode _mode;
	_g setBehaviour "COMBAT";
	{ [_x, _i, "w", _forEachIndex] call AA_watch } forEach _west;
	[_e, _i, "e", 0] call AA_watch;
	// Does a unit-level combat mode change (the pulse) reach a mission's group combat-mode handler?
	_g setVariable ["AA_site", _i];
	_g addEventHandler ["CombatModeChanged", { params ["_g", ["_m", ""]]; ["ev", (time - AA_t0) call AA_r2, "CombatModeChanged", _g getVariable ["AA_site", -1], _m] call AA_log; }];
	["site", _i, _base, _kind, _set, _plan, _dist, _mode] call AA_log;
	AA_tracks pushBack [_i, _west, _east];
	_sites pushBack [_i, _west, _e, _plan, _base];
	_objects append _west;
	_objects append _east;
	_all append _west;
	_all append _east;
};
private _ok = [_all] call AA_waitInit;
["ready", _ok, time - AA_t0] call AA_log;
AA_t0 = time;
call AA_startSampler;

AA_isAttack = { currentCommand _this in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] };
AA_side = { params ["_u", "_i"]; (getPosATL _u) vectorAdd [[20, -20] select (_i mod 2), -5, 0] };
AA_far = { params ["_u", "_i"]; (getPosATL _u) vectorAdd [[40, -40] select (_i mod 2), -10, 0] };

// Apply (true) or undo (false) one named intervention on _s.
AA_apply = {
	params ["_name", "_s", "_g", "_e", "_on", "_site"];
	private _leader = leader _g;
	switch (_name) do {
		case "": {};
		case "grp_noAttack": { _g enableAttack !_on; };
		case "unit_yellow": { _s setUnitCombatMode (["RED", "YELLOW"] select _on); };
		case "unit_green": { _s setUnitCombatMode (["RED", "GREEN"] select _on); };
		case "unit_blue": { _s setUnitCombatMode (["RED", "BLUE"] select _on); };
		case "unit_white": { _s setUnitCombatMode (["RED", "WHITE"] select _on); };
		// One frame of the mode, then back to the group's mode on the next frame.
		case "blue_pulse": { if (_on) then { _s setUnitCombatMode "BLUE"; [_s, { (_this select 0) setUnitCombatMode "RED" }] call AA_nextFrame; }; };
		case "pulse": { if (_on) then { [_s] call AA_pulse; }; };
		case "pulse_doMove";
		case "pulse_doMove_far": {
			if (_on) then {
				private _p = [[_s, _site] call AA_side, [_s, _site] call AA_far] select (_name == "pulse_doMove_far");
				[_s] call AA_pulse;
				_s doMove _p;
				["move", (time - AA_t0) call AA_r2, _site, _west find _s, _p, "pulse+doMove", currentCommand _s] call AA_log;
			};
		};
		case "pulse_watch": {
			if (_on) then {
				[_s, _site] spawn {
					params ["_s", "_site"];
					private _end = time + 30;
					while { time < _end && { alive _s } } do {
						if (_s call AA_isAttack && { [_s] call AA_pulse }) then { ["pulse", (time - AA_t0) call AA_r2, _site] call AA_log; };
						sleep 0.1;
					};
				};
			};
		};
		case "grp_yellow_after": { if (!_on) then { _g setCombatMode "YELLOW"; }; };
		case "pulse_grp_yellow": { if (_on) then { [_s] call AA_pulse; } else { _g setCombatMode "YELLOW"; }; };
		case "leader_pulse": { if (_on) then { [_leader] call AA_pulse; }; };
		case "white_pulse": { if (_on) then { _s setUnitCombatMode "WHITE"; [_s, { (_this select 0) setUnitCombatMode "RED" }] call AA_nextFrame; }; };
		case "blue_pulse_follow": { if (_on) then { _s setUnitCombatMode "BLUE"; _s doFollow _leader; [_s, { (_this select 0) setUnitCombatMode "RED" }] call AA_nextFrame; }; };
		case "target_off": { if (_on) then { _s disableAI "TARGET"; _s disableAI "AUTOTARGET"; } else { _s enableAI "TARGET"; _s enableAI "AUTOTARGET"; }; };
		case "target_only": { if (_on) then { _s disableAI "TARGET"; } else { _s enableAI "TARGET"; }; };
		case "autotarget_only": { if (_on) then { _s disableAI "AUTOTARGET"; } else { _s enableAI "AUTOTARGET"; }; };
		case "aware": { if (_on) then { _s disableAI "AUTOCOMBAT"; _s setCombatBehaviour "AWARE"; } else { _s enableAI "AUTOCOMBAT"; _s setCombatBehaviour "COMBAT"; }; };
		case "fsm_off": { if (_on) then { _s disableAI "FSM"; } else { _s enableAI "FSM"; }; };
		case "cover_off": { if (_on) then { _s disableAI "COVER"; } else { _s enableAI "COVER"; }; };
		case "follow": { if (_on) then { _s doFollow _leader; }; };
		case "stop": { if (_on) then { doStop _s; }; };
		case "tgt_null": { if (_on) then { _s doTarget objNull; _s doWatch objNull; }; };
		case "cmd_stop": { if (_on) then { commandStop [_s]; }; };
		case "cmd_follow": { if (_on) then { [_s] commandFollow _leader; }; };
		case "join_temp": {
			if (_on) then {
				private _tmp = createGroup [west, true];
				_s setVariable ["AA_home", _g];
				[_s] joinSilent _tmp;
				_tmp setCombatMode "RED";
				_tmp setBehaviour "COMBAT";
			} else {
				[_s] joinSilent (_s getVariable ["AA_home", _g]);
			};
		};
		case "own_doMove": { if (_on) then { _s doMove ([_s, _site] call AA_side); }; };
		case "own_moveTo": { if (_on) then { _s moveTo ([_s, _site] call AA_side); }; };
		case "own_doStop": { if (_on) then { doStop _s; }; };
		case "watch_pos": { if (_on) then { _s doWatch ((getPosATL _s) vectorAdd [0, 50, 1.5]); } else { _s doWatch objNull; }; };
		case "speed0": { _s forceSpeed ([-1, 0] select _on); };
		case "pre_doTarget": { if (_on) then { _s reveal [_e, 1.5]; _s doTarget _e; }; };
		case "leader_yellow": { _leader setUnitCombatMode (["RED", "YELLOW"] select _on); };
		case "leader_target_off": { if (_on) then { _leader disableAI "TARGET"; _leader disableAI "AUTOTARGET"; } else { _leader enableAI "TARGET"; _leader enableAI "AUTOTARGET"; }; };
		case "doTarget": { if (_on) then { _s doTarget _e; }; };
		case "doWatch_obj": { if (_on) then { _s doWatch _e; }; };
		case "doFire": { if (_on) then { _s doFire _e; }; };
		case "doTarget_doFire": { if (_on) then { _s doTarget _e; _s doFire _e; }; };
		case "doTarget_suppress": { if (_on) then { _s doTarget _e; _s suppressFor 6; }; };
		case "commandTarget": { if (_on) then { [_s] commandTarget _e; }; };
		case "reveal_watchPos": { if (_on) then { _s reveal [_e, 4]; _s doWatch (getPosATL _e vectorAdd [0, 0, 1.5]); }; };
		case "doSuppressiveFire": { if (_on) then { _s doSuppressiveFire _e; }; };
		default { ["unknown", _name] call AA_log; };
	};
	["act", (time - AA_t0) call AA_r2, _site, _name, _on, currentCommand _s, group _s == _g, unitCombatMode _s, attackEnabled _g, _west find _s] call AA_log;
};

private _handles = [];
{
	_x params ["_i", "_west", "_e", "_plan", "_base"];
	private _spec = if (_kind == "rel") then { (AA_relSpecs get _set) select (((AA_relSpecs get _set) apply { _x select 0 }) find _plan) } else { [] };
	private _h = [_i, _west, _e, _plan, _kind, _spec, _treatAll] spawn {
		params ["_i", "_west", "_e", "_plan", "_kind", "_spec", "_treatAll"];
		private _g = group (_west select 0);
		private _subs = _west select [1];
		private _start = time;
		switch (_kind) do {
			case "rel": {
				_spec params ["_name", "_prior", "_hidden", "_act", "_cmd", "_undo", "_obs"];
				if (_prior) then { { doStop _x } forEach _subs; ["prior", _i, _subs apply { currentCommand _x }] call AA_log; sleep 1; };
				{ _x reveal [_e, 4] } forEach _west;
				["reveal", _i, (time - AA_t0) call AA_r2] call AA_log;
				private _s = objNull;
				private _since = -1;
				waitUntil {
					sleep 0.1;
					private _q = _subs select { _x call AA_isAttack && { getAttackTarget _x == _e || { assignedTarget _x == _e } } };
					if (_q isEqualTo []) then { _since = -1; } else {
						if (_since < 0 || { !(_s in _q) }) then { _since = time; _s = _q select 0; };
					};
					(_since >= 0 && { time - _since >= 1 }) || { time - _start > 25 }
				};
				if (isNull _s || { _since < 0 } || { time - _since < 1 }) exitWith { ["qual", _i, false, (time - AA_t0) call AA_r2] call AA_log; };
				private _si = _west find _s;
				["qual", _i, true, (time - AA_t0) call AA_r2, _si, getPosATL _s, expectedDestination _s] call AA_log;
				private _tq = time;
				private _p = [_s, _i] call AA_side;
				if (_hidden) then {
					_s doMove _p;
					["move", (time - AA_t0) call AA_r2, _i, _si, _p, "doMove", currentCommand _s] call AA_log;
					sleep 1;
				};
				[_act, _s, _g, _e, true, _i] call AA_apply;
				if (!_hidden && { _cmd != "" }) then {
					sleep 1;
					if (_cmd == "moveTo") then { _s moveTo _p; } else { _s doMove _p; };
					["move", (time - AA_t0) call AA_r2, _i, _si, _p, _cmd, currentCommand _s] call AA_log;
				};
				if (_undo >= 0) then {
					waitUntil { sleep 0.1; time - _tq >= _undo };
					[_act, _s, _g, _e, false, _i] call AA_apply;
				};
				waitUntil { sleep 0.1; time - _tq >= _obs };
				["done", _i, (time - AA_t0) call AA_r2] call AA_log;
			};
			case "pre": {
				private _treated = if (_treatAll) then { [_subs, [leader _g]] select (_plan find "leader_" == 0) } else { [_subs select 0] };
				if (_plan == "grp_noAttack") then { _g enableAttack false; ["act", (time - AA_t0) call AA_r2, _i, _plan, true, "", true, "", attackEnabled _g, -1] call AA_log; } else {
					{ [_plan, _x, _g, _e, true, _i] call AA_apply; } forEach _treated;
				};
				sleep 1;
				{ _x reveal [_e, 4] } forEach _west;
				["reveal", _i, (time - AA_t0) call AA_r2, _treated apply { _west find _x }] call AA_log;
				waitUntil { sleep 0.1; time - _start >= 26 };
				["done", _i, (time - AA_t0) call AA_r2] call AA_log;
			};
			case "ind": {
				{ _x reveal [_e, 4] } forEach _west;
				["reveal", _i, (time - AA_t0) call AA_r2] call AA_log;
				waitUntil { sleep 0.1; time - _start >= 6 };
				[_plan, _subs select 0, _g, _e, true, _i] call AA_apply;
				waitUntil { sleep 0.1; time - _start >= 26 };
				["done", _i, (time - AA_t0) call AA_r2] call AA_log;
			};
		};
	};
	_handles pushBack _h;
} forEach _sites;
private _deadline = time + _window;
waitUntil { sleep 0.5; (_handles findIf { !scriptDone _x }) < 0 || { time > _deadline } };
["finished", (_handles findIf { !scriptDone _x }) < 0, (time - AA_t0) call AA_r2] call AA_log;
[_objects] call AA_finish;
_ok
