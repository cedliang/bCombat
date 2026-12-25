// Native ATTACK can conceal another personal Move after our STOP.
// Withdraw before normal cleanup, or explicitly force the hold cap while
// the attack is still present, to expose the existing hand-back trade-off.
params ["_name","_window","_trials"];
private _sites = [];
private _hops = bcombat_allow_driven_movement;
bcombat_allow_driven_movement = false;
for "_i" from 0 to (_trials - 1) do {
	private _base = [950 + 3000 * (_i mod 3),985 + 3000 * floor (_i / 3),0];
	private _grp = createGroup [west,true];
	private _team = [];
	for "_j" from 0 to 1 do {
		private _actor = _grp createUnit ["B_Soldier_F", _base vectorAdd [4 * _j,0,0], [], 0, "NONE"];
		_actor disableAI "FIREWEAPON";
		_actor allowDamage false;
		_actor allowFleeing 0;
		[_actor,_i] call BCB_watchTrialUnit;
		_team pushBack _actor;
	};
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	(leader _grp) disableAI "PATH";
	_grp enableAttack true;
	private _e = [east,_base vectorAdd [4,1200,0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "MOVE";
	_e disableAI "FIREWEAPON";
	_e setUnitPos "UP";
	[_e,_i] call BCB_watchTrialUnit;
	_sites pushBack [_team,_team select 1,_e,_base,_base vectorAdd [4,155,0]];
};
{
	_x params ["_team","_u","_e","","_north"];
	{ [[_x,8] call BCT_waitUnitInit,"attack actor ready"] call BCT_assertTrue; } forEach _team;
	[leader _u,_north,0,_e] call bcombat_fnc_investigate;
	_x pushBack ([_u] call bcombat_fnc_scout_active);
} forEach _sites;
private _start = time;
sleep 1;
{
	_x params ["","_u"];
	[_u,6] call _walk;
} forEach _sites;
sleep 8;
{
	_x params ["_team","_u","_e","_base","_north"];
	private _prior = ([_u] call bcombat_fnc_cover_hold) param [2,[]];
	_x pushBack (currentCommand _u == "STOP" && { _prior isNotEqualTo [] && { _prior distance2D _north < 0.1 } });
	_x pushBack (!isNil { _u getVariable "bcombat_search_move" });
	// Preserve the STOP until the chosen hand-back. A task could otherwise
	// release it while waiting for an autonomous ATTACK.
	if (_x select 6) then { [_u,time + 60,time + 60] call bcombat_fnc_cover_hold_begin; };
	_u setDir 0;
	_e setPosATL (_base vectorAdd [4,90,0]);
	{ _x reveal [_e,4]; } forEach _team;
} forEach _sites;
sleep 9;
{
	_x params ["_team","_u","_e","_base","_north"];
	(_team + [_e]) call BCB_sampleTrialTargets;
	diag_log text format ["[ENGAGED] %1 %2", _forEachIndex,_team apply { [currentCommand _x,behaviour _x,assignedTarget _x,getAttackTarget _x] }];
	private _attack = [_u] call bcombat_fnc_cover_owns_stop && { [_u] call bcombat_fnc_in_engine_attack } && { assignedTarget _u == _e || { getAttackTarget _u == _e } };
	private _goal = [_base vectorAdd [150,0,0],_north] select (_forEachIndex mod 3 == 1);
	private _input = ["move","same","none"] select (_forEachIndex mod 3);
	if (_input != "none") then { _u doMove _goal; };
	_x append [_attack, _goal, _input, [_u] call bcombat_fnc_in_engine_attack, _u distance2D _goal];
	[_u, _base vectorAdd [-300,0,0]] call _turn;
} forEach _sites;
sleep 1;
{
	private _u = _x select 1;
	_x pushBack (!isNil { _u getVariable "bcombat_search_move" });
	if (_forEachIndex >= 3) then { [_u] call _release; };
} forEach _sites;
sleep 2;
{ deleteVehicle (_x select 2); } forEach _sites;
sleep 10;
{
	_x params ["","_u"];
	[_u] call _release;
	(leader _u) enableAI "PATH";
} forEach _sites;
while { time - _start < _window } do {
	{ (_x select 0) call BCB_sampleTrialTargets; } forEach _sites;
	call (BCT_evidenceSaved select 0);
	sleep 3;
};
{
	_x params ["_team","_u","","","_north","_sent","_held","_tracked","_attack","_goal","_input","_masked","_before","_retained"];
	private _end = ([_u,"cover"] call bcombat_fnc_owner_log_last) param [4,""];
	private _search = ([_u,"search"] call bcombat_fnc_owner_log_last) param [4,""];
	private _gain = _before - (_u distance2D _goal);
	diag_log text format ["[MASK] %1 %2 %3 %4 %5",_forEachIndex,currentCommand _u,expectedDestination _u,getPosATL _u,_u getVariable ["bcombat_owner_log",[]]];
	[_name,_forEachIndex,[["input",_input],["early",parseNumber (_forEachIndex >= 3)],["issued",parseNumber _sent],
		["held",parseNumber _held],["tracked",parseNumber _tracked],["attack",parseNumber _attack],
		["masked",parseNumber _masked],["retained",parseNumber _retained],["sweep",parseNumber ("doFollow" in _search)],
		["replayed",parseNumber (_end == "doMove prior move")],
		["withdrew",parseNumber (_end == "none")],["north",parseNumber ([_u,_north] call _planned)],
		["private",parseNumber (_input != "none" && { [_u,_goal] call _planned } && { _gain > 10 })],
		["gain",_gain toFixed 1],["endStop",parseNumber (currentCommand _u == "STOP")]]] call BCB_emit;
	[_team] call BCT_cleanup;
} forEach _sites;
bcombat_allow_driven_movement = _hops;
