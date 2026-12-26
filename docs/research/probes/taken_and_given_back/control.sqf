// A soldier who leans or steps is taken by a player and given back 5 s later, on a Headless Client, which has a player object. What is left
// on him? How he is taken:
//   control   player remoteControl him, as the Zeus module does
//   player    the player is moved into him with selectPlayer
//   module    the owner variable of the Zeus module alone
//   nobody    he is left alone
// Each way with bCombat as built and ("waits") with a lean record that waits for his release instead of being dropped.
// Line L (a lean handed over by the corner routine): way|record 4 s after he was taken|animation|record 8 s after his release|animation|
//   m gone towards an order in 8 s|animation on the way|and 4 s after he was stopped
// --set "HP_steps_only=true;" leaves the leans out.
// Line P (a step of 2.8 m, taken in his stride): way|how the step ended|m left to the mark as he is given back|m he moved in the next 10 s|m left
private _ready = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 30, 0.25] call BCT_waitUntil;
if (!_ready) exitWith { "HC1 not connected" call HP_log; false };
HP_rows = nil;
private _run = {
	bcombat_degradation_distance = -1; bcombat_player_positions_until = -1;
	HP_built = bcombat_fnc_lean_exit;
	private _source = toString bcombat_fnc_lean_exit;
	private _drop = "|| { isPlayer _unit } || { !isNull remoteControlled _unit } || { lifeState";
	private _i = _source find _drop;
	private _rows = [format ["S built drops a record under control: %1", _i >= 0]];
	if (_i >= 0) then {
		_source = (_source select [0, _i]) + "|| { lifeState" + (_source select [_i + count _drop]);
		private _wait = "{ [_unit] call bcombat_fnc_body_taken }";
		_i = _source find _wait;
		_source = (_source select [0, _i]) + "{ isPlayer _unit } || { !isNull remoteControlled _unit } || " + (_source select [_i]);
	};
	HP_waits = compile _source;
	private _me = player;
	private _n = 0;
	private _new = {
		private _p = [600 + 100 * (_n mod 10), 600 + 100 * floor (_n / 10), 0];
		_n = _n + 1;
		private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _p, [], 0, "CAN_COLLIDE"];
		_u allowDamage false; _u allowFleeing 0; _u setDir 0; (group _u) setBehaviour "COMBAT"; (group _u) setCombatMode "BLUE";
		private _until = time + 10;
		waitUntil { sleep 0.1; _u getVariable ["bcombat_init_done", false] || { time > _until } };
		_u setUnitPosWeak "Middle"; _u setVariable ["bcombat_stance", "Middle"]; doStop _u;
		_until = time + 12;
		waitUntil { sleep 0.1; ([_u] call bcombat_fnc_step_pose) == "Middle" || { time > _until } };
		sleep 1;
		_u
	};
	private _take = {
		params ["_u", "_way"];
		switch (_way) do {
			case "control": { _me remoteControl _u; };
			case "player": { selectPlayer _u; };
			case "module": { _u setVariable ["BIS_fnc_moduleRemoteControl_owner", _me]; };
		};
	};
	private _give = {
		params ["_u", "_way"];
		switch (_way) do {
			case "control": { objNull remoteControl _u; };
			case "player": { selectPlayer _me; };
			case "module": { _u setVariable ["BIS_fnc_moduleRemoteControl_owner", nil]; };
		};
	};
	if (isNil "HP_steps_only") then { {
		private _arm = _x;
		bcombat_fnc_lean_exit = [HP_built, HP_waits] select (_arm == "waits");
		{
			private _way = _x;
			private _u = call _new;
			_u playMoveNow "AadjPknlMstpSrasWrflDleft";
			sleep 1.5;
			isNil { _u setVariable ["bcombat_lean", ["LeanL", time - 1.5, clientOwner], true]; [_u, _way] call _take; };
			sleep 4;
			private _held = _u getVariable ["bcombat_lean", []];
			private _anim = animationState _u;
			private _seen = [isPlayer _u, !isNull remoteControlled _u, local _u];
			sleep 1;
			[_u, _way] call _give;
			sleep 8;
			private _after = _u getVariable ["bcombat_lean", []];
			private _pose = animationState _u;
			private _goal = _u getPos [25, 90];
			_u doMove _goal;
			sleep 4;
			private _walk = animationState _u;
			sleep 4;
			private _gone = 25 - (_u distance2D _goal);
			doStop _u;
			sleep 4;
			_rows pushBack (["L", _arm, _way, _seen, _held isNotEqualTo [], _anim, _after isNotEqualTo [], _pose, _gone toFixed 1, _walk, animationState _u] joinString "|");
			deleteVehicle _u;
		} forEach ["nobody", "control", "player", "module"];
	} forEach ["built", "waits"]; };
	bcombat_fnc_lean_exit = HP_built;
	{
		private _way = _x;
		for "_k" from 1 to 3 do {
			private _u = call _new;
			private _mark = (getPosASL _u) vectorAdd [2.8, 0, 0];
			isNil {
				[_u, _u, getPosATL _u, []] call bcombat_fnc_cover_claim_move;
				[_u, "move", ["STOP", getPosATL _u]] call bcombat_fnc_owner_note_issued;
				[_u, time + 200, time + 200, 5, objNull] call bcombat_fnc_cover_hold_begin;
			};
			private _step = [_u, _mark, 0] call bcombat_fnc_step_start;
			private _until = time + 6;
			waitUntil { sleep 0.01; (_step get "result") != "" || { time > _until } || { (_step get "state") == "go" && { (_step get "jumps") >= 2 } } };
			isNil { if (_way == "nobody") then { [_u, "test"] call bcombat_fnc_step_stop; } else { [_u, _way] call _take; }; };
			sleep 5;
			private _at = getPosASL _u;
			[_u, _way] call _give;
			private _far = 0;
			for "_i" from 1 to 100 do { sleep 0.1; _far = _far max (_u distance2D _at); };
			_rows pushBack (["P", _way, _step get "result", (_at distance2D _mark) toFixed 2, _far toFixed 2, (_u distance2D _mark) toFixed 2, currentCommand _u, animationState _u] joinString "|");
			deleteVehicle _u;
		};
	} forEach ["nobody", "control", "player", "module"];
	HP_rows = _rows;
	publicVariableServer "HP_rows";
};
if (!isNil "HP_steps_only") then { publicVariable "HP_steps_only"; };
[[_run], { params ["_run"]; [] spawn _run; }] remoteExec ["call", owner HC1];
private _got = [{ !isNil "HP_rows" }, 700, 1] call BCT_waitUntil;
if (_got) then { { _x call HP_log; } forEach HP_rows; };
_got
