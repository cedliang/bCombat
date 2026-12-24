// The study's ambush of a walking squad, fought on nine separate fields at once, each field by a squad of another arm.
// The fields swap arms from wave to wave and from mission to mission, so machine load, time and ground are shared evenly.
//
// Arms (the squad only; the ambushers are Arma's own soldiers in every arm):
//   N       Arma's own danger handling: class with fsmDanger "-", outside bCombat's allowed groups
//   X       outside bCombat's allowed groups: the mod's danger FSM is installed and runs its fallback
//   XB      as X, without the fallback's 4-8 s stop. Builds from 24 December 2026 have no such stop, and X is XB
//   FAR     inside the allowed groups but beyond the detail distance from any player
//   B       bCombat. Suffixes after "-" cut one thing out of it, "+" joins several:
//     skill   suppression no longer lowers aiming accuracy and spotting
//     stance  bCombat asks for no stance (no suppression posture, no raise to peek)
//     fire    no fire task and no suppressive burst (no doTarget, doWatch, doFire, firing pause or suppressFor)
//     danger  bCombat does not switch the group to COMBAT itself
//     level   passes, hits and contact raise no suppression level and open no stance window
//     tasks   no bCombat task of any kind and no initiative
//     reveal  no confirmation of a contact it sees
//     all     every one of these
//     b02     suppressive bursts of 0.2 s for riflemen, the value the benchmark missions force, instead of 1.5 s
//     cover   the Reactive Cover setting reads off for this soldier (only useful with the setting on)
//     run     he never runs to cover, but still ducks and stays behind cover he is at
//     hold    he runs to cover and is handed back on arrival, without a hold
//     hop     no direct hop: the run is Arma's own movement all the way
//     late    no voluntary action, no Halt Cover and no alertness from gunfire
//     order   the fire task names its target with doTarget instead of doFire (shipped from 24 December 2026)
//   Three suffixes switch an experimental setting on for the soldier instead (builds that have them):
//     look    Look Before Lying Down
//     fight   Fight From Cover
//     answer  Answer Close Fire. With "wide" its range has no limit
params ["_launch", "_mission", "_scene", "_arms", "_waves", "_coverOn"];
_scene params ["_kind", "_range", ["_window", 20], ["_lanes", 9], ["_lethal", false], ["_mode", "YELLOW"], ["_advance", false], ["_foes", 3]];
private _loaded = _launch != "native";
private _walk = 8;
private _bearing = 35;

// Event times by [kind, [field, soldier]].
FCA_shot = { (FCA_events getOrDefault [_this, [], true]) pushBack time; };

if (_loaded) then {
	bcombat_degradation_distance = -1;
	bcombat_player_positions_until = -1;
	bcombat_allow_cover = _coverOn;
	bcombat_allowed_groups = [grpNull];
	FCA_cut = { _this select 1 in ((_this select 0) getVariable ["FCA_cuts", []]) };
	FCA_orig = createHashMapFromArray ([
		"suppression_apply_skills", "stance_set", "task_fire_raise", "task_set", "suppress", "danger",
		"suppression_accumulate", "initiative_try", "reveal", "danger_fallback_may_stop", "is_in_detail_range",
		"cover_situation", "cover_hold_begin", "hop_eligibility", "halt_try", "alert_raise", "owner_log", "evasive_cover"
	] apply { [_x, missionNamespace getVariable ["bcombat_fnc_" + _x, {}]] });
	FCA_count = {
		params ["_u", "_what"];
		private _n = _u getVariable "FCA_n";
		if (!isNil "_n") then { _n set [_what, (_n getOrDefault [_what, 0]) + 1]; };
	};
	bcombat_fnc_suppression_apply_skills = {
		if ([_this select 0, "skill"] call FCA_cut) then { _this = [_this select 0, 0]; };
		_this call (FCA_orig get "suppression_apply_skills")
	};
	bcombat_fnc_stance_set = {
		if ([_this select 0, "stance"] call FCA_cut) exitWith { "" };
		private _r = _this call (FCA_orig get "stance_set");
		if (_r != "") then { [_this select 0, "stance " + _r] call FCA_count; };
		_r
	};
	bcombat_fnc_task_fire_raise = {
		if ([_this select 0, "stance"] call FCA_cut) exitWith { false };
		_this call (FCA_orig get "task_fire_raise")
	};
	bcombat_fnc_task_set = {
		params ["_u", ["_task", ""]];
		if ([_u, "tasks"] call FCA_cut || { _task == "bcombat_fnc_task_fire" && { [_u, "fire"] call FCA_cut } }
			|| { _task == "bcombat_fnc_task_move_to_cover" && { [_u, "run"] call FCA_cut } }) exitWith { false };
		private _r = _this call (FCA_orig get "task_set");
		if (_r) then {
			[_u, _task select [12]] call FCA_count;
			private _plan = (_this param [3, []]) param [2, []];
			if (_plan isEqualType [] && { (_plan param [3, ""]) isEqualTo "pressed" }) then { [_u, "pressed rise"] call FCA_count; };
		};
		_r
	};
	bcombat_fnc_suppress = {
		params ["_u", "_enemy", ["_duration", -1]];
		if ([_u, "fire"] call FCA_cut) exitWith { false };
		if ([_u, "b02"] call FCA_cut && { !([currentWeapon _u] call bcombat_fnc_is_mgun) }) then { _duration = 0.2; };
		private _r = [_u, _enemy, _duration] call (FCA_orig get "suppress");
		if (_r) then { [_u, "suppress"] call FCA_count; };
		_r
	};
	bcombat_fnc_danger = {
		if ([_this select 0, "danger"] call FCA_cut) exitWith {};
		_this call (FCA_orig get "danger")
	};
	bcombat_fnc_suppression_accumulate = {
		if ([_this select 0, "level"] call FCA_cut) exitWith { false };
		_this call (FCA_orig get "suppression_accumulate")
	};
	bcombat_fnc_initiative_try = {
		if ([_this select 0, "tasks"] call FCA_cut || { [_this select 0, "late"] call FCA_cut }) exitWith { "" };
		_this call (FCA_orig get "initiative_try")
	};
	bcombat_fnc_halt_try = {
		if ([_this select 0, "late"] call FCA_cut) exitWith { "" };
		_this call (FCA_orig get "halt_try")
	};
	bcombat_fnc_alert_raise = {
		if ([_this select 0, "late"] call FCA_cut) exitWith { false };
		_this call (FCA_orig get "alert_raise")
	};
	// Without a search the comparison still has staying, carrying on and pressing on.
	bcombat_fnc_cover_situation = {
		private _s = _this call (FCA_orig get "cover_situation");
		if ([_this select 0, "run"] call FCA_cut) then { _s set ["search", "disabled"]; };
		_s
	};
	bcombat_fnc_cover_hold_begin = {
		if ([_this select 0, "hold"] call FCA_cut) exitWith { [_this select 0, "move"] call bcombat_fnc_owner_release; false };
		_this call (FCA_orig get "cover_hold_begin")
	};
	bcombat_fnc_hop_eligibility = {
		if ([_this select 0, "hop"] call FCA_cut) exitWith { ["disabled"] };
		_this call (FCA_orig get "hop_eligibility")
	};
	// What became of each run and hold, and what each close round was answered with.
	FCA_note = {
		params ["_u", "_text"];
		private _notes = _u getVariable "FCA_notes";
		if (!isNil "_notes") then { _notes pushBack format ["%1~%2", time toFixed 2, _text]; };
	};
	bcombat_fnc_owner_log = {
		[_this select 0, (_this select [1, 4]) joinString "|"] call FCA_note;
		_this call (FCA_orig get "owner_log")
	};
	bcombat_fnc_evasive_cover = {
		private _r = _this call (FCA_orig get "evasive_cover");
		// Which option won, where a comparison was made just now.
		((_this select 0) getVariable ["bcombat_cover_decision", [-1, ""]]) params ["_at", "_won"];
		[_this select 0, format ["answer|%1|%2|%3", _r, _this param [5, ""], ["", _won] select (_at == time)]] call FCA_note;
		_r
	};
	bcombat_fnc_reveal = {
		if ([_this select 0, "reveal"] call FCA_cut) exitWith {};
		_this call (FCA_orig get "reveal")
	};
	// Builds from 24 December 2026 have no fallback stop: X and XB are then the same arm.
	if (!isNil "bcombat_fnc_danger_fallback_may_stop") then { bcombat_fnc_danger_fallback_may_stop = {
		if ([_this select 0, "nostop"] call FCA_cut) exitWith { false };
		private _r = _this call (FCA_orig get "danger_fallback_may_stop");
		if (_r) then { [_this select 0, "fallback stop"] call FCA_count; };
		_r
	}; };
	bcombat_fnc_is_in_detail_range = {
		if ([_this select 0, "far"] call FCA_cut) exitWith { false };
		_this call (FCA_orig get "is_in_detail_range")
	};
};
if (_loaded) then {
	// The setting is global, so for one soldier it is switched off around every function that reads it about him.
	{
		private _name = "bcombat_fnc_" + _x;
		private _code = missionNamespace getVariable _name;
		FCA_orig set ["cover:" + _x, _code];
		missionNamespace setVariable [_name, compile format ['
			if !([_this select 0, "cover"] call FCA_cut) exitWith { _this call (FCA_orig get "cover:%1") };
			private "_r";
			private _args = _this;
			isNil {
				private _saved = bcombat_allow_cover;
				bcombat_allow_cover = false;
				_r = _args call (FCA_orig get "cover:%1");
				bcombat_allow_cover = _saved;
			};
			if (isNil "_r") exitWith {};
			_r
		', _x]];
	} forEach ["evasive_cover", "position_observe", "owner_peek_intact", "can_pause_attack", "can_extend_cover", "may_raise_in_cover",
		"position_intact", "position_free", "stance_set", "can_move_to_cover", "describe_cover_block", "initiative_shift_free"];
};
// Both experimental settings are on, and each soldier's arm decides whether he has them.
if (_loaded && { !isNil "bcombat_fnc_hold_fight_due" }) then {
	bcombat_allow_contact_look = true;
	bcombat_allow_hold_fight = true;
	{
		_x params ["_name", "_arm", "_without"];
		FCA_orig set [_name, missionNamespace getVariable ("bcombat_fnc_" + _name)];
		missionNamespace setVariable ["bcombat_fnc_" + _name, compile format ['
			if !([_this select 0, "%2"] call FCA_cut) exitWith { %3 };
			private _r = _this call (FCA_orig get "%1");
			if (isNil "_r") exitWith {};
			if (_r isEqualTo true) then { [_this select 0, "%1"] call FCA_count; };
			_r
		', _name, _arm, _without]];
	} forEach [["contact_look_note", "look", ""], ["contact_look_holds", "look", "false"], ["hold_fight_due", "fight", "false"],
		["hold_fight_keeps", "fight", "false"]];
};
if (_loaded && { !isNil "bcombat_fnc_answer_worth" }) then {
	bcombat_allow_answer_fire = true;
	FCA_orig set ["answer_worth", bcombat_fnc_answer_worth];
	bcombat_fnc_answer_worth = {
		if !([_this select 0, "answer"] call FCA_cut) exitWith { 0 };
		if !([_this select 0, "wide"] call FCA_cut) exitWith { _this call (FCA_orig get "answer_worth") };
		private _args = _this;
		private _r = 0;
		isNil {
			private _saved = bcombat_answer_range;
			bcombat_answer_range = [1e4, 2e4];
			_r = _args call (FCA_orig get "answer_worth");
			bcombat_answer_range = _saved;
		};
		_r
	};
};
if (_loaded) then {
	private _engage = bcombat_fnc_task_fire_engage;
	private _text = toString _engage;
	FCA_orig set ["task_fire_engage", _engage];
	private _at = _text find "_unit doFire _enemy";
	// Builds from 24 December 2026 name the target with doTarget themselves: "order" then changes nothing.
	if (_at < 0) then { FCA_orig set ["order:task_fire_engage", _engage]; } else {
		FCA_orig set ["order:task_fire_engage", compile ((_text select [0, _at]) + "_unit doTarget _enemy" + (_text select [_at + count "_unit doFire _enemy"]))];
	};
	bcombat_fnc_task_fire_engage = {
		_this call (FCA_orig get (["task_fire_engage", "order:task_fire_engage"] select ([_this select 0, "order"] call FCA_cut)))
	};
};
private _allCuts = ["skill", "stance", "fire", "danger", "level", "tasks", "reveal", "cover"];

// One line per living soldier: what he does, what he sees and knows, what bCombat asks of him.
FCA_sample = {
	params ["_lane"];
	private _t = time - (_lane get "t0");
	private _amb = (_lane get "amb") select { alive _x };
	private _out = _lane get "out";
	{
		private _u = _x;
		if (!alive _u) then { continue };
		private _eye = eyePos _u;
		private _wd = _u weaponDirection (currentWeapon _u);
		private _sees = 0;
		private _know = 0;
		private _aim = 180;
		private _err = 99;
		private _age = 99;
		{
			private _ap = aimPos _x;
			if (([_u, "VIEW", _x] checkVisibility [_eye, _ap]) > 0.5) then { _sees = _sees + 1; };
			_know = _know max (_u knowsAbout _x);
			_aim = _aim min (acos (((_wd vectorCos (_ap vectorDiff _eye)) min 1) max -1));
			(_u targetKnowledge _x) params ["", "_byUnit", "_seen", "", "", "_e"];
			if (_byUnit) then { _err = _err min _e; };
			if (_seen > 0) then { _age = _age min (time - _seen); };
		} forEach _amb;
		private _target = assignedTarget _u;
		private _attack = getAttackTarget _u;
		private _ws = weaponState _u;
		private _bco = if (FCA_loaded) then {
			[([_u] call bcombat_fnc_task_get_name) select [17], _u getVariable ["bcombat_suppression_level", 0],
				(_u getVariable ["bcombat_skill_ac", -1]) toFixed 3,
				([0, 1] select (_u getVariable ["bcombat_fire_stopped", false])) + ([0, 2] select ((_u getVariable ["bcombat_lof_suppress_until", 0]) > time))
					+ ([0, 4] select (_u getVariable ["bcombat_lof_blocked", false])),
				_u getVariable ["bcombat_debug_danger_state", ""]]
		} else { ["", 0, -1, 0, ""] };
		// Where he is from the squad's start, his heading, and how many ambushers have a view of his chest. How his walk
		// to cover was issued, whether a direct hop carries him, and where the engine thinks he is going.
		private _at = (getPosWorld _u) vectorDiff (_lane get "pos0");
		private _chest = aimPos _u;
		private _where = [(_at select 0) toFixed 1, (_at select 1) toFixed 1, round getDir _u,
			{ ([_x, "VIEW", _u] checkVisibility [eyePos _x, _chest]) > 0.5 } count _amb,
			if (FCA_loaded) then { [_u, "via", ""] call bcombat_fnc_cover_field } else { "" }, [0, 1] select (FCA_loaded && { [_u] call bcombat_fnc_hop_active }),
			(expectedDestination _u) param [1, ""],
			// Whom he follows: 2 himself, 1 a living leader, 0 a dead one.
			[[0, 1] select (alive leader _u), 2] select (leader _u == _u)];
		_out pushBack (([
			_forEachIndex, _t toFixed 2, (stance _u) select [0, 1], unitPos _u, (vectorMagnitude velocity _u) toFixed 1, _sees, _know toFixed 1,
			_err toFixed 1, _age toFixed 1, round _aim, [[2, 1] select (_target in _amb), 0] select (isNull _target),
			[[2, 1] select (_attack in _amb), 0] select (isNull _attack), currentCommand _u, (_u skill "aimingAccuracy") toFixed 3,
			(_u skill "spotDistance") toFixed 3, (getSuppression _u) toFixed 2, getForcedSpeed _u,
			["FIREWEAPON", "TARGET", "AUTOTARGET", "MOVE", "PATH"] apply { [0, 1] select (_u checkAIFeature _x) } joinString "",
			(behaviour _u) select [0, 1], _ws param [4, -1], (_ws param [6, 0]) toFixed 2, animationState _u
		] + _bco + _where) joinString ",");
	} forEach (_lane get "team");
	(_lane get "asup") pushBack ((((_lane get "amb") apply { (getSuppression _x) toFixed 2 }) + [_t toFixed 2]) joinString "/");
};
FCA_loaded = _loaded;
FCA_live = [];
// One field a frame, the most overdue first, so that no frame carries the whole load: about every 0.3 s at 30 fps.
private _eh = addMissionEventHandler ["EachFrame", {
	private _lane = createHashMap;
	{ if ((_x get "next") < (_lane getOrDefault ["next", time])) then { _lane = _x; }; } forEach FCA_live;
	if (count _lane > 0) then {
		_lane set ["next", time + ([0.25, 1] select (time - (_lane get "t0") > 20))];
		[_lane] call FCA_sample;
	};
}];

for "_w" from 0 to (_waves - 1) do {
	private _global = _mission * _waves + _w;
	FCA_events = createHashMap;
	private _fields = [];
	for "_l" from 0 to (_lanes - 1) do {
		private _arm = _arms select (((_lanes + 1) * _global + _l) mod (count _arms));
		(_arm splitString "-") params ["_base", ["_cutText", ""]];
		private _cuts = _cutText splitString "+";
		if ("all" in _cuts) then { _cuts = +_allCuts; };
		if (_base == "XB") then { _cuts pushBack "nostop"; };
		if (_base == "FAR") then { _cuts pushBack "far"; };
		private _pos0 = [900 + 2900 * (_l mod 3) + 60 * (_w mod 4), 900 + 2900 * floor (_l / 3), 0];
		private _g = createGroup [west, true];
		if (_loaded && { _base in ["B", "FAR"] }) then { bcombat_allowed_groups pushBack _g; };
		private _team = [];
		{
			private _class = (["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"]);
			if (_loaded && { _base == "N" }) then { _class = "BCT_" + _class; };
			private _p = _pos0 vectorAdd _x;
			private _u = _g createUnit [_class, _p, [], 0, "NONE"];
			_u setVariable ["FCA_id", [_l, _forEachIndex]];
			_u setVariable ["FCA_cuts", _cuts];
			_u setVariable ["FCA_n", createHashMap];
			_u setVariable ["FCA_notes", []];
			_u setPosATL _p;
			_u setDir 0;
			_u allowDamage false;
			_u allowFleeing 0;
			_u addEventHandler ["FiredMan", {
				params ["_who", "_weapon"];
				if (_weapon in ["Throw", "Put"]) exitWith {};
				["shot", _who getVariable "FCA_id"] call FCA_shot;
			}];
			_u addEventHandler ["Suppressed", { ["pass", (_this select 0) getVariable "FCA_id"] call FCA_shot; }];
			_u addEventHandler ["HitPart", { ["taken", ((_this select 0) select 0) getVariable "FCA_id"] call FCA_shot; }];
			_u addEventHandler ["Killed", { ["death", (_this select 0) getVariable "FCA_id"] call FCA_shot; }];
			_team pushBack _u;
		} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]];
		_g setBehaviour "AWARE";
		_g setCombatMode _mode;
		_g setFormation "WEDGE";
		_fields pushBack createHashMapFromArray [["l", _l], ["arm", _arm], ["base", _base], ["team", _team], ["g", _g], ["pos0", _pos0], ["amb", []],
			["objects", []], ["out", []], ["asup", []], ["t0", -1], ["next", 0]];
		sleep 0.05;
	};
	sleep 1.5;
	if (_loaded && { _launch != "off" }) then {
		{
			private _in = (_x get "base") in ["B", "FAR"];
			private _u = (_x get "team") select 0;
			if (([_u] call bcombat_fnc_is_active) != _in) then {
				[format ["arm %1: is_active is %2", _x get "arm", !_in]] call BCT_fail;
			};
		} forEach _fields;
	};
	private _start = time;
	{ ((_x get "g") addWaypoint [(_x get "pos0") vectorAdd [0, 1400, 0], 0]) setWaypointType "MOVE"; } forEach _fields;
	sleep (_walk - 5);
	{ _x set ["spot", (leader (_x get "g")) getPos [_range, _bearing]]; } forEach _fields;
	private _smoke = {
		if (_kind == "hidden") then {
			{
				private _front = (_x get "spot") getPos [12, _bearing + 180];
				for "_k" from -3 to 3 do {
					(_x get "objects") pushBack (createVehicle ["SmokeShell", _front getPos [5 * _k, _bearing + 90], [], 0, "CAN_COLLIDE"]);
				};
			} forEach _fields;
		};
	};
	call _smoke;
	sleep (_start + _walk - time);
	private _frame0 = diag_frameNo;
	private _tick0 = diag_tickTime;
	private _time0 = time;
	{
		private _f = _x;
		isNil {
			private _team = _f get "team";
			private _spot = _f get "spot";
			if (_kind != "open") then {
				// A low barrier, or a wall that hides a standing man.
				private _class = ["Land_CncBarrier_F", "Land_CncWall1_F"] select (_kind == "tall");
				{
					private _o = createVehicle [_class, (_x getPos [6, _bearing]) getPos [1.5, _bearing + 90], [], 0, "CAN_COLLIDE"];
					_o setDir _bearing;
					(_f get "objects") pushBack _o;
				} forEach _team;
			};
			private _ag = createGroup [east, true];
			for "_k" from 0 to (_foes - 1) do {
				private _p = _spot getPos [6 * (_k - (_foes - 1) / 2), _bearing + 90];
				private _u = _ag createUnit [["O_Soldier_F", "BCT_O_Soldier_F"] select _loaded, _p, [], 0, "NONE"];
				_u setVariable ["FCA_id", [_f get "l", 10 + _k]];
				_u allowDamage _lethal;
				_u addEventHandler ["Killed", { ["death", (_this select 0) getVariable "FCA_id"] call FCA_shot; }];
				_u allowFleeing 0;
				if (!_advance) then { _u disableAI "PATH"; };
				_u setPosATL [_p select 0, _p select 1, 0];
				_u setDir (_bearing + 180);
				_u setSkill 0.3;
				_u setSkill ["aimingAccuracy", 0.15];
				_u addEventHandler ["FiredMan", { ["shot", (_this select 0) getVariable "FCA_id"] call FCA_shot; }];
				_u addEventHandler ["Suppressed", { ["pass", (_this select 0) getVariable "FCA_id"] call FCA_shot; }];
				_u addEventHandler ["HitPart", { ["taken", ((_this select 0) select 0) getVariable "FCA_id"] call FCA_shot; }];
				{ _u reveal [_x, 4] } forEach _team;
				(_f get "amb") pushBack _u;
			};
			_ag setBehaviour "COMBAT";
			_ag setCombatMode "RED";
			// The advancing ambushers walk at the squad, as Arma's own soldiers do on a Move waypoint in COMBAT.
			if (_advance) then { (_ag addWaypoint [getPosATL leader (_f get "g"), 0]) setWaypointType "MOVE"; };
			{ _x allowDamage true } forEach _team;
			_f set ["t0", time];
			_f set ["next", time];
			FCA_live pushBack _f;
		};
		sleep 0.06;
	} forEach _fields;
	private _end = time + _window + 0.5;
	private _nextSmoke = time + 20;
	while { time < _end } do {
		sleep 0.25;
		if (_kind == "hidden") then {
			if (time > _nextSmoke) then { _nextSmoke = time + 25; call _smoke; };
			// They cannot see the squad through the smoke either. Each lays a burst at where a living soldier is.
			{
				private _f = _x;
				{
					if (time > (_x getVariable ["FCA_burst", 0])) then {
						private _living = [[], (_f get "team") select { alive _x }] select (alive _x);
						if (_living isNotEqualTo []) then {
							_x doSuppressiveFire ((getPosASL selectRandom _living) vectorAdd [0, 0, 1]);
							_x setVariable ["FCA_burst", time + 3 + random 3];
						};
					};
				} forEach (_f get "amb");
			} forEach _fields;
		};
	};
	FCA_live = [];
	private _frames = diag_frameNo - _frame0;
	private _ticks = diag_tickTime - _tick0;
	diag_log text format ["[FCA] PERF mission=%1 wave=%2 fps=%3 simPerWall=%4", _mission, _w, (_frames / _ticks) toFixed 1, ((time - _time0) / _ticks) toFixed 3];
	{
		private _f = _x;
		private _tag = format ["%1 %2 %3", _mission, _w, _f get "l"];
		diag_log text format ["[FCA] LANE %1 %2 fsm=%3 amb=%4 n=%5", _tag, _f get "arm", getText (configOf ((_f get "team") select 0) >> "fsmDanger"),
			getText (configOf ((_f get "amb") select 0) >> "fsmDanger"),
			((_f get "team") apply { str toArray (_x getVariable "FCA_n") }) joinString ";"];
		{ diag_log text format ["[FCA] S %1 %2", _tag, _x]; } forEach (_f get "out");
		{
			private _notes = _x getVariable ["FCA_notes", []];
			for "_k" from 0 to (count _notes - 1) step 20 do {
				diag_log text format ["[FCA] O %1 %2 %3 %4", _tag, _forEachIndex, (_f get "t0") toFixed 2, (_notes select [_k, 20]) joinString ";"];
			};
		} forEach (_f get "team");
		private _asup = _f get "asup";
		for "_k" from 0 to (count _asup - 1) step 20 do { diag_log text format ["[FCA] Q %1 %2 %3", _tag, _k, (_asup select [_k, 20]) joinString ","]; };
		private _t0 = _f get "t0";
		private _l = _f get "l";
		{
			private _what = _x;
			{
				private _idx = _x;
				private _times = (FCA_events getOrDefault [[_what, [_l, _idx]], []]) apply { (_x - _t0) toFixed 2 };
				for "_k" from 0 to (count _times - 1) step 100 do {
					diag_log text format ["[FCA] E %1 %2 %3 %4", _tag, _idx, _what, (_times select [_k, 100]) joinString ","];
				};
			} forEach ([0, 1, 2, 3, 4, 5, 10, 11, 12, 13, 14, 15] select [0, 6 + _foes]);
		} forEach ["shot", "pass", "taken", "death"];
	} forEach _fields;
	{
		private _f = _x;
		{ deleteVehicle _x } forEach ((_f get "team") + (_f get "amb") + (_f get "objects"));
	} forEach _fields;
	if (_loaded) then { bcombat_allowed_groups = [grpNull]; };
	sleep 2;
	{ deleteGroup _x } forEach (allGroups select { units _x isEqualTo [] });
	sleep 1;
};
removeMissionEventHandler ["EachFrame", _eh];
true
