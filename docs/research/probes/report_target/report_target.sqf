// Does a soldier who is told to target an enemy he has not seen himself fire at him, and how soon? Plain Arma, no bCombat. Fields 1.3 km
// apart, as in blind_hold/still_enemy.sqf: he kneels behind a barrier, his squadmate stands in the open 14 m beside him and sees the enemy,
// so he knows him by his squad only. He stands up with a clear line and leave to fire, facing _turn degrees to the side of the enemy.
//   none     nothing else
//   order    glanceAt, doWatch and doTarget at the enemy, what bCombat gives a soldier on a clear line
//   place    doWatch at the place he believes the enemy at, and no target
// Line: S arm|turn|enemy|metres|line at the start|s to his own first sight time|s to his first round|rounds in 20 s|sight time known at that round|
//   his assigned target then   ("-" never)
private _run = {
	params ["_o", "_arm", "_turn", "_moves", "_range"];
	private _wall = createVehicle ["Land_HBarrier_3_F", _o, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_o vectorAdd [0, 0, -0.23]);
	private _g = createGroup [west, true];
	private _mate = _g createUnit ["B_Soldier_F", _o vectorAdd [14, -2, 0], [], 0, "NONE"];
	private _u = _g createUnit ["B_Soldier_F", _o vectorAdd [0, -2.84, 0], [], 0, "NONE"];
	_g setBehaviour "COMBAT"; _g setCombatMode "BLUE";
	{ _x allowDamage false; _x allowFleeing 0; _x disableAI "PATH"; _x setDir 0; } forEach [_mate, _u];
	_u setDir _turn;
	_u setPosATL (_o vectorAdd [0, -2.84, 0]);
	_u setUnitPos "MIDDLE"; _mate setUnitPos "UP"; doStop _u;
	private _until = time + 10;
	waitUntil { sleep 0.1; stance _u == "CROUCH" || { time > _until } };
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _o vectorAdd [0, _range, 0], [], 0, "NONE"];
	_e allowDamage false; _e setUnitPos "UP"; removeAllWeapons _e;
	{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
	_e setBehaviour "CARELESS";
	_until = time + 20;
	waitUntil { sleep 0.1; ((_mate targetKnowledge _e) select 2) > 0 || { time > _until } };
	if (_moves) then { _e forceWalk true; _e doMove (_o vectorAdd [40, _range, 0]); } else { _e disableAI "PATH"; };
	sleep 3;
	private _before = (_u targetKnowledge _e) select 2;
	private _shots = [];
	_u setVariable ["HP_shots", _shots];
	_u setVariable ["HP_enemy", _e];
	_u addEventHandler ["Fired", {
		params ["_u"];
		private _e = _u getVariable "HP_enemy";
		(_u getVariable "HP_shots") pushBack [time, (_u targetKnowledge _e) select 2, assignedTarget _u == _e];
	}];
	_g setCombatMode "YELLOW";
	_mate setUnitCombatMode "BLUE";
	_u setUnitPos "UP";
	_until = time + 5;
	waitUntil { sleep 0.05; stance _u == "STAND" || { time > _until } };
	private _t0 = time;
	private _vis = [_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e];
	switch (_arm) do {
		case "order": { _u glanceAt _e; _u doWatch _e; _u doTarget _e; };
		case "place": { _u doWatch (ASLToATL ((_u targetKnowledge _e) select 6)); };
	};
	private _own = -1;
	_until = time + 20;
	waitUntil {
		sleep 0.05;
		private _seen = (_u targetKnowledge _e) select 2;
		if (_own < 0 && { _seen > _before } && { _seen > 0 }) then { _own = (_seen - _t0) max 0; };
		time > _until
	};
	private _first = _shots param [0, []];
	(format ["S %1|%2|%3|%4|%5|%6|%7|%8|%9|%10", _arm, _turn, ["still", "walks"] select _moves, _range, _vis toFixed 2, if (_own < 0) then { "-" } else { _own toFixed 1 },
		if (_first isEqualTo []) then { "-" } else { ((_first select 0) - _t0) toFixed 1 }, count _shots,
		if (_first isEqualTo []) then { "-" } else { parseNumber ((_first select 1) > 0) }, if (_first isEqualTo []) then { "-" } else { parseNumber (_first select 2) }]) call HP_log;
	{ deleteVehicle _x; } forEach [_u, _mate, _e, _wall];
};
private _cases = [];
{
	private _range = _x;
	{ private _moves = _x; { private _turn = _x; { _cases pushBack [_x, _turn, _moves, _range]; } forEach ["none", "order", "place"]; } forEach [0, 80]; } forEach [false, true];
} forEach [35, 75, 150];
for "_round" from 1 to 3 do {
	private _lanes = [];
	{ _lanes pushBack (([[700 + 1300 * (_forEachIndex % 6), 700 + 1200 * floor (_forEachIndex / 6), 0]] + _x) spawn _run); } forEach _cases;
	waitUntil { sleep 0.5; _lanes findIf { !scriptDone _x } < 0 };
};
true
