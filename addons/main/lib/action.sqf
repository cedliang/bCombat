// ----------------------------------------
// bCombat Library: action.sqf
// ----------------------------------------
// Action records: one record that follows an action of a soldier from the choice to its effect, so that a benchmark
// can count how often it was offered, chosen, admitted, started, arrived and effective, with the time between the
// steps (docs/plans/funnel_logging.md). They change nothing a soldier decides or does: no function here gives a
// command, rolls a die, waits, or writes a variable that a decision reads.
//
// bcombat_action_record is the level, a plain variable on each machine and no setting: 0 records nothing (shipped),
// 1 writes every line but OPT, HOLD and HTRY, 2 also one OPT line for each option of each decision and what a holder
// could do (lib/blind_hold.sqf). At 0 each site that could write
// costs one comparison of a number, and there is no handler and no variable on any soldier. A benchmark raises the
// CBA event "bcombat_actionRecord" [level, label] on every machine and [0] at its end.
//
// One line per record in the RPT of the machine that owns the soldier, "[BC_ACT] " and a JSON array whose first
// element names the line. Every line is also raised as the local CBA event "bcombat_actionLine". The first lines
// after a level is set name the format (DEF), the actions (ACT) and the fields of every line (FLD, with the fields of
// a nested array as a second list):
//   DEF    once for each time the level is set: what follows until END was recorded at this level
//   WIN    for each squad and window: how often a comparison was not looked at, found nothing, lost or won
//   OPEN   an action was chosen (or requested, where no comparison ran): the id, and the body at that moment
//   LEG    an order went out. A change of method is a new leg of the same action
//   CLOSE  once for each id: how it ended and why, the body's times since OPEN, hits taken while it was open
//   EFF    after an arrival: whether he is protected from the threat he fled, and whether he fired
//   OPT    level 2: one option of a comparison
//   HOLD   level 2: a look at a begun hold, with the rules that refuse a rise or a step to the edge (lib/blind_hold.sqf)
//   HTRY   level 2: what a comparison for a holder offered, chose and did
//   PEEK   the end of a voluntary look: what it rested on, when he was up, had a line, saw the enemy himself, was given him
//          as a target and fired, in seconds from the choice, and what he did in the ten seconds after it
//   END    the flush: every open action was closed as "open at end", so opened equals closed
// "na" means not measured or never reached, never zero.
//
// Stage 1 records the run to cover. bcombat_fnc_owner_log hands over the cover activity's transitions, so the words
// are the decision log's and every way through bcombat_fnc_task_move_to_cover is covered without a call of its own.
// The corner routine (lib/corner.sqf) opens, steps and closes its own: one record for the way to the spot and one for
// each turn, which ends "up" when he came out and "called off" when he did not.

bcombat_action_record = 0;
bcombat_action_version = 1;
// [name, part of the body, triggers, name of "arrived", seconds until the check of the effect]. A trigger without a
// row is recorded under its own word.
bcombat_action_table = [
	["cover run", "move", ["incoming fire", "hit", "request", "reconsider"], "arrived", 3],
	["contact cover", "move", ["contact"], "arrived", 3],
	["halt cover", "move", ["halt"], "arrived", 3],
	["voluntary move", "move", ["position"], "arrived", 3],
	["corner seat", "body", ["corner seat"], "arrived", 3],
	["corner turn", "body", ["corner turn"], "up", 3]
];
// Edges of the four margin buckets of a WIN entry, in points of the comparison.
bcombat_action_margin_edges = [5, 20, 50];
bcombat_action_window = 10;
bcombat_action_fields = [
	["DEF", ["version", "machine", "level", "label", "time", "marginEdges", "window"]],
	["ACT", ["machine", "action", "part", "triggers", "arrived", "effectAfter"]],
	["WIN", ["machine", "from", "to", "squad", "entries"], ["action", "trigger", "answer", "winner", "count", "marginSum", "marginBuckets"]],
	["OPEN", ["id", "time", "soldier", "action", "trigger", "score", "runner", "runnerScore", "state"],
		["stance", "speed", "bearingMotion", "bearingFacing", "distance", "animation", "damage", "legDamage"]],
	["LEG", ["id", "time", "number", "method", "left", "note"]],
	["CLOSE", ["id", "time", "result", "reason", "body", "left", "replacedBy", "hits"], ["any05", "near05", "near2", "slowBefore", "slowAfter"]],
	["EFF", ["id", "after", "protectedLanding", "protectedAfter", "lastRound"]],
	["OPT", ["id", "time", "soldier", "action", "option", "score", "terms"]],
	["HOLD", ["machine", "time", "soldier", "moment", "policy", "body", "enemy", "others", "view", "rise", "edge"],
		["trigger", "halt", "waypointless", "leader", "episode", "left", "gap"],
		["stance", "level", "sinceShotAt", "sinceFired", "command", "task", "sinceView"],
		["today", "todaySeen", "todayDanger", "threat", "ownSeen", "squadSeen", "listAge", "squadView", "error", "accepted", "distance"],
		["freshest", "dated", "inView", "byRise", "byEdge"], ["place", "kneeling"], ["refused", "place", "kneeling"], ["refused", "place", "kneeling"]],
	["HTRY", ["machine", "time", "soldier", "target", "release", "seen", "source", "options", "winner", "actual", "blind", "why"]],
	["PEEK", ["machine", "time", "soldier", "trigger", "report", "pose", "distance", "seconds", "steps", "rounds", "drift", "why", "after"],
		["raised", "reached", "line", "seen", "order", "round"], ["alive", "holds", "moved", "rounds", "hits", "seen"]],
	["END", ["machine", "time", "opened", "closed"]]
];

bcombat_action_seq = 0;
bcombat_action_opened = 0;
bcombat_action_closed = 0;
// Open moves, which the watcher follows, and arrivals whose effect is still to be checked.
bcombat_action_moves = [];
bcombat_action_effects = [];
bcombat_action_pfh = -1;
// squad -> [trigger, answer, winner] -> [count, sum of margins, buckets]
bcombat_action_counts = createHashMap;
bcombat_action_counts_from = 0;

// JSON by hand: "str" doubles quotes inside strings and prints large numbers in a form that loses digits.
bcombat_fnc_action_json = {
	if (_this isEqualType []) exitWith { "[" + ((_this apply { _x call bcombat_fnc_action_json }) joinString ",") + "]" };
	if (_this isEqualType 0) exitWith { _this toFixed ([2, 0] select (_this == round _this)) };
	if (_this isEqualType true) exitWith { str _this };
	if (_this isEqualType createHashMap) exitWith { (toArray _this) call bcombat_fnc_action_json };
	private _text = if (_this isEqualType "") then { _this } else { str _this };
	"""" + ((_text splitString """\") joinString "'") + """"
};

bcombat_fnc_action_write = {
	diag_log text ("[BC_ACT] " + (_this call bcombat_fnc_action_json));
	["bcombat_actionLine", _this] call CBA_fnc_localEvent;
};

// Sets the level on this machine. Whatever was recorded so far is flushed first, so a DEF always opens a clean stretch.
bcombat_fnc_action_set = {
	params [["_level", 0, [0]], ["_label", "", [""]]];
	call bcombat_fnc_action_flush;
	bcombat_action_record = _level;
	if (_level <= 0) exitWith {};
	bcombat_action_opened = 0;
	bcombat_action_closed = 0;
	bcombat_action_counts_from = time;
	["DEF", bcombat_action_version, clientOwner, _level, _label, time, bcombat_action_margin_edges, bcombat_action_window] call bcombat_fnc_action_write;
	// With the machine's number: the lines of a server and a Headless Client share one captured stream.
	{ (["ACT", clientOwner] + _x) call bcombat_fnc_action_write; } forEach bcombat_action_table;
	{ (["FLD", clientOwner] + _x) call bcombat_fnc_action_write; } forEach bcombat_action_fields;
};

// Closes what is open as "open at end" and writes what is pending, so that opened equals closed in every log.
bcombat_fnc_action_flush = {
	if (bcombat_action_record <= 0) exitWith {};
	// "[] + array" keeps the elements themselves, which the handlers find by reference. "+array" would copy them.
	{ [_x, "open at end", ""] call bcombat_fnc_action_end; } forEach ([] + bcombat_action_moves);
	{ _x call bcombat_fnc_action_effect; } forEach ([] + bcombat_action_effects);
	call bcombat_fnc_action_counts_write;
	["END", clientOwner, time, bcombat_action_opened, bcombat_action_closed] call bcombat_fnc_action_write;
};

bcombat_fnc_action_name = {
	private _row = bcombat_action_table findIf { _this in (_x select 2) };
	if (_row < 0) then { _this } else { (bcombat_action_table select _row) select 0 }
};

// --- Offered: counted, not listed ---

// One more comparison for the soldier's squad. _answer is "not looked" (with the gate's reason as _winner), "nothing
// eligible", "lost" (to _winner, by _margin), "won" (by _margin) or "withdrawn" (compared, then not applied: _winner
// says why). The first count after a window has ended writes the old window out.
bcombat_fnc_action_count = {
	params ["_unit", "_trigger", "_answer", ["_winner", ""], ["_margin", -1]];
	if (time >= bcombat_action_counts_from + bcombat_action_window) then { call bcombat_fnc_action_counts_write; };
	private _squad = netId group _unit;
	private _map = bcombat_action_counts get _squad;
	if (isNil "_map") then { _map = createHashMap; bcombat_action_counts set [_squad, _map]; };
	private _key = [_trigger, _answer, _winner];
	private _entry = _map get _key;
	if (isNil "_entry") then { _entry = [0, 0, [0, 0, 0, 0]]; _map set [_key, _entry]; };
	_entry set [0, (_entry select 0) + 1];
	if (_margin >= 0) then {
		_entry set [1, (_entry select 1) + _margin];
		private _bucket = bcombat_action_margin_edges findIf { _margin < _x };
		if (_bucket < 0) then { _bucket = count bcombat_action_margin_edges; };
		(_entry select 2) set [_bucket, ((_entry select 2) select _bucket) + 1];
	};
};

bcombat_fnc_action_counts_write = {
	private _from = bcombat_action_counts_from;
	{
		private _entries = [];
		{ _entries pushBack ([(_x select 0) call bcombat_fnc_action_name] + _x + _y); } forEach _y;
		// Eight entries keep a line under the 960 bytes the RPT leaves whole.
		for "_i" from 0 to (count _entries - 1) step 8 do {
			["WIN", clientOwner, _from, time, _x, _entries select [_i, 8]] call bcombat_fnc_action_write;
		};
	} forEach bcombat_action_counts;
	bcombat_action_counts = createHashMap;
	bcombat_action_counts_from = time;
};

// The cover decision compared its options (bcombat_fnc_evasive_cover, after bcombat_fnc_cover_choose). _result is
// what cover_choose returned and _best the option that will be applied.
bcombat_fnc_action_offer = {
	params ["_unit", "_trigger", "_result", "_best"];
	_result params ["", "_options", "_cover"];
	private _others = _options select { !(_x isEqualRef _best) };
	private _runner = [_others] call bcombat_fnc_utility_best;
	if (bcombat_action_record > 1) then {
		private _name = _trigger call bcombat_fnc_action_name;
		{
			_x params ["_kind", "_score", "_payload"];
			// Press and smoke carry their terms themselves, a place carries them in its meta.
			private _terms = if (count _x > 4) then { _x select 4 } else { (_payload param [3, createHashMap]) getOrDefault ["terms", []] };
			["OPT", 0, time, netId _unit, _name, _kind, _score, _terms] call bcombat_fnc_action_write;
		} forEach _options;
	};
	if ((_best select 0) == "cover") exitWith {
		private _margin = (_best select 1) - (_runner param [1, 0]);
		[_unit, _trigger, "won", "", _margin max 0] call bcombat_fnc_action_count;
		[_unit, _trigger, (_best select 2) select 0, _best select 1, _runner param [0, ""], _runner param [1, "na"]] call bcombat_fnc_action_open;
	};
	if (_cover isNotEqualTo []) exitWith {
		[_unit, _trigger, "lost", _best select 0, ((_best select 1) - (_cover select 1)) max 0] call bcombat_fnc_action_count;
	};
	// No cover was scored. The search may not have run at all (throttled, locked), or it was skipped because what he
	// holds already beats the best a move could score ("dominated"): lost, by an unknown margin.
	private _search = (_result select 4) get "search";
	switch (_search) do {
		case "ready": { [_unit, _trigger, "nothing eligible", _best select 0] call bcombat_fnc_action_count; };
		case "dominated": { [_unit, _trigger, "lost", _best select 0] call bcombat_fnc_action_count; };
		default { [_unit, _trigger, "not looked", _search] call bcombat_fnc_action_count; };
	};
};

// --- One action: OPEN, LEG, CLOSE ---

// Chosen. The action waits on the soldier until the owner takes the request (action_request) or refuses it
// (action_refuse), both within the same call of the decision.
bcombat_fnc_action_open = {
	params ["_unit", "_trigger", "_goal", ["_score", "na"], ["_runner", ""], ["_runnerScore", "na"]];
	private _stale = _unit getVariable "bcombat_action_pending";
	if (!isNil "_stale") then { [_stale, "refused", "no request followed"] call bcombat_fnc_action_end; };
	bcombat_action_seq = bcombat_action_seq + 1;
	bcombat_action_opened = bcombat_action_opened + 1;
	private _id = format ["%1:%2", clientOwner, bcombat_action_seq];
	private _velocity = velocity _unit;
	private _speed = vectorMagnitude [_velocity select 0, _velocity select 1, 0];
	private _to = _unit getDir _goal;
	private _turn = { ((_this + 540) mod 360) - 180 };
	private _left = _unit distance2D _goal;
	["OPEN", _id, time, netId _unit, _trigger call bcombat_fnc_action_name, _trigger, _score, _runner, _runnerScore, [
		stance _unit, _speed,
		if (_speed < 0.2) then { "na" } else { round ((_to - ((_velocity select 0) atan2 (_velocity select 1))) call _turn) },
		round ((_to - getDir _unit) call _turn), _left, animationState _unit, damage _unit, _unit getHitPointDamage "hitLegs"
	]] call bcombat_fnc_action_write;
	private _action = createHashMapFromArray [
		["id", _id], ["unit", _unit], ["goal", _goal], ["t0", time], ["start", getPosASL _unit], ["d0", _left],
		["legs", 0], ["ordered", false], ["times", [-1, -1, -1]], ["slow", [0, 0]], ["last", time], ["hits", 0]
	];
	_unit setVariable ["bcombat_action_pending", _action];
	_action
};

// The owner refused the choice before any task existed.
bcombat_fnc_action_refuse = {
	params ["_unit", "_reason"];
	private _action = _unit getVariable "bcombat_action_pending";
	if (!isNil "_action") then { [_action, "refused", _reason] call bcombat_fnc_action_end; };
};

// task_set accepted a cover move. A move nobody compared (halt, contact, a voluntary walk, a direct request) gets
// its id here. From now on the watcher follows the body.
bcombat_fnc_action_request = {
	params ["_unit"];
	private _action = _unit getVariable "bcombat_action_pending";
	if (isNil "_action") then {
		_action = [_unit, [_unit, "trigger", "direct"] call bcombat_fnc_cover_field, [_unit] call bcombat_fnc_cover_target] call bcombat_fnc_action_open;
	};
	_unit setVariable ["bcombat_action_pending", nil];
	_unit setVariable ["bcombat_action", _action];
	bcombat_action_moves pushBack _action;
	if (bcombat_action_pfh < 0) then { bcombat_action_pfh = [bcombat_fnc_action_watch, 0] call CBA_fnc_addPerFrameHandler; };
};

// An order went out, or a reaction took a voluntary walk over ("taken over", with the new trigger as the note).
bcombat_fnc_action_leg = {
	params ["_unit", "_method", ["_note", ""]];
	private _action = _unit getVariable "bcombat_action";
	if (isNil "_action") exitWith {};
	_action set ["legs", (_action get "legs") + 1];
	if (_method != "taken over") then { _action set ["ordered", true]; };
	["LEG", _action get "id", time, _action get "legs", _method, _unit distance2D (_action get "goal"), _note] call bcombat_fnc_action_write;
};

bcombat_fnc_action_hit = {
	private _action = (_this select 0) getVariable "bcombat_action";
	if (!isNil "_action") then { _action set ["hits", (_action get "hits") + 1]; };
};

// Closes the soldier's open move, if he has one. Every ending but the first finds nothing to close.
bcombat_fnc_action_close = {
	params ["_unit", "_result", ["_reason", ""]];
	private _action = _unit getVariable "bcombat_action";
	if (!isNil "_action") then { [_action, _result, _reason] call bcombat_fnc_action_end; };
};

bcombat_fnc_action_end = {
	params ["_action", "_result", "_reason"];
	private _unit = _action get "unit";
	private _next = "";
	if (!isNull _unit) then {
		private _pending = _unit getVariable "bcombat_action_pending";
		if (!isNil "_pending") then {
			if (_pending isEqualRef _action) then { _unit setVariable ["bcombat_action_pending", nil]; } else { _next = _pending get "id"; };
		};
		private _open = _unit getVariable "bcombat_action";
		if (!isNil "_open" && { _open isEqualRef _action }) then { _unit setVariable ["bcombat_action", nil]; };
	};
	private _index = bcombat_action_moves findIf { _x isEqualRef _action };
	if (_index >= 0) then { bcombat_action_moves deleteAt _index; };
	if (bcombat_action_moves isEqualTo [] && { bcombat_action_pfh >= 0 }) then {
		[bcombat_action_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_action_pfh = -1;
	};
	bcombat_action_closed = bcombat_action_closed + 1;
	private _body = ((_action get "times") apply { [_x, "na"] select (_x < 0) }) + (_action get "slow");
	["CLOSE", _action get "id", time, _result, _reason, _body,
		if (isNull _unit) then { "na" } else { _unit distance2D (_action get "goal") }, _next, _action get "hits"] call bcombat_fnc_action_write;
	if (_result == "arrived") then {
		private _effect = [_action get "id", _unit, time, [_unit] call bcombat_fnc_action_protected];
		bcombat_action_effects pushBack _effect;
		// Mission time, as every time in the record: a CBA delay runs on real time.
		[{ time >= (_this select 2) + 3 }, bcombat_fnc_action_effect, _effect] call CBA_fnc_waitUntilAndExecute;
	};
};

// The cover activity's transitions in the decision log are the steps of a move (bcombat_fnc_owner_log).
bcombat_fnc_action_owner = {
	params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];
	if (_activity != "cover") exitWith {};
	switch (_phase) do {
		case "requested": { [_unit] call bcombat_fnc_action_request; };
		case "moving": { [_unit, _outcome, _reason] call bcombat_fnc_action_leg; };
		case "holding": { [_unit, "arrived", "holding"] call bcombat_fnc_action_close; };
		case "arrived": { [_unit, "arrived", _reason] call bcombat_fnc_action_close; };
		case "abandoned": {
			private _action = _unit getVariable "bcombat_action";
			if (isNil "_action") exitWith {};
			private _result = switch (true) do {
				case (!alive _unit): { "dead" };
				case (!isNil { _unit getVariable "bcombat_action_pending" }): { "replaced" };
				case (!(_action get "ordered")): { "refused" };
				default { "called off" };
			};
			[_action, _result, _reason] call bcombat_fnc_action_end;
		};
	};
};

// The backstop: a task that went while its action was still open took a way out that wrote no ending.
bcombat_fnc_action_backstop = {
	params ["_unit", "_task"];
	if (_task == "bcombat_fnc_task_move_to_cover") then { [_unit, "called off", "no reason given"] call bcombat_fnc_action_close; };
};

// --- Started: the watcher ---

// One per-frame handler for all open moves, added with the first and removed with the last. It reads the body and
// writes only its own records. It never ends a move: arrival is the task's verdict.
bcombat_fnc_action_watch = {
	private _now = time;
	{
		private _unit = _x get "unit";
		if (isNull _unit) then { [_x, "called off", "soldier deleted"] call bcombat_fnc_action_end; continue };
		private _since = _now - (_x get "t0");
		private _gain = (_x get "d0") - (_unit distance2D (_x get "goal"));
		private _times = _x get "times";
		if ((_times select 0) < 0 && { (getPosASL _unit) distance2D (_x get "start") >= 0.5 }) then { _times set [0, _since]; };
		if ((_times select 1) < 0 && { _gain >= 0.5 }) then { _times set [1, _since]; };
		if ((_times select 2) < 0 && { _gain >= 2 }) then { _times set [2, _since]; };
		if (vectorMagnitude (velocity _unit) < 0.5) then {
			private _slow = _x get "slow";
			private _part = parseNumber ((_times select 1) >= 0);
			_slow set [_part, (_slow select _part) + _now - (_x get "last")];
		};
		_x set ["last", _now];
	} forEach ([] + bcombat_action_moves);
};

// --- Effective: the soldier's own view ---

// 1 when hard cover stands between the body, at the height it has now, and the threat point of the cover decision.
bcombat_fnc_action_protected = {
	params ["_unit"];
	private _point = (_unit getVariable ["bcombat_cover_meta", []]) param [4, []];
	if (_point isEqualTo [] || { !alive _unit } || { !local _unit }) exitWith { "na" };
	[0, 1] select (([getPosASL _unit, [stance _unit] call bcombat_fnc_cover_body_height, _point, _unit, objNull] call bcombat_fnc_close_cover_probe) select 0)
};

bcombat_fnc_action_effect = {
	params ["_id", "_unit", "_at", "_landing"];
	private _index = bcombat_action_effects findIf { _x isEqualRef _this };
	if (_index < 0) exitWith {};
	bcombat_action_effects deleteAt _index;
	private _after = "na";
	private _round = "na";
	if (alive _unit && { local _unit }) then {
		// The flush comes before the window is over: only what happened so far is known.
		if (time >= _at + 3) then { _after = [_unit] call bcombat_fnc_action_protected; };
		private _fired = _unit getVariable ["bcombat_fire_time", -1];
		if (_fired >= _at) then { _round = _fired - _at; };
	};
	["EFF", _id, time - _at, _landing, _after, _round] call bcombat_fnc_action_write;
};

// --- A voluntary look ---
// Kept beside the look itself in the fire task's state, only while records are written. "seen" is the soldier's own sight time, which a
// heard shot sets as well. "drift" is how far the enemy stood from the place he looked at when he was given him as a target.
bcombat_fnc_action_look = {
	params ["_unit", "_state"];
	(_state get "opening") params ["", "", "_point", ["_trigger", ""], ["_report", -1]];
	private _record = createHashMapFromArray [["from", time], ["enemy", _state get "enemy"], ["point", _point], ["trigger", _trigger], ["report", _report], ["rounds", 0], ["hits", 0]];
	_record set ["distance", _unit distance2D (_record get "point")];
	_state set ["lookRecord", _record];
	_unit setVariable ["bcombat_look_record", _record];
	_record set ["events", [
		["Fired", _unit addEventHandler ["Fired", { ["rounds", _this select 0] call bcombat_fnc_action_look_count; }]],
		["Hit", _unit addEventHandler ["Hit", { ["hits", _this select 0] call bcombat_fnc_action_look_count; }]]
	]];
};

bcombat_fnc_action_look_count = {
	params ["_what", "_unit"];
	private _record = _unit getVariable "bcombat_look_record";
	if (isNil "_record") exitWith {};
	_record set [_what, (_record get _what) + 1];
	if (_what == "rounds" && { !("round" in _record) }) then { _record set ["round", time - (_record get "from")]; };
};

bcombat_fnc_action_look_note = {
	params ["_state", "_what"];
	private _record = _state get "lookRecord";
	if (_what in _record) exitWith {};
	_record set [_what, time - (_record get "from")];
	if (_what == "order") then { _record set ["drift", (_record get "enemy") distance2D (_record get "point")]; };
};

bcombat_fnc_action_look_watch = {
	params ["_unit", "_state"];
	private _record = _state get "lookRecord";
	// The task drops the opening once he fires, and the place moves with what he knows until then.
	if ("opening" in _state) then { _record set ["point", (_state get "opening") select 2]; };
	private _seen = ((_unit targetKnowledge (_record get "enemy")) select 2) - (_record get "from");
	if (_seen > 0 && { !("seen" in _record) }) then { _record set ["seen", _seen]; };
};

bcombat_fnc_action_look_end = {
	params ["_unit", "_state", "_why"];
	[_unit, _state] call bcombat_fnc_action_look_watch;
	private _record = _state deleteAt "lookRecord";
	private _look = _state get "look";
	private _after = [3, 4] apply { ["na", (_look select _x) - (_look select 2)] select ((_look select _x) >= 0) };
	private _line = ["PEEK", clientOwner, time, _unit, _record get "trigger", _record get "report", _look select 0,
		_record get "distance", time - (_record get "from"),
		[_after select 0, _after select 1, _record getOrDefault ["line", "na"], _record getOrDefault ["seen", "na"], _record getOrDefault ["order", "na"], _record getOrDefault ["round", "na"]],
		_record get "rounds", _record getOrDefault ["drift", "na"], _why];
	{ _record set _x; } forEach [["rounds", 0], ["hits", 0]];
	[{
		params ["_unit", "_record", "_line", "_from", "_at"];
		if (isNull _unit) exitWith {};
		{ _unit removeEventHandler _x; } forEach (_record get "events");
		if ((_unit getVariable ["bcombat_look_record", createHashMap]) isEqualRef _record) then { _unit setVariable ["bcombat_look_record", nil]; };
		if (bcombat_action_record <= 0) exitWith {};
		_line pushBack [parseNumber alive _unit, parseNumber ([_unit, "move"] call bcombat_fnc_owner_holds), _unit distance2D _from, _record get "rounds", _record get "hits",
			parseNumber ((_unit targetKnowledge (_record get "enemy")) select 2 > _at)];
		_line call bcombat_fnc_action_write;
	}, [_unit, _record, _line, getPosASL _unit, time], 10] call CBA_fnc_waitAndExecute;
};
