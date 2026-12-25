// Finished orders and the fire pause: which fire tasks take no pause because an order is on record that nobody has to
// carry out any more. Watches a fight and writes [FO] lines. It changes nothing.
//
// TASK [scene, begun, soldier, leads, own, order, class, opening, priority, suppression, mgun, wouldAt, wouldKind,
//       wouldClass, takenAt, taken, lasted, shotsTask, shots10, shots20, leftAt, movedAt, moved20, alive20, damage20]
//   own        he stands under bCombat's own cover STOP when the task begins
//   order      the kind of order on record, "" without one. class says what became of it (FO_class)
//   wouldAt    seconds into the task when he would have paused but for the order, -1 never. wouldKind is that pause
//   takenAt    seconds into the task when a pause began, -1 never. taken: "timing" under the STOP, "speed" a speed limit
//   leftAt, movedAt  seconds until the STOP was no longer bCombat's, and until he was 2 m away, -1 not within 20 s
// SPELL [scene, soldier, leads, class, from, to, ended by]: from the first pause refused by an order until he pauses, the
//   order is off the record or he leaves the STOP.
FO_tasks = [];
FO_spells = createHashMap;
FO_inEngage = false;
FO_log = { diag_log text format ["[FO] %1", _this] };
FO_obey = bcombat_fnc_task_fire_obey;
FO_engage = bcombat_fnc_task_fire_engage;

FO_own = { params ["_unit"]; currentCommand _unit == "STOP" && { [_unit] call bcombat_fnc_cover_owns_stop } };

// What became of the order on record: "due" still to be carried out, "past" no longer the squad's waypoint, "reached"
// the current one and he, the leader, is there, "member" the current one of a man who does not lead.
FO_class = {
	params ["_unit"];
	private _given = _unit getVariable ["bcombat_order_given", []];
	if (_given isEqualTo []) exitWith { ["", ""] };
	_given params ["_order", "_to", "_wpTo"];
	([_unit] call bcombat_fnc_order_reading) params ["", "_leads", "_wp"];
	private _class = switch (_order) do {
		case "waypoint": {
			if (_wp isEqualTo [] || { (_wp select [2, 2]) isNotEqualTo _wpTo }) exitWith { "past" };
			if (!_leads) exitWith { "member" };
			["reached", "due"] select (_unit distance2D (_wpTo select 0) > 5)
		};
		case "move"; case "moveto": { ["reached", "due"] select (_to isNotEqualTo [] && { _unit distance2D _to > 3 }) };
		default { "" };
	};
	[_order, _class]
};

FO_record = {
	params ["_unit", "_state"];
	private _rec = _state getOrDefault ["FO", createHashMap];
	if (count _rec > 0) exitWith { _rec };
	if (isNil { _unit getVariable "FO_shots" }) then {
		_unit setVariable ["FO_shots", 0];
		_unit addEventHandler ["Fired", {
			params ["_unit", "_weapon"];
			if !(_weapon in ["Throw", "Put"]) then { _unit setVariable ["FO_shots", (_unit getVariable "FO_shots") + 1] };
		}];
	};
	([_unit] call FO_class) params ["_order", "_class"];
	_rec = createHashMapFromArray [
		["unit", _unit], ["id", netId _unit], ["scene", missionNamespace getVariable ["FO_scene", ""]], ["t0", time], ["last", time], ["leads", _unit == leader _unit],
		["own", [_unit] call FO_own], ["order", _order], ["class", _class], ["opening", "opening" in _state],
		["priority", _state getOrDefault ["initialPriority", -1]], ["level", _unit getVariable ["bcombat_suppression_level", 0]],
		["mgun", [currentWeapon _unit] call bcombat_fnc_is_mgun], ["wouldAt", -1], ["wouldKind", ""], ["wouldClass", ""], ["takenAt", -1],
		["taken", ""], ["shots0", _unit getVariable "FO_shots"], ["shotsTask", 0], ["shots10", -1], ["shots20", -1], ["leftAt", -1], ["movedAt", -1],
		["pos", getPosATL _unit]
	];
	_state set ["FO", _rec];
	FO_tasks pushBack _rec;
	_rec
};

bcombat_fnc_task_fire_engage = {
	if (canSuspend) exitWith { [bcombat_fnc_task_fire_engage, _this] call CBA_fnc_directCall };
	[_this select 0, _this select 1] call FO_record;
	FO_inEngage = true;
	_this call FO_engage;
	FO_inEngage = false;
};

bcombat_fnc_task_fire_obey = {
	if (canSuspend) exitWith { [bcombat_fnc_task_fire_obey, _this] call CBA_fnc_directCall };
	params ["_unit", "_state"];
	private _rec = [_unit, _state] call FO_record;
	private _stands = _this call FO_obey;
	private _timed = _state get "paused" || { _state getOrDefault ["coverTiming", false] };
	if (FO_inEngage && { _stands } && { !_timed } && { (_rec get "wouldAt") < 0 }) then {
		private _enemy = _state get "enemy";
		private _kind = [_unit, _enemy, _unit distance _enemy, [currentWeapon _unit] call bcombat_fnc_is_mgun] call bcombat_fnc_fire_pause_kind;
		if (_kind != "") then {
			private _class = ([_unit] call FO_class) joinString " ";
			_rec set ["wouldAt", time - (_rec get "t0")];
			_rec set ["wouldKind", _kind];
			_rec set ["wouldClass", _class];
			if ([_unit] call FO_own && { !((netId _unit) in FO_spells) }) then { FO_spells set [netId _unit, [_unit, _class, time, _rec get "scene"]] };
		};
	};
	_stands
};

FO_step = {
	{
		private _rec = _x;
		private _unit = _rec get "unit";
		private _state = if (isNull _unit) then { createHashMap } else { _unit getVariable ["bcombat_fire_state", createHashMap] };
		private _age = time - (_rec get "t0");
		private _shots = if (isNull _unit) then { 0 } else { (_unit getVariable "FO_shots") - (_rec get "shots0") };
		if ((_state getOrDefault ["FO", createHashMap]) isEqualRef _rec) then {
			_rec set ["last", time];
			_rec set ["shotsTask", _shots];
			if ((_rec get "takenAt") < 0) then {
				if (_state get "paused") exitWith { _rec set ["takenAt", _age]; _rec set ["taken", "speed"] };
				if (_state getOrDefault ["coverTiming", false]) then { _rec set ["takenAt", _age]; _rec set ["taken", "timing"] };
			};
		};
		if ((_rec get "leftAt") < 0 && { _rec get "own" } && { !([_unit] call FO_own) }) then { _rec set ["leftAt", _age] };
		if ((_rec get "movedAt") < 0 && { _unit distance2D (_rec get "pos") > 2 }) then { _rec set ["movedAt", _age] };
		if (_age >= 10 && { (_rec get "shots10") < 0 }) then { _rec set ["shots10", _shots] };
		if (_age >= 20 || { isNull _unit } || { !alive _unit }) then {
			private _at = { params ["_k"]; private _v = _rec get _k; if (_v isEqualType 0) then { _v toFixed 2 } else { _v } };
			["TASK", [_rec get "scene", (_rec get "t0") toFixed 2, _rec get "id", _rec get "leads", _rec get "own", _rec get "order",
				_rec get "class", _rec get "opening", _rec get "priority", round (_rec get "level"), _rec get "mgun",
				"wouldAt" call _at, _rec get "wouldKind", _rec get "wouldClass", "takenAt" call _at, _rec get "taken",
				((_rec get "last") - (_rec get "t0")) toFixed 2, _rec get "shotsTask", _rec get "shots10", _shots,
				"leftAt" call _at, "movedAt" call _at, (_unit distance2D (_rec get "pos")) toFixed 1, alive _unit, (damage _unit) toFixed 2]] call FO_log;
			_rec set ["done", true];
		};
	} forEach FO_tasks;
	FO_tasks = FO_tasks select { !("done" in _x) };
	{
		private _id = _x;
		_y params ["_unit", "_class", "_from", "_scene"];
		private _state = if (isNull _unit) then { createHashMap } else { _unit getVariable ["bcombat_fire_state", createHashMap] };
		private _end = switch (true) do {
			case (isNull _unit || { !alive _unit }): { "dead or fight over" };
			case (!([_unit] call FO_own)): { "left the stop" };
			case ((_state getOrDefault ["paused", false]) || { _state getOrDefault ["coverTiming", false] }): { "paused" };
			case (isNil { _unit getVariable "bcombat_order_given" }): { "order off the record" };
			default { "" };
		};
		if (_end != "") then {
			["SPELL", [_scene, _id, _unit == leader _unit, _class, _from toFixed 2, time toFixed 2, _end]] call FO_log;
			FO_spells deleteAt _id;
		};
	} forEach +FO_spells;
};
[{ call FO_step }, 0.2] call CBA_fnc_addPerFrameHandler;
["START", []] call FO_log;
