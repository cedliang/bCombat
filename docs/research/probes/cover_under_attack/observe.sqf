// Log-only observer for benchmark missions: one record for each cover move bCombat asks for, from the request to its end.
// Load it at the top of initServer.sqf, after helpers.sqf, in a throwaway checkout (see README.md). It wraps
// bcombat_fnc_owner_log to hear about moves and reads the engine every frame for the soldiers who are on one. It gives no order.
//
// [CUO] M <id> #<part># [who, side, leads, leader alive, seconds into the mission, trigger, metres, command, seconds under
//       ATTACK (-1: none), metres to his attack target (-1), unit combat mode, behaviour, suppression level, speed, end, its reason,
//       seconds, events]
// [CUO] S <id> #<part># samples every 0.1 s: seconds/metres to the spot/metres from the start/speed/plan off the spot/command
[] spawn {
	waitUntil { sleep 0.05; !isNil "bcombat_init_done" && { bcombat_init_done } };
	CUO_n = 0;
	CUO_open = [];
	CUO_print = {
		params ["_tag", "_text"];
		for "_i" from 0 to (ceil (count _text / 900) max 1) - 1 do { diag_log text format ["[CUO] %1 #%2#%3", _tag, _i, _text select [_i * 900, 900]]; };
	};
	CUO_close = {
		params ["_u", "_r", "_end", "_why"];
		CUO_open = CUO_open - [_u];
		_u setVariable ["CUO_r", nil];
		private _id = _r get "id";
		[format ["M %1", _id], str ((_r get "head") + [_end, _why, (time - (_r get "t0")) toFixed 2, _r get "events"])] call CUO_print;
		[format ["S %1", _id], (_r get "samples") joinString " "] call CUO_print;
	};
	CUO_orig = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		_this call CUO_orig;
		params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""], ["_trigger", ""]];
		if (_activity == "cover") then {
			private _r = _unit getVariable "CUO_r";
			if (_phase == "requested") then {
				if (!isNil "_r") then { [_unit, _r, "superseded", ""] call CUO_close; };
				private _spot = [_unit] call bcombat_fnc_cover_target;
				if (_spot isEqualTo []) exitWith {};
				CUO_n = CUO_n + 1;
				private _attack = [_unit] call bcombat_fnc_in_engine_attack;
				private _t = getAttackTarget _unit;
				private _last = (_unit getVariable ["bcombat_owner_log", []]) select -1;
				_r = createHashMapFromArray [["id", CUO_n], ["t0", time], ["spot", _spot], ["from", getPosATL _unit], ["events", []], ["samples", []], ["next", 0], ["cmd", ""], ["on", ""]];
				_r set ["head", [str _unit, str side group _unit, _unit == leader _unit, alive leader _unit, time toFixed 2, _last select 3,
					(_unit distance2D _spot) toFixed 1, currentCommand _unit, (if (_attack) then { time - (_unit getVariable ["CUO_since", time]) } else { -1 }) toFixed 1,
					(if (isNull _t) then { -1 } else { _unit distance2D _t }) toFixed 0, unitCombatMode _unit, behaviour _unit,
					(_unit getVariable ["bcombat_suppression_level", 0]) toFixed 0, (vectorMagnitude velocity _unit) toFixed 1]];
				_unit setVariable ["CUO_r", _r];
				CUO_open pushBack _unit;
			} else {
				if (isNil "_r") exitWith {};
				(_r get "events") pushBack [(time - (_r get "t0")) toFixed 2, _phase, _outcome, _reason];
				if (_phase in ["holding", "arrived", "abandoned", "released"]) then { [_unit, _r, _phase, _reason] call CUO_close; };
			};
		} else {
			if (_activity == "attack") then {
				private _r = _unit getVariable "CUO_r";
				if (!isNil "_r") then { (_r get "events") pushBack [(time - (_r get "t0")) toFixed 2, "attack " + _phase, _outcome, _reason]; };
			};
		};
	};
	CUO_scan = 0;
	addMissionEventHandler ["EachFrame", {
		if (time >= CUO_scan) then {
			CUO_scan = time + 0.25;
			{
				if ([_x] call bcombat_fnc_in_engine_attack) then {
					if (isNil { _x getVariable "CUO_since" }) then { _x setVariable ["CUO_since", time]; };
				} else {
					if (!isNil { _x getVariable "CUO_since" }) then { _x setVariable ["CUO_since", nil]; };
				};
			} forEach allUnits;
		};
		{
			private _u = _x;
			private _r = _u getVariable "CUO_r";
			if (isNil "_r") then { continue };
			if (isNull _u || { !alive _u }) then { [_u, _r, "died", ""] call CUO_close; continue };
			private _t = time - (_r get "t0");
			if (_t > 60) then { [_u, _r, "still open", ""] call CUO_close; continue };
			private _spot = _r get "spot";
			(expectedDestination _u) params [["_plan", [0, 0, 0]], ["_kind", ""]];
			private _cmd = currentCommand _u;
			private _off = _plan distance2D _spot;
			if (_cmd != (_r get "cmd")) then { _r set ["cmd", _cmd]; (_r get "events") pushBack [_t toFixed 2, "command", _cmd, ""]; };
			private _on = [["off", "on"] select (_off <= 2.5), "none"] select (_kind == "DoNotPlan");
			if (_on != (_r get "on")) then { _r set ["on", _on]; (_r get "events") pushBack [_t toFixed 2, "plan", _on, _off toFixed 0]; };
			if (time >= (_r get "next")) then {
				_r set ["next", time + 0.095];
				(_r get "samples") pushBack format ["%1/%2/%3/%4/%5/%6", _t toFixed 1, (_u distance2D _spot) toFixed 1, (_u distance2D (_r get "from")) toFixed 1,
					(vectorMagnitude velocity _u) toFixed 1, _off toFixed 0, _cmd select [0, 1]];
			};
		} forEach +CUO_open;
	}];
};
