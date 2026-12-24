// Which point of the body does Arma measure from one look to the next? bCombat off, companion of test_probe_sight_retest.sqf.
// A jump of 2.6 m behind a block makes the test find nobody. A second later he or the enemy takes another pose, and three seconds after
// that the block goes away: the line is open from every pose, and only the clock and the metres decide when he is looked at.
// One line a lane: [PSR] who does what, the metres the rule needs for the time measured, and by how far each point of the body moved.
call compile preprocessFileLineNumbers "tests\corner_helpers.sqf";
private _saved = bcombat_enable;
bcombat_enable = false;
BCT_points = { params ["_u"]; [getPosASL _u, getPosWorld _u, aimPos _u, eyePos _u, _u modelToWorldVisualWorld (_u selectionPosition "pelvis"), _u modelToWorldVisualWorld (_u selectionPosition "spine3"), _u modelToWorldVisualWorld (_u selectionPosition "head"), unitAimPosition _u] };
private _lanes = [];
private _all = [];
private _n = 0;
for "_rep" from 1 to 2 do {
	{
		_x params ["_do", "_who"];
		private _origin = [2500 + 45 * (_n mod 18), 3000 + 240 * floor (_n / 18), 0];
		_n = _n + 1;
		_all append ([_origin, 60] call BCT_cornerScreen);
		private _wall = [["corner", _origin, 1] call BCT_cornerBuild];
		_all append (_wall select 0);
		private _hid = [_origin, 1, -0.6, -1.3] call BCT_cornerAt;
		private _open = [_origin, 1, 2, -1.3] call BCT_cornerAt;
		private _where = [_origin, 1, 2, 60] call BCT_cornerAt;
		private _u = [west, ASLToATL _open] call BCT_spawnUnit;
		private _e = [east, ASLToATL _where] call BCT_spawnUnit;
		{ _x allowDamage false; _x allowFleeing 0; (group _x) setCombatMode "BLUE"; (group _x) setBehaviour "COMBAT"; } forEach [_u, _e];
		_u setPosASL _open; _u setDir 0; _e setPosASL _where; _e setDir 180;
		{ _u disableAI _x } forEach ["PATH", "FSM", "AUTOCOMBAT", "COVER"];
		{ _e disableAI _x } forEach ["PATH", "TARGET", "AUTOTARGET", "FSM", "COVER", "AUTOCOMBAT"];
		_u setUnitPos "MIDDLE"; _e setUnitPos "UP"; doStop _u; doStop _e;
		_all append [_u, _e];
		_lanes pushBack createHashMapFromArray [["do", _do], ["who", _who], ["o", _origin], ["u", _u], ["e", _e], ["hid", _hid], ["seen", -1], ["walls", _wall select 0]];
	} forEach [["nothing","u"],["lean R","u"],["lean L","u"],["up","u"],["down","u"],["lean R","e"],["lean L","e"],["kneel","e"],["down","e"],["nothing","u"]];
};
sleep 8;
private _t0 = time;
isNil { { (_x get "u") setPosASL (_x get "hid"); } forEach _lanes; };
sleep 1;
{ _x set ["p0", [_x get "u"] call BCT_points]; _x set ["e0", [_x get "e"] call BCT_points]; _x set ["last0", ((_x get "u") targetKnowledge (_x get "e")) select 2]; } forEach _lanes;
{
	private _m = _x get (_x get "who");
	switch (_x get "do") do {
		case "lean R": { _m playMoveNow ((bcombat_lean_poses get "LeanR") select 3); if (_x get "who" == "e") then { _m setUnitPos "MIDDLE"; _m switchMove "aadjpknlmstpsraswrfldright"; }; };
		case "lean L": { _m playMoveNow ((bcombat_lean_poses get "LeanL") select 3); if (_x get "who" == "e") then { _m setUnitPos "MIDDLE"; _m switchMove "aadjpknlmstpsraswrfldleft"; }; };
		case "up": { _m setUnitPos "UP"; };
		case "down": { _m setUnitPos "DOWN"; };
		case "kneel": { _m setUnitPos "MIDDLE"; };
	};
} forEach _lanes;
sleep 3;
isNil { { { deleteVehicle _x } forEach (_x get "walls"); _x set ["p1", [_x get "u"] call BCT_points]; _x set ["e1", [_x get "e"] call BCT_points]; } forEach _lanes; };
private _open = time;
while { time < _open + 22 } do {
	isNil { { private _last = ((_x get "u") targetKnowledge (_x get "e")) select 2; if ((_x get "seen") < 0 && { _last > _open }) then { _x set ["seen", _last - (_x get "last0")]; _x set ["anim", animationState (_x get (_x get "who"))]; }; } forEach _lanes; };
	sleep 0.01;
};
{
	private _l = _x;
	private _d = { params ["_a", "_b"]; private _o = []; { _o pushBack ((_x distance (_b select _forEachIndex)) toFixed 2); } forEach _a; _o joinString " " };
	diag_log text format ["[PSR] %1 %2: needs %3 (seen %4 after the last) | asl world aim eye pelvis spine head uaim | own %5 | enemy %6 | %7", _x get "who", _x get "do", ((20 - (_x get "seen")) / 10) toFixed 2, (_x get "seen") toFixed 2,
		[_x get "p0", _x get "p1"] call _d, [_x get "e0", _x get "e1"] call _d, _x getOrDefault ["anim", ""]];
} forEach _lanes;
[_lanes findIf { (_x get "seen") < 0 } < 0, "every lane was looked at"] call BCT_assertTrue;
[_all] call BCT_cleanup;
{ if (!isNull _x) then { deleteVehicle _x } } forEach _all;
sleep 1;
bcombat_enable = _saved;
