// How long a soldier who stands up from behind a barrier takes to see and fire at an enemy whom only his squadmate has
// seen. Plain Arma. Fields 1.3 km apart: the soldier kneels behind the barrier, the squadmate stands in the open 14 m
// beside him, the enemy stands 75 m north and holds his fire. The squad gets its fire permission as the soldier stands up. By field,
//   still     the enemy stands                walking   the enemy walks east
//   told      still, and reveal at 4          ordered   still, and doFire
//   nudged    still, and the soldier is set 0.5 m aside once he stands
// Line: S case|line of sight from the standing eye|s to his first round|rounds in 20 s ("-" never)
private _run = {
	params ["_o", "_case"];
	private _wall = createVehicle ["Land_HBarrier_3_F", _o, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_o vectorAdd [0, 0, -0.23]);
	private _g = createGroup [west, true];
	private _mate = _g createUnit ["B_Soldier_F", _o vectorAdd [14, -2, 0], [], 0, "NONE"];
	private _u = _g createUnit ["B_Soldier_F", _o vectorAdd [0, -2.84, 0], [], 0, "NONE"];
	_g setBehaviour "COMBAT"; _g setCombatMode "BLUE";
	{ _x allowDamage false; _x allowFleeing 0; _x disableAI "PATH"; _x setDir 0; } forEach [_mate, _u];
	_u setPosATL (_o vectorAdd [0, -2.84, 0]);
	_u setUnitPos "MIDDLE"; _mate setUnitPos "UP"; doStop _u;
	private _until = time + 10;
	waitUntil { sleep 0.1; stance _u == "CROUCH" || { time > _until } };
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _o vectorAdd [0, 75, 0], [], 0, "NONE"];
	_e allowDamage false; _e setUnitPos "UP"; removeAllWeapons _e;
	{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
	_e setBehaviour "CARELESS";
	_until = time + 20;
	waitUntil { sleep 0.1; ((_mate targetKnowledge _e) select 2) > 0 || { time > _until } };
	if (_case == "walking") then { _e forceWalk true; _e doMove (_o vectorAdd [40, 75, 0]); } else { _e disableAI "PATH"; };
	sleep 3;
	private _shots = [];
	_u setVariable ["HP_shots", _shots];
	_u addEventHandler ["Fired", { ((_this select 0) getVariable "HP_shots") pushBack time; }];
	_g setCombatMode "YELLOW";
	_u setUnitPos "UP";
	_until = time + 5;
	waitUntil { sleep 0.05; stance _u == "STAND" || { time > _until } };
	sleep 0.5;
	private _t0 = time;
	switch (_case) do {
		case "told": { _u reveal [_e, 4]; };
		case "ordered": { _u doFire _e; };
		case "nudged": { _u setPosATL ((getPosATL _u) vectorAdd [0.5, 0, 0]); };
	};
	private _vis = [_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e];
	sleep 20;
	(format ["S %1|%2|%3|%4", _case, _vis toFixed 2, if (_shots isEqualTo []) then { "-" } else { ((_shots select 0) - _t0) toFixed 1 }, count _shots]) call HP_log;
	{ deleteVehicle _x; } forEach [_u, _mate, _e, _wall];
};
for "_round" from 1 to 3 do {
	private _lanes = [];
	{
		_lanes pushBack ([[800 + 1300 * (_forEachIndex % 5), 900 + 1500 * floor (_forEachIndex / 5), 0], _x] spawn _run);
	} forEach ["still", "still", "still", "walking", "walking", "walking", "told", "told", "told", "ordered", "ordered", "ordered", "nudged", "nudged", "nudged"];
	waitUntil { sleep 0.5; _lanes findIf { !scriptDone _x } < 0 };
};
true
