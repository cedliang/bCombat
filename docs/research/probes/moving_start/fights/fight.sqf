// The ambush of a walking squad from the first-contact arms (docs/research/probes/first_contact/arms/arms.sqf), with a
// shipped squad in each of nine fields and one wave a mission. It only watches: every cover request opens a record that
// is followed on every frame until the soldier holds, is called off, asks again or dies.
//
//   [MS] CONFIG/SETTINGS/PERF  once a mission
//   [MS] ANIM  number=animation state, ...
//   [MS] R  one request: what he was doing, where the cover lay, the dry run of the hop, the clocks (fields in read.py)
//   [MS] N  what bCombat logged for the request, with times from the request
//   [MS] D  every dry run of a hop during the request
//   [MS] P  ten samples a second: t, x, y (from the field's origin), speed, motion heading, body heading, animation
//   [MS] E  shots, close passes, hits taken and deaths of a man, times from the ambush
params ["_mission", "_scene"];
_scene params ["_kind", "_range", "_window", "_mode", "_bearing", "_mood", ["_halt", false]];
private _lanes = 9;
private _foes = 3;
private _walk = 8;

MS_events = createHashMap;
MS_open = [];
MS_origin = [];
MS_done = [];
MS_anims = createHashMap;
MS_note = { params ["_what", "_unit"]; (MS_events getOrDefault [[_what, _unit getVariable "MS_id"], [], true]) pushBack time; };
MS_anim = {
	private _n = MS_anims get _this;
	if (isNil "_n") then { _n = count MS_anims; MS_anims set [_this, _n]; };
	_n
};
MS_heading = { params ["_east", "_north"]; round ((_east atan2 _north) + 360) mod 360 };
MS_record = { private _all = MS_open select { (_x get "u") == _this }; if (_all isEqualTo []) then { createHashMap } else { _all select 0 } };

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_groups = [grpNull];

MS_close = {
	params ["_r", "_how"];
	if ("end" in _r) exitWith {};
	_r set ["end", _how];
	_r set ["endT", time - (_r get "t")];
	private _u = _r get "u";
	_r set ["endD", (getPosASL _u) distance2D (_r get "cover")];
	MS_open deleteAt (MS_open findIf { (_x get "u") == _u });
	MS_done pushBack _r;
};
MS_request = {
	params ["_u", "_why"];
	private _id = _u getVariable "MS_id";
	if (isNil "_id") exitWith {};
	private _old = _u call MS_record;
	if (count _old > 0) then { [_old, "asked again"] call MS_close; };
	private _cover = [_u] call bcombat_fnc_cover_target;
	if (_cover isEqualTo []) exitWith {};
	private _v = velocity _u;
	private _pos = getPosASL _u;
	private _task = _u getVariable ["bcombat_task", []];
	private _leader = formationLeader _u;
	private _r = createHashMapFromArray [
		["u", _u], ["id", _id], ["t", time], ["frame", diag_frameNo], ["trigger", [_u, "trigger", ""] call bcombat_fnc_cover_field], ["what", _why],
		["cover", +_cover], ["from", _pos], ["origin0", MS_origin select (_id select 0)], ["d0", _pos distance2D _cover], ["v", _v], ["dir", getDir _u], ["stance", stance _u],
		["anim", animationState _u], ["damage", damage _u], ["legs", _u getHitPointDamage "hitLegs"],
		["cmd", currentCommand _u], ["plan", (expectedDestination _u) param [1, ""]], ["leads", leader _u == _u],
		["alive", alive leader _u], ["behind", !isNull _leader && { _leader != _u } && { [_leader] call bcombat_fnc_cover_moving }],
		["level", _u getVariable ["bcombat_suppression_level", 0]], ["stop", [_u] call bcombat_fnc_cover_owns_stop], ["unitPos", unitPos _u],
		["half", -1], ["two", -1], ["near", -1], ["still", [0, 0, 0]], ["last", time], ["order", ""], ["orderT", -1], ["orderWhy", ""],
		["notes", []], ["dry", []], ["path", []], ["next", time]
	];
	MS_open pushBack _r;
};
// The mod's own functions, called unchanged. Only what they are given and what they return is read.
MS_log = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_u", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];
	private _args = _this;
	isNil {
		if (_activity == "cover") then {
			if (_phase == "requested") exitWith { [_u, _reason] call MS_request; };
			private _r = _u call MS_record;
			if (count _r == 0) exitWith {};
			(_r get "notes") pushBack [time - (_r get "t"), _phase, _outcome, _reason];
			if (_phase == "moving" && { (_r get "order") == "" }) then {
				_r set ["order", _outcome];
				_r set ["orderT", time - (_r get "t")];
				_r set ["orderWhy", _reason];
			};
			if (_phase in ["holding", "arrived", "abandoned"] || { _phase == "released" && { (_r get "order") != "" } }) then {
				[_r, [_phase + ": " + _reason, _phase] select (_phase in ["holding", "arrived"])] call MS_close;
			};
		};
	};
	_args call MS_log
};
MS_probe = bcombat_fnc_hop_probe;
bcombat_fnc_hop_probe = {
	params ["_u", "_dest", ["_gait", ""], ["_max", -1], ["_corner", true], ["_launch", false], ["_request", createHashMap]];
	private _v = velocity _u;
	private _state = [animationState _u, getDir _u];
	private _plan = _this call MS_probe;
	isNil {
		private _r = _u call MS_record;
		if (count _r > 0) then {
			private _path = _plan getOrDefault ["path", []];
			(_r get "dry") pushBack [
				(time - (_r get "t")) toFixed 3, _plan get "why", ["", "launch"] select _launch, ["", "route"] select ((_request getOrDefault ["points", []]) isNotEqualTo []),
				(vectorMagnitude _v) toFixed 2, [_v select 0, _v select 1] call MS_heading, round (_state select 1), (_state select 0) call MS_anim,
				count _path, _plan getOrDefault ["moveOff", 0], (_plan getOrDefault ["dist", -1]) toFixed 1
			];
		};
	};
	_plan
};
MS_tick = {
	{
		private _r = _x;
		private _u = _r get "u";
		private _t = time - (_r get "t");
		if (!alive _u) then { [_r, "dead"] call MS_close; continue };
		private _pos = getPosASL _u;
		private _d = _pos distance2D (_r get "cover");
		private _gain = (_r get "d0") - _d;
		private _speed = vectorMagnitude velocity _u;
		if (_gain >= 0.5 && { (_r get "half") < 0 }) then { _r set ["half", _t]; };
		if (_gain >= 2 && { (_r get "two") < 0 }) then { _r set ["two", _t]; };
		if (_d <= 1 && { (_r get "near") < 0 }) then { _r set ["near", _t]; };
		// Seconds below 0.5 m/s: before the first order, from there to the first half metre gained, and after it.
		if (_speed < 0.5) then {
			private _i = if ((_r get "half") >= 0) then { 2 } else { [1, 0] select ((_r get "orderT") < 0) };
			private _still = _r get "still";
			_still set [_i, (_still select _i) + time - (_r get "last")];
		};
		_r set ["last", time];
		if (time >= (_r get "next") && { count (_r get "path") < 200 }) then {
			_r set ["next", time + 0.0999];
			private _v = velocity _u;
			private _at = _pos vectorDiff (_r get "origin0");
			(_r get "path") pushBack ([_t toFixed 2, (_at select 0) toFixed 2, (_at select 1) toFixed 2, _speed toFixed 1,
				[_v select 0, _v select 1] call MS_heading, round getDir _u, (animationState _u) call MS_anim] joinString ",");
		};
	} forEach (MS_open select { true });
};

private _fields = [];
for "_l" from 0 to (_lanes - 1) do {
	private _pos0 = [900 + 2900 * (_l mod 3), 900 + 2900 * floor (_l / 3), 0];
	MS_origin pushBack AGLToASL _pos0;
	private _g = createGroup [west, true];
	bcombat_allowed_groups pushBack _g;
	private _team = [];
	{
		private _p = _pos0 vectorAdd _x;
		private _u = _g createUnit [["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"], _p, [], 0, "NONE"];
		_u setVariable ["MS_id", [_l, _forEachIndex]];
		_u setPosATL _p;
		_u setDir 0;
		_u allowDamage false;
		_u allowFleeing 0;
		_u addEventHandler ["FiredMan", { params ["_who", "_weapon"]; if !(_weapon in ["Throw", "Put"]) then { ["shot", _who] call MS_note; }; }];
		_u addEventHandler ["Suppressed", { ["pass", _this select 0] call MS_note; }];
		_u addEventHandler ["HitPart", { ["taken", (_this select 0) select 0] call MS_note; }];
		_u addEventHandler ["Killed", { ["death", _this select 0] call MS_note; }];
		_team pushBack _u;
	} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]];
	_g setBehaviour _mood;
	_g setCombatMode _mode;
	_g setFormation "WEDGE";
	_fields pushBack createHashMapFromArray [["l", _l], ["g", _g], ["team", _team], ["pos0", _pos0], ["amb", []], ["objects", []], ["t0", -1]];
	sleep 0.05;
};
sleep 1.5;
{ [[(_x get "team") select 0] call bcombat_fnc_is_active, "the squad must be bCombat's"] call BCT_assertTrue; } forEach _fields;
private _start = time;
if (!_halt) then { { ((_x get "g") addWaypoint [(_x get "pos0") vectorAdd [0, 1400, 0], 0]) setWaypointType "MOVE"; } forEach _fields; };
sleep (_walk - 5);
{ _x set ["spot", (leader (_x get "g")) getPos [_range, _bearing]]; } forEach _fields;
sleep (_start + _walk - time);
private _eh = addMissionEventHandler ["EachFrame", { call MS_tick; }];
private _perf = [diag_frameNo, diag_tickTime, time];
{
	private _f = _x;
	isNil {
		private _team = _f get "team";
		private _spot = _f get "spot";
		if (_kind != "open") then {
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
			private _u = _ag createUnit ["BCT_O_Soldier_F", _p, [], 0, "NONE"];
			_u setVariable ["MS_id", [_f get "l", 10 + _k]];
			_u addEventHandler ["Killed", { ["death", _this select 0] call MS_note; }];
			_u addEventHandler ["FiredMan", { ["shot", _this select 0] call MS_note; }];
			_u allowFleeing 0;
			_u disableAI "PATH";
			_u setPosATL [_p select 0, _p select 1, 0];
			_u setDir (_bearing + 180);
			_u setSkill 0.3;
			_u setSkill ["aimingAccuracy", 0.15];
			{ _u reveal [_x, 4] } forEach _team;
			(_f get "amb") pushBack _u;
		};
		_ag setBehaviour "COMBAT";
		_ag setCombatMode "RED";
		{ _x allowDamage true } forEach _team;
		_f set ["t0", time];
	};
	sleep 0.06;
} forEach _fields;
sleep _window;
isNil { { [_x, "window over"] call MS_close; } forEach (MS_open select { true }); };
removeMissionEventHandler ["EachFrame", _eh];
private _ticks = diag_tickTime - (_perf select 1);
diag_log text format ["[MS] PERF mission=%1 fps=%2 simPerWall=%3 requests=%4", _mission, ((diag_frameNo - (_perf select 0)) / _ticks) toFixed 1,
	((time - (_perf select 2)) / _ticks) toFixed 3, count MS_done];
private _names = [];
{ _names pushBack format ["%1=%2", _y, _x]; } forEach MS_anims;
for "_k" from 0 to (count _names - 1) step 15 do { diag_log text format ["[MS] ANIM %1", (_names select [_k, 15]) joinString " "]; };
{
	private _r = _x;
	(_r get "id") params ["_l", "_i"];
	private _t0 = (_fields select _l) get "t0";
	private _tag = format ["%1 %2 %3", _l, _i, _forEachIndex];
	private _at = (_r get "from") vectorDiff (_r get "origin0");
	private _goal = (_r get "cover") vectorDiff (_r get "origin0");
	private _v = _r get "v";
	diag_log text format ["[MS] R %1 %2", _tag, ([
		((_r get "t") - _t0) toFixed 2, _r get "trigger", _r get "what", (_at select 0) toFixed 2, (_at select 1) toFixed 2, (_goal select 0) toFixed 2, (_goal select 1) toFixed 2,
		(vectorMagnitude _v) toFixed 2, [_v select 0, _v select 1] call MS_heading, round (_r get "dir"), _r get "stance", _r get "anim",
		(_r get "damage") toFixed 2, (_r get "legs") toFixed 2, _r get "cmd", _r get "plan", _r get "leads", _r get "alive", _r get "behind", round (_r get "level"), _r get "stop",
		_r get "unitPos", (_r get "half") toFixed 3, (_r get "two") toFixed 3, (_r get "near") toFixed 3, ((_r get "still") apply { _x toFixed 2 }) joinString "/",
		_r get "order", (_r get "orderT") toFixed 3, _r get "orderWhy", _r get "end", (_r get "endT") toFixed 2, (_r get "endD") toFixed 2
	]) joinString "|"];
	private _notes = (_r get "notes") apply { format ["%1~%2~%3~%4", (_x select 0) toFixed 2, _x select 1, _x select 2, _x select 3] };
	for "_k" from 0 to (count _notes - 1) step 10 do { diag_log text format ["[MS] N %1 %2", _tag, (_notes select [_k, 10]) joinString ";"]; };
	private _dry = (_r get "dry") apply { _x joinString "~" };
	for "_k" from 0 to (count _dry - 1) step 10 do { diag_log text format ["[MS] D %1 %2", _tag, (_dry select [_k, 10]) joinString ";"]; };
	private _path = _r get "path";
	for "_k" from 0 to (count _path - 1) step 22 do { diag_log text format ["[MS] P %1 %2", _tag, (_path select [_k, 22]) joinString ";"]; };
} forEach MS_done;
{
	_x params ["_what", "_id"];
	_id params ["_l", "_i"];
	private _t0 = (_fields select _l) get "t0";
	private _times = _y apply { (_x - _t0) toFixed 2 };
	for "_k" from 0 to (count _times - 1) step 100 do { diag_log text format ["[MS] E %1 %2 %3 %4", _l, _i, _what, (_times select [_k, 100]) joinString ","]; };
} forEach MS_events;
{
	private _f = _x;
	diag_log text format ["[MS] FIELD %1 alive=%2 foes=%3", _f get "l", { alive _x } count (_f get "team"), { alive _x } count (_f get "amb")];
} forEach _fields;
true
