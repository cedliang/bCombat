// Needs --hc. The orders bCombat gives without a snapshot and takes back when an action ends: does the machine a soldier
// left give them to him again when he returns, and how long do they last? The server gives each order. Most soldiers go to
// the client and back while it stands. The "stay" ones never leave and show what the same order does without a transfer.
//   moveTo      a moveTo 100 m to the north, cut by the transfer on the way
//   watch       doWatch a point to the north. He stands beside a leader who faces east.
//   watchClear  the same, and doWatch objNull on the server in his Local event on return
//   target      doTarget an enemy to the north, who is then moved 1500 m away
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 12, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _client = owner HC1;
private _copies = 5;
private _lanes = [];
private _all = [];
{
	_x params ["_label", "_travels"];
	private _column = _forEachIndex;
	for "_i" from 1 to _copies do {
		private _at = [3000 + 80 * _column, 3000 + 60 * _i, 0];
		private _g = createGroup [west, true];
		private _leader = _g createUnit ["B_Soldier_TL_F", _at, [], 0, "NONE"];
		private _u = _leader;
		if !("moveTo" in _label) then { _u = _g createUnit ["B_Soldier_F", _at vectorAdd [-8, 0, 0], [], 0, "NONE"]; };
		private _enemy = objNull;
		if ("target" in _label) then {
			_enemy = [east, [3000 + 80 * _column + 10 * _i, 3480, 0]] call BCT_spawnUnit;
			_enemy allowDamage false;
			{ _enemy disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON", "FSM"];
			_enemy setUnitPos "UP";
			_all pushBack _enemy;
		};
		{ _x allowDamage false; _x setDir 90; } forEach units _g;
		_g setBehaviour "AWARE";
		_g setCombatMode "BLUE";
		_all append units _g;
		_lanes pushBack [format ["%1#%2", _label, _i], _u, _leader, _enemy, _label, _travels];
	};
} forEach [["moveTo", true], ["moveToStay", false], ["watch", true], ["watchClear", true], ["watchStay", false], ["target", true], ["targetStay", false], ["free", true]];
sleep 6;
private _stamp = {
	params ["_what"];
	{
		_x params ["_label", "_u", "_leader"];
		diag_log text format ["[BCOMBAT_TEST] INFO orders at=%1 lane=%2 owner=%3 dir=%4 pos=%5 leader=%6 command=%7 target=%8", _what, _label, [_client, 2] find owner _u,
			round getDir _u, (getPosATL _u) apply { round _x }, round (_u distance2D _leader), currentCommand _u, !isNull assignedTarget _u];
	} forEach _lanes;
};
["start"] call _stamp;
private _order = {
	{
		_x params ["", "_u", "", "_enemy", "_label"];
		private _here = getPosATL _u;
		if ("moveTo" in _label) then { _u moveTo (_here vectorAdd [0, 100, 0]); };
		if ("watch" in _label) then { _u doWatch (_here vectorAdd [0, 100, 0]); };
		if ("target" in _label) then { _u reveal [_enemy, 4]; _u doTarget _enemy; };
		if (_label == "watchClear") then {
			_u addEventHandler ["Local", { params ["_u", "_now"]; if (_now) then { _u doWatch objNull; }; }];
		};
	} forEach _lanes;
};
private _travellers = (_lanes select { _x select 5 }) apply { _x select 1 };
// The handover starts first. It takes a few seconds, and the soldiers should not have finished their orders by then.
isNil { { (group _x) setGroupOwner _client } forEach _travellers; };
sleep 1;
isNil _order;
sleep 1.5;
["ordered"] call _stamp;
[{ _travellers findIf { owner _x != _client } < 0 }, 40, 0.05] call BCT_waitUntil;
["away"] call _stamp;
{ if (!isNull (_x select 3)) then { (_x select 3) setPosATL ((getPosATL (_x select 3)) vectorAdd [0, 1500, 0]); }; } forEach _lanes;
sleep 12;
["before the return"] call _stamp;
isNil { { (group _x) setGroupOwner 2 } forEach _travellers; };
[{ _travellers findIf { !local _x } < 0 }, 40, 0.05] call BCT_waitUntil;
["back"] call _stamp;
{ sleep _x; [format ["%1s", [5, 20, 60] select _forEachIndex]] call _stamp; } forEach [5, 15, 40];
// The squads walk 40 m east and stand again. Does an old watch or target still show?
{ if !("moveTo" in (_x select 4)) then { (_x select 2) doMove ((getPosATL (_x select 2)) vectorAdd [40, 0, 0]); }; } forEach _lanes;
sleep 45;
["walked"] call _stamp;
[_all] call BCT_cleanup;
