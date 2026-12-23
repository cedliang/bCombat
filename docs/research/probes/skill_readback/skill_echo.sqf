// What a soldier's skill reads as when it is written in frames close together.
// Returns [frames per second, [[pattern, writer, frames after the first write, reader, sub-skill, [[label, count], ...]], ...]].
//
// A pattern is a list of writes [frame offset, sub-skills, "new" or "same"]. Each new value differs from every earlier
// value of the pattern by 0.05 or more, so a read names the write it came from: "old", "w1", "w2"... A "~" marks a
// value within 0.0045 of a write but not equal to it within 0.0002. bCombat is switched off, so nothing else writes.
params [["_base", [0, 0, 0]], ["_trials", 20], ["_only", []]];

private _savedEnable = bcombat_enable;
bcombat_enable = false;
BCT_se_units = [];
for "_i" from 0 to 5 do {
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _base vectorAdd [8 * _i, 0, 0], [], 0, "NONE"];
	{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT"];
	BCT_se_units pushBack _u;
};
private _both = ["aimingAccuracy", "spotDistance"];
private _patterns = [
	["one write", [[0, _both, "new"]]],
	["same value again", [[0, _both, "same"]]],
	["twice in a frame", [[0, _both, "new"], [0, _both, "new"]]],
	["frames 0 1", [[0, _both, "new"], [1, _both, "new"]]],
	["frames 0 2", [[0, _both, "new"], [2, _both, "new"]]],
	["frames 0 3", [[0, _both, "new"], [3, _both, "new"]]],
	["frames 0 1 2", [[0, _both, "new"], [1, _both, "new"], [2, _both, "new"]]],
	["same then new", [[0, _both, "same"], [1, _both, "new"]]],
	["aim then spotting", [[0, ["aimingAccuracy"], "new"], [1, ["spotDistance"], "new"]]]
] select { _only isEqualTo [] || { (_x select 0) in _only } };
BCT_se_counts = createHashMap;
BCT_se_job = [];
BCT_se_read = {
	params ["_phase"];
	if (BCT_se_job isEqualTo []) exitWith {};
	BCT_se_job params ["_name", "_writer", "_writes", "_f0", "_seen"];
	private _off = diag_frameNo - _f0;
	if (_off < 0 || { _off > 8 }) exitWith {};
	{
		private _u = _x;
		{
			private _v = _u skill _x;
			private _known = (_seen select _forEachIndex) select (BCT_se_units find _u);
			private _label = "other";
			{
				if (abs (_v - _x) < 0.0002) exitWith { _label = ["old", "w" + str _forEachIndex] select (_forEachIndex > 0) };
				if (abs (_v - _x) < 0.0045) exitWith { _label = (["old", "w" + str _forEachIndex] select (_forEachIndex > 0)) + "~" };
			} forEach _known;
			private _c = BCT_se_counts getOrDefault [[_name, _writer, _off, _phase, _x] joinString "|", createHashMap, true];
			_c set [_label, (_c getOrDefault [_label, 0]) + 1];
		} forEach ["aimingAccuracy", "spotDistance"];
	} forEach BCT_se_units;
};
BCT_se_write = {
	params ["_phase"];
	if (BCT_se_job isEqualTo []) exitWith {};
	BCT_se_job params ["_name", "_writer", "_writes", "_f0", "_seen"];
	if (_phase != _writer) exitWith {};
	private _off = diag_frameNo - _f0;
	{
		_x params ["_at", "_skills", "_kind"];
		if (_at != _off) then { continue };
		{
			private _u = _x;
			{
				private _known = (_seen select (["aimingAccuracy", "spotDistance"] find _x)) select (BCT_se_units find _u);
				private _v = _u skill _x;
				if (_kind == "new") then {
					_v = 0.2 + random 0.7;
					while { _known findIf { abs (_x - _v) < 0.05 } >= 0 } do { _v = 0.2 + random 0.7 };
					_known pushBack _v;
				};
				_u setSkill [_x, _v];
			} forEach _skills;
		} forEach BCT_se_units;
	} forEach _writes;
};
BCT_se_run = true;
private _ef = addMissionEventHandler ["EachFrame", { ["frame"] call BCT_se_read; ["frame"] call BCT_se_write }];
private _script = [] spawn {
	while { BCT_se_run } do {
		isNil { ["script"] call BCT_se_read; ["script"] call BCT_se_write };
		private _f = diag_frameNo;
		waitUntil { diag_frameNo > _f };
	};
};
sleep 2;
private _frame0 = diag_frameNo;
private _tick0 = diag_tickTime;
{
	_x params ["_name", "_writes"];
	{
		private _writer = _x;
		for "_i" from 1 to _trials do {
			isNil {
				private _seen = ["aimingAccuracy", "spotDistance"] apply { private _s = _x; BCT_se_units apply { [_x skill _s] } };
				BCT_se_job = [_name, _writer, _writes, diag_frameNo + 1, _seen];
			};
			private _f = diag_frameNo + 13 + floor random 3;
			waitUntil { diag_frameNo >= _f };
		};
	} forEach ["frame", "script"];
} forEach _patterns;
private _fps = (diag_frameNo - _frame0) / (diag_tickTime - _tick0);
BCT_se_run = false;
removeMissionEventHandler ["EachFrame", _ef];
waitUntil { scriptDone _script };
private _rows = [];
{
	private _hist = [];
	{ _hist pushBack [_x, _y] } forEach _y;
	_hist sort true;
	_rows pushBack ((_x splitString "|") + [_hist]);
} forEach BCT_se_counts;
_rows sort true;
{ deleteVehicle _x } forEach BCT_se_units;
bcombat_enable = _savedEnable;
[_fps, _rows]
