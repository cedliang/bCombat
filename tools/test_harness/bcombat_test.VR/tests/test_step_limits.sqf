// The limits of a driven step (lib/step.sqf). Each soldier holds cover on bCombat's own STOP, on open ground.
//   L1: A man whom something turns away in every frame does not turn for ever: the step ends, by its own time.
//   L2: A step whose correction is refused has not arrived.
//   L3: A mission's speed limit refuses a step and ends one, and it stands afterwards. bCombat's own pause in cover does neither.
//   L4: A mission's stance refuses a step also when it is spelled as bCombat's last own.
//   L5: Moved on in every frame he is steered no faster than a man turns.
//   L6: Tied to something in his stride he has nothing more played on him.
//   L7: A vehicle that stops across what is left of his way ends the stride.
private _saved = [bcombat_dev_body, bcombat_degradation_distance, bcombat_fnc_step_turn, bcombat_fnc_step_tick];
bcombat_dev_body = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

private _names = ["turned", "missed", "speed", "capped", "paused", "tag", "steered", "tied", "vehicle"];
private _men = _names apply {
	private _pos = [5400 + 12 * (_names find _x), 3700, 0];
	private _u = [west, _pos] call BCT_spawnUnit;
	_u allowFleeing 0;
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_u setPosATL _pos;
	_u setDir 0;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	doStop _u;
	_u
};
private _all = [] + _men;
private _of = { _men select (_names find _this) };
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _men;
{ [_x, _x, getPosATL _x, [], time + 300, time + 300] call BCT_fakeCoverHold; } forEach _men;
private _ready = [{ _men findIf { currentCommand _x != "STOP" || { ([_x] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, "every soldier kneels under his STOP"] call BCT_assertTrue;
private _tie = createVehicle ["Land_VR_Shape_01_cube_1m_F", [5400, 3680, 0], [], 0, "CAN_COLLIDE"];
private _car = createVehicle ["B_MRAP_01_F", [5400, 3660, 0], [], 0, "CAN_COLLIDE"];
_car allowDamage false;
private _block = [[5420, 3660, 0]] apply { private _m = [west, _x] call BCT_spawnUnit; _m disableAI "ALL"; _m } select 0;
_all append [_tie, _car, _block];

private _start = {
	params ["_name", "_mark"];
	private _u = _name call _of;
	[_u, (getPosASL _u) vectorAdd _mark, 0] call bcombat_fnc_step_start
};
private _result = { (_this get "result") };
private _done = createHashMap;
isNil {
	// --- L3, L4: before the first stride ---
	private _u = "speed" call _of;
	_u forceSpeed 0.5;
	[["speed", [1, 0, 0]] call _start call _result, "speed cap", "L3 a speed limit refuses the step"] call BCT_assertEqual;
	[_u, "test"] call bcombat_fnc_step_stop;
	_u forceSpeed 20;
	[["speed", [1, 0, 0]] call _start call _result, "", "L3 one above the walk does not"] call BCT_assertEqual;
	[_u, "test"] call bcombat_fnc_step_stop;
	_u forceSpeed -1;
	_u = "paused" call _of;
	[_u, "bcombat_cover_pause", [], true, bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
	_u forceSpeed bcombat_cover_pause_speed;
	[["paused", [1, 0, 0]] call _start call _result, "", "L3 nor does bCombat's own pause"] call BCT_assertEqual;
	[_u, "test"] call bcombat_fnc_step_stop;
	[_u, "bcombat_cover_pause"] call bcombat_fnc_restore_ai_state;
	_u = "tag" call _of;
	_u setUnitPos "UP";
	_u setVariable ["bcombat_stance", "Up"];
	[["tag", [1, 0, 0]] call _start call _result, "mission stance", "L4 the order is the mission's"] call BCT_assertEqual;
	[_u, "test"] call bcombat_fnc_step_stop;

	// --- L1, L2, L5 to L7 ---
	BCT_limitsTurned = "turned" call _of;
	BCT_limitsSteered = "steered" call _of;
	BCT_limitsSteps = [];
	BCT_limitsReal = _saved select [2, 2];
	bcombat_fnc_step_turn = {
		params ["_unit", "", "_want"];
		if (_unit == BCT_limitsTurned) then { _unit setVectorDir [sin (_want + 90), cos (_want + 90), 0]; };
		_this call (BCT_limitsReal select 0)
	};
	bcombat_fnc_step_tick = {
		private _unit = _this get "unit";
		private _steered = _unit == BCT_limitsSteered && { (_this get "state") == "go" } && { (_this get "stopAt") < 0 };
		if (_steered) then {
			private _dir = (getDir _unit) + 40;
			_unit setVectorDir [sin _dir, cos _dir, 0];
			// As if Arma had moved him since the last frame.
			_this set ["pos", (getPosASL _unit) vectorAdd [0, -0.015, 0]];
		};
		private _was = getDir _unit;
		_this call (BCT_limitsReal select 1);
		if (_steered) then { BCT_limitsSteps pushBack [time, abs ([getDir _unit, _was] call bcombat_fnc_step_angle)]; };
	};
	{
		_x params ["_name", "_mark"];
		_done set [_name, [_name, _mark] call _start];
	} forEach [["turned", [1, 0, 0]], ["missed", [1.4, 0, 0]], ["capped", [2, 0, 0]], ["steered", [0, 2.2, 0]], ["tied", [2, 0, 0]], ["vehicle", [2.8, 0, 0]]];
};
private _met = createHashMap;
private _until = time + 12;
while { time < _until && { values _done findIf { (_x get "result") == "" } >= 0 || { count _met < 4 } } } do {
	isNil {
		{
			private _step = _y;
			private _u = _step get "unit";
			if (_x in _met || { (_step get "result") != "" }) then { continue };
			private _stopping = (_step get "state") == "go" && { (_step get "stopAt") >= 0 };
			private _walking = (_step get "state") == "go" && { (_step get "jumps") >= 2 } && { !_stopping };
			switch (_x) do {
				// He is put back by half a metre as he stops, and a man stands where he was to end.
				case "missed": {
					if (_stopping) then {
						_met set [_x, time];
						_u setPosASL ((getPosASL _u) vectorAdd [-0.6, 0, 0]);
						_block setPosASL ((_step get "mark") vectorAdd [0.2, 0, 0]);
					};
				};
				case "capped": { if (_walking) then { _met set [_x, time]; _u forceSpeed 0.5; }; };
				case "tied": { if (_walking) then { _met set [_x, time]; _u attachTo [_tie]; }; };
				case "vehicle": { if (_walking) then { _met set [_x, time]; _car setDir 0; _car setPosASL ((_step get "mark") vectorAdd [1.0, 0, 0.1]); }; };
			};
		} forEach _done;
	};
	if ("tied" in _met && { !("tiedAnim" in _met) } && { time - (_met get "tied") > 0.45 }) then { _met set ["tiedAnim", toLowerANSI (animationState ("tied" call _of))]; };
	sleep 0.01;
};
bcombat_fnc_step_turn = _saved select 2;
bcombat_fnc_step_tick = _saved select 3;
private _text = { private _step = _done get _this; format ["%1: '%2' after %3 s, %4 m off", _this, _step get "result", ((_step getOrDefault ["end", 1e6]) - (_step get "start")) toFixed 2, (_step getOrDefault ["error", -1]) toFixed 2] };
{ diag_log text ("[BCT_STEP] limits " + (_x call _text)); } forEach (keys _done);
{ [_x in _met, "fixture, it came in his stride: " + _x] call BCT_assertTrue; } forEach ["missed", "capped", "tied", "vehicle"];

[(_done get "turned") get "result", "too long", "L1 " + ("turned" call _text)] call BCT_assertEqual;
[(_done get "missed") get "result", "man", "L2 " + ("missed" call _text)] call BCT_assertEqual;
[(_done get "capped") get "result", "speed cap", "L3 " + ("capped" call _text)] call BCT_assertEqual;
[abs ((getForcedSpeed ("capped" call _of)) - 0.5) < 0.01, "L3 the limit stands"] call BCT_assertTrue;
private _rates = [];
{
	if (_forEachIndex > 0) then {
		private _seconds = (_x select 0) - ((BCT_limitsSteps select (_forEachIndex - 1)) select 0);
		if (_seconds > 0) then { _rates pushBack ((_x select 1) / _seconds); };
	};
} forEach BCT_limitsSteps;
diag_log text format ["[BCT_STEP] limits steered at %1 degrees a second", _rates];
[count _rates >= 3 && { selectMax _rates > 20 } && { selectMax _rates <= 1.05 * bcombat_hop_turn_rate }, format ["L5 steered at %1 degrees a second in any frame", _rates]] call BCT_assertTrue;
private _stride = ((_done get "tied") get "plan") get "animL";
[(_done get "tied") get "result", "attached", "L6 " + ("tied" call _text)] call BCT_assertEqual;
[_met getOrDefault ["tiedAnim", ""], _stride, "L6 no stop is played on him"] call BCT_assertEqual;
[(_done get "vehicle") get "result", "something in the way", "L7 " + ("vehicle" call _text)] call BCT_assertEqual;

detach ("tied" call _of);
[_all select { !isNull _x }] call BCT_cleanup;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_limitsTurned", "BCT_limitsSteered", "BCT_limitsSteps", "BCT_limitsReal"];
bcombat_dev_body = _saved select 0;
bcombat_degradation_distance = _saved select 1;
bcombat_player_positions_until = -1;
