// Calibration: does a scripted round reach a soldier as a real one does, and what does one pass cost him?
// Every subject holds fire (BLUE) so that only incoming rounds act on him.
//   real/script x known/unknown x 100/200 m: one round every 3 s aimed 1.5 m to his right. "real" is an east
//     rifleman made to fire (doWatch on the aim point, forceWeaponFire); "script" is a spawned 6.5 mm round with
//     setShotParents from the same rifleman. "unknown": nobody is revealed to anybody.
//   table/tableCover: scripted rounds every 4 s at increasing miss distances, in the open and behind the barrier.
// Rows: round (one per round: pass, Suppressed distance, getSuppression and bCombat level before and 0.6 s after,
// bCombat's penalty), bin, lane. In the bCombat arm, danger rows list each danger-queue batch of a subject.
FE_params params [["_window", 52]];
private _nBins = ceil (_window / FE_binLen);
private _table = [0.25, 0.5, 1, 1.5, 2, 3, 4, 5, 6, 7, 8, 10];
private _lanes = [];
private _i = 0;
{
	_x params ["_kind", "_range", "_known", ["_aware", false]];
	private _origin = [800 + 1500 * (_i mod 5), 800 + 1500 * floor (_i / 5)];
	private _role = ["target", "forced"] select (_kind == "real");
	private _lane = [format ["c%1", _i], _origin, _range, [[0, "O_Soldier_F", _role]],
		format ["%1/%2/%3%4", _kind, _range, ["unknown", "known"] select _known, ["", "/aware"] select _aware], _nBins, "B_Soldier_F", _kind != "table"] call FE_makeLane;
	(group (_lane get "subject")) setCombatMode "BLUE";
	// Escalation lanes start AWARE: does the first round turn the soldier to COMBAT?
	if (_aware) then { (group (_lane get "subject")) setBehaviour "AWARE" };
	_lane set ["combatAt", -1];
	_lane set ["kind", _kind];
	_lane set ["known", _known];
	_lanes pushBack _lane;
	_i = _i + 1;
} forEach [
	["real", 100, true], ["script", 100, true], ["real", 100, false], ["script", 100, false],
	["real", 200, true], ["script", 200, true], ["real", 200, false], ["script", 200, false],
	["table", 100, true], ["tableCover", 100, true],
	["real", 100, false, true], ["script", 100, false, true], ["real", 200, false, true], ["script", 200, false, true]
];

if (FE_isBCombat) then {
	FE_origQueue = bcombat_fnc_process_danger_queue;
	bcombat_fnc_process_danger_queue = {
		params ["_unit", "_queue"];
		private _lane = _unit getVariable ["FE_lane", createHashMap];
		if (_lane isNotEqualTo createHashMap && { !isNil "FE_t0" }) then {
			["danger", [["lane", _lane get "id"], ["t", (time - FE_t0) toFixed 2], ["causes", _queue apply { [_x select 0, round (_unit distance (_x param [1, [0, 0, 0]]))] }]]] call FE_row;
		};
		_this call FE_origQueue
	};
};

sleep 2;
FE_t0 = time;
{ if (_x get "known") then { [_x] call FE_reveal } } forEach _lanes;
private _efh = addMissionEventHandler ["EachFrame", { call FE_frame }];
// Rounds: scripted ones through the lane queue, real ones forced below.
private _forced = [];
{
	private _lane = _x;
	switch (_lane get "kind") do {
		case "script": { for "_k" from 0 to 9 do { (_lane get "queue") pushBack [6 + 3 * _k, 1.5, 0] } };
		case "real": {};
		case "table": { { (_lane get "queue") pushBack [6 + 4 * _forEachIndex, _x, 0] } forEach _table };
		case "tableCover": { { (_lane get "queue") pushBack [6 + 4 * _forEachIndex, _x, 90] } forEach _table };
	};
} forEach _lanes;
// In time order without sorting (a sort would compare the lanes' HashMaps on equal times).
private _realLanes = _lanes select { (_x get "kind") == "real" };
for "_k" from 0 to 9 do { { _forced pushBack [6 + 3 * _k, _x] } forEach _realLanes };
// The real shooter keeps his rifle on the aim point.
private _aimOf = { params ["_lane"]; (eyePos (_lane get "subject")) vectorAdd [1.5, 0, 0] };
{ if ((_x get "kind") == "real") then { ((_x get "enemies") select 0) doWatch (ASLToAGL ([_x] call _aimOf)) } } forEach _lanes;
private _nextSample = 0;
while { time - FE_t0 < _window } do {
	private _now = time - FE_t0;
	while { _forced isNotEqualTo [] && { ((_forced select 0) select 0) <= _now } } do {
		private _lane = (_forced deleteAt 0) select 1;
		private _e = (_lane get "enemies") select 0;
		_e doWatch (ASLToAGL ([_lane] call _aimOf));
		_e forceWeaponFire [primaryWeapon _e, "Single"];
	};
	if (_now >= _nextSample) then {
		call FE_sample;
		_nextSample = _nextSample + 0.5;
		{ if ((_x get "combatAt") < 0 && { behaviour (_x get "subject") == "COMBAT" }) then { _x set ["combatAt", _now] } } forEach _lanes;
	};
	sleep 0.02;
};
sleep 1;
{
	private _s = _x get "subject";
	private _e = (_x get "enemies") select 0;
	[_x, [["kind", _x get "kind"], ["knows", (_s knowsAbout _e) toFixed 2], ["tkErr", ((_s targetKnowledge _e) select 5) toFixed 1],
		["behaviour", behaviour _s], ["combatAt", (_x get "combatAt") toFixed 1]]] call FE_emit;
} forEach _lanes;
removeMissionEventHandler ["EachFrame", _efh];
if (FE_isBCombat) then { bcombat_fnc_process_danger_queue = FE_origQueue };
FE_t0 = nil;
call FE_clear;
true
