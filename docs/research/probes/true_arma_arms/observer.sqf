
// ---- Appended to bench\helpers.sqf by docs/research/probes/true_arma_arms/run.py. Reads only, on every arm alike.
// For each soldier of a benchmark trial it keeps the time of every rifle round, of every hit on an enemy, of every
// second's position, and every spell at forced speed 0: "f" while the danger fallback's own stop runs, "o" otherwise.
if (isNil "TAA_units") then {
	TAA_units = [];
	TAA_scenario = "";
	TAA_runScenario = BCB_runScenario;
	TAA_watch = BCB_watchTrialUnit;
	TAA_end = BCB_endIsolationCheck;
	TAA_next = 0;
	addMissionEventHandler ["EachFrame", {
		private _sample = time >= TAA_next;
		if (_sample) then { TAA_next = time + 1; };
		{
			_x params ["_u", "_r"];
			if (alive _u) then {
				private _kind = "";
				if (getForcedSpeed _u == 0) then {
					_kind = ["o", "f"] select ((_u getVariable ["bcombat_debug_danger_state", ""]) == "stop/fire");
				};
				private _spell = _r get "spell";
				if (_kind != (_spell select 0)) then {
					if ((_spell select 0) != "") then { (_r get "holds") pushBack [_spell select 0, (_spell select 1) toFixed 1, time toFixed 1, _spell select 2]; };
					_r set ["spell", [_kind, time, (vectorMagnitude velocity _u) toFixed 1]];
				};
				private _gest = _u getVariable ["lastGestFreezeT", -1000];
				if (_gest != (_r get "gest")) then { _r set ["gest", _gest]; _r set ["signals", (_r get "signals") + 1]; };
				if (_sample) then {
					private _p = getPosATL _u;
					(_r get "path") pushBack format ["%1:%2:%3", round (time - (_r get "born")), round ((_p select 0) - ((_r get "at") select 0)), round ((_p select 1) - ((_r get "at") select 1))];
				};
			} else {
				if (!isNull _u && { (_r get "died") < 0 }) then { _r set ["died", time]; };
				private _spell = _r get "spell";
				if ((_spell select 0) != "") then {
					(_r get "holds") pushBack [_spell select 0, (_spell select 1) toFixed 1, time toFixed 1, _spell select 2];
					_r set ["spell", ["", 0, 0]];
				};
			};
		} forEach TAA_units;
	}];
};
BCB_runScenario = {
	private _go = _this call TAA_runScenario;
	if (_go) then { TAA_scenario = _this select 0; TAA_units = []; };
	_go
};
BCB_watchTrialUnit = {
	params ["_unit", "_trial"];
	_this call TAA_watch;
	private _side = ["e", "w"] select (side group _unit == west);
	private _r = createHashMapFromArray [["trial", _trial], ["side", _side], ["born", time], ["at", getPosATL _unit], ["died", -1],
		["shots", []], ["hits", []], ["holds", []], ["path", []], ["spell", ["", 0, 0]], ["gest", -1000], ["signals", 0]];
	TAA_units pushBack [_unit, _r];
	_unit setVariable ["TAA_rec", _r];
	_unit addEventHandler ["FiredMan", {
		params ["_who", "_weapon"];
		if (_weapon == primaryWeapon _who) then { ((_who getVariable "TAA_rec") get "shots") pushBack (time toFixed 1); };
	}];
	_unit addEventHandler ["HitPart", {
		(_this select 0) params ["_hit", "_from"];
		private _rec = _from getVariable "TAA_rec";
		if (!isNil "_rec" && { side group _from != side group _hit }) then { (_rec get "hits") pushBack (time toFixed 1); };
	}];
};
BCB_endIsolationCheck = {
	{
		_x params ["", "_r"];
		private _id = format ["%1 %2 %3 %4", TAA_scenario, _r get "trial", _r get "side", _forEachIndex];
		private _spell = _r get "spell";
		if ((_spell select 0) != "") then { (_r get "holds") pushBack [_spell select 0, (_spell select 1) toFixed 1, time toFixed 1, _spell select 2]; };
		diag_log text format ["[TAA] unit %1 born=%2 died=%3 end=%4 signals=%5", _id, (_r get "born") toFixed 1, (_r get "died") toFixed 1, time toFixed 1, _r get "signals"];
		{
			private _key = _x;
			private _all = _r get _key;
			for "_i" from 0 to (count _all - 1) step 40 do {
				diag_log text format ["[TAA] %1 %2 %3", _key, _id, ((_all select [_i, 40]) apply { if (_x isEqualType []) then { _x joinString "/" } else { _x } }) joinString ","];
			};
		} forEach ["shots", "hits", "holds", "path"];
	} forEach TAA_units;
	TAA_units = [];
	_this call TAA_end;
};
