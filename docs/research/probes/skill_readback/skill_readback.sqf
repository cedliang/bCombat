// What a soldier's skill reads as after setSkill, by the point in the frame that writes and the point that reads.
// Returns [frames per second, [[writer, reader, frames later, new, old, other], ...], [[writer, trace], ...]].
//
// Phases, each of them both a writer and a reader:
//   eachframe    an EachFrame mission event handler
//   pfh          a CBA per-frame handler
//   script       a spawned script
//   atomic       a spawned script inside isNil, as bCombat's maintenance pass writes
//   suppressed   a Suppressed event handler, raised by a real round passing the first soldier
// Every phase reads on every frame (suppressed only when a round passes). One phase at a time writes, to all soldiers,
// a value at least 0.05 from the old one. A read counts as new, old or other by the written value. Reads in the
// writer's own phase straight after the write are the reader "readback".
// bCombat is switched off, so nothing else writes a skill.
params [["_base", [0, 0, 0]], ["_trials", 30]];

private _savedEnable = bcombat_enable;
bcombat_enable = false;

private _spawn = {
	params ["_side", "_class", "_pos", "_inert"];
	private _u = (createGroup [_side, true]) createUnit [_class, _pos, [], 0, "NONE"];
	_u allowDamage false;
	_u allowFleeing 0;
	(group _u) setCombatMode "BLUE";
	{ _u disableAI _x } forEach (["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT"] + ([[], ["FSM", "WEAPONAIM"]] select _inert));
	_u setUnitPos "UP";
	_u
};
BCT_sk_units = [];
for "_i" from 0 to 5 do {
	BCT_sk_units pushBack ([west, "B_Soldier_F", _base vectorAdd [8 * _i, 0, 0], _i > 2] call _spawn);
};
private _shooter = [east, "O_Soldier_F", _base vectorAdd [0, 35, 0], true] call _spawn;
_shooter setBehaviour "COMBAT";
private _aim = _base vectorAdd [1, -10, 1.3];
_shooter setDir (_shooter getDir _aim);
_shooter doWatch _aim;

BCT_sk_due = "";
BCT_sk_act = [];
BCT_sk_run = true;
BCT_sk_counts = createHashMap;
BCT_sk_traces = createHashMap;
BCT_sk_events = 0;

BCT_sk_count = {
	params ["_key", "_reads", "_old", "_new"];
	private _c = BCT_sk_counts getOrDefault [_key, [0, 0, 0], true];
	{
		_x params ["_ac", "_sd", "_final"];
		(_old select _forEachIndex) params ["_oAc", "_oSd", "_oFinal"];
		(_new select _forEachIndex) params ["_nAc", "_nSd"];
		private _k = 2;
		if (abs (_ac - _nAc) < 0.004 && { abs (_sd - _nSd) < 0.004 }) then { _k = 0 };
		if (abs (_ac - _oAc) < 0.004 && { abs (_sd - _oSd) < 0.004 }) then { _k = 1 };
		_c set [_k, (_c select _k) + 1];
	} forEach _reads;
};
BCT_sk_read = { BCT_sk_units apply { [_x skill "aimingAccuracy", _x skill "spotDistance", _x skillFinal "aimingAccuracy"] } };
BCT_sk_touch = {
	params ["_phase"];
	if (BCT_sk_act isNotEqualTo []) then {
		BCT_sk_act params ["_w", "_f", "_old", "_new"];
		private _off = diag_frameNo - _f;
		if (_off <= 4) then {
			private _reads = call BCT_sk_read;
			[format ["%1|%2|%3", _w, _phase, _off], _reads, _old, _new] call BCT_sk_count;
			private _t = BCT_sk_traces getOrDefault [_w, [_f, [["old"] + (_old select 1), ["want"] + (_new select 1)]], true];
			if (_t select 0 == _f) then {
				(_reads select 1) params ["_ac", "", "_final"];
				(_t select 1) pushBack [_off, _phase, _ac toFixed 3, _final toFixed 3];
			};
		};
	};
	if (BCT_sk_due == _phase) then {
		BCT_sk_due = "";
		private _old = call BCT_sk_read;
		private _new = _old apply {
			_x params ["_ac", "_sd"];
			private _pick = { params ["_v"]; private _n = 0.2 + random 0.7; while { abs (_n - _v) < 0.05 } do { _n = 0.2 + random 0.7 }; _n };
			[[_ac] call _pick, [_sd] call _pick]
		};
		{
			(_new select _forEachIndex) params ["_ac", "_sd"];
			_x setSkill ["aimingAccuracy", _ac];
			_x setSkill ["spotDistance", _sd];
		} forEach BCT_sk_units;
		BCT_sk_act = [_phase, diag_frameNo, _old, _new];
		[format ["%1|readback|0", _phase], call BCT_sk_read, _old, _new] call BCT_sk_count;
	};
};

private _ef = addMissionEventHandler ["EachFrame", { ["eachframe"] call BCT_sk_touch }];
private _pfh = [{ ["pfh"] call BCT_sk_touch }, 0] call CBA_fnc_addPerFrameHandler;
(BCT_sk_units select 0) addEventHandler ["Suppressed", { BCT_sk_events = BCT_sk_events + 1; ["suppressed"] call BCT_sk_touch }];
private _scripts = [
	[] spawn { while { BCT_sk_run } do { ["script"] call BCT_sk_touch; private _f = diag_frameNo; waitUntil { diag_frameNo > _f } } },
	[] spawn { while { BCT_sk_run } do { isNil { ["atomic"] call BCT_sk_touch }; private _f = diag_frameNo; waitUntil { diag_frameNo > _f } } }
];

private _weapon = primaryWeapon _shooter;
sleep 3;
private _frame0 = diag_frameNo;
private _tick0 = diag_tickTime;
{
	private _w = _x;
	for "_i" from 1 to _trials do {
		_shooter setVehicleAmmo 1;
		BCT_sk_due = _w;
		private _until = diag_tickTime + 3;
		if (_w == "suppressed") then {
			while { BCT_sk_due != "" && { diag_tickTime < _until } } do {
				_shooter forceWeaponFire [_weapon, "Single"];
				sleep 0.2;
			};
		} else {
			waitUntil { BCT_sk_due == "" || { diag_tickTime > _until } };
		};
		BCT_sk_due = "";
		private _f = diag_frameNo + 6 + floor random 4;
		waitUntil { diag_frameNo >= _f };
	};
} forEach ["eachframe", "pfh", "script", "atomic", "suppressed"];
private _fps = (diag_frameNo - _frame0) / (diag_tickTime - _tick0);

BCT_sk_run = false;
removeMissionEventHandler ["EachFrame", _ef];
[_pfh] call CBA_fnc_removePerFrameHandler;
waitUntil { _scripts findIf { !scriptDone _x } < 0 };
private _rows = [];
{ _rows pushBack ((_x splitString "|") + _y) } forEach BCT_sk_counts;
_rows sort true;
private _traces = [];
{ _traces pushBack [_x, _y select 1] } forEach BCT_sk_traces;
{ deleteVehicle _x } forEach (BCT_sk_units + [_shooter]);
bcombat_enable = _savedEnable;
[_fps, BCT_sk_events, _rows, _traces]
