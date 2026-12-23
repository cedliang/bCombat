// Diagnostics for a soldier handed to the headless client and back. Read-only: it issues nothing.
//
// BCT_handbackWatch [unit, t0, span, var, point]: on the machine that calls it, every frame for span seconds, log each
// change of what the soldier is doing here as [seconds after t0, key, value] into the global array named var:
//   L  [local unit, local group]       C  currentCommand        D  expectedDestination [x, y, mode]
//   A  animationState                  S  getForcedSpeed        U  unitPos              B  combatBehaviour
//   T  bCombat task                    F  bCombat fire pause    H  bCombat holds his movement
//   Z  danger FSM state (bCombat's FSM writes it)               W  assignedTarget is set
//   I  [PATH, MOVE] enabled                                     M  rounds in his weapon (a drop is a shot)
// and every half second p [metres to point, metres to leader, speed, this machine's frames per second].
BCT_handbackWatch = {
	params ["_u","_t0","_span","_var",["_point",[]]];
	private _log = [];
	missionNamespace setVariable [_var,_log];
	if (isNil "BCT_handbackWatches") then { BCT_handbackWatches = [] };
	BCT_handbackWatches pushBack [_u,_t0,time+_span,createHashMap,_log,_point,-1];
	if (!isNil "BCT_handbackWatchId") exitWith {};
	BCT_handbackWatchId = addMissionEventHandler ["EachFrame",{
		{
			_x params ["_u","_t0","_until","_st","_log","_point","_next"];
			if (time > _until || { isNull _u }) then { BCT_handbackWatches set [_forEachIndex,0]; continue };
			private _t = parseNumber ((time - _t0) toFixed 2);
			private _fire = _u getVariable ["bcombat_fire_state",0];
			private _dest = expectedDestination _u;
			{
				_x params ["_k","_v"];
				if !((_st getOrDefault [_k,"none"]) isEqualTo _v) then { _st set [_k,_v]; _log pushBack [_t,_k,_v] };
			} forEach [
				["L",[local _u,local group _u]],
				["C",currentCommand _u],
				["D",[round ((_dest select 0) select 0),round ((_dest select 0) select 1),_dest select 1]],
				["A",animationState _u],
				["S",getForcedSpeed _u],
				["U",unitPos _u],
				["B",combatBehaviour _u],
				["T",[_u] call bcombat_fnc_task_get_name],
				["F",_fire isEqualType createHashMap && { _fire getOrDefault ["paused",false] }],
				["H",[_u,"move"] call bcombat_fnc_owner_holds],
				["Z",_u getVariable ["bcombat_debug_danger_state",""]],
				["W",!isNull assignedTarget _u],
				["I",[_u checkAIFeature "PATH",_u checkAIFeature "MOVE"]],
				["M",_u ammo currentWeapon _u]
			];
			if (time >= _next) then {
				_x set [6,time + 0.5];
				_log pushBack [_t,"p",[[-1,parseNumber ((_u distance2D _point) toFixed 1)] select (_point isNotEqualTo []),
					parseNumber ((_u distance2D leader _u) toFixed 1),parseNumber ((vectorMagnitude velocity _u) toFixed 1),round diag_fps]];
			};
		} forEach BCT_handbackWatches;
		BCT_handbackWatches = BCT_handbackWatches - [0];
		if (BCT_handbackWatches isEqualTo []) then {
			removeMissionEventHandler ["EachFrame",_thisEventHandler];
			BCT_handbackWatchId = nil;
		};
	}];
};

// On the headless client: watch the soldier from now until he has left this machine again (at most _span seconds),
// then send the log to the server as the global _var.
BCT_handbackWatchRemote = {
	params ["_u","_t0","_span","_var",["_point",[]]];
	[_u,_t0,_span,_var,_point] call BCT_handbackWatch;
	private _end = diag_tickTime + _span;
	waitUntil { local _u || { diag_tickTime > _end } };
	waitUntil { !local _u || { diag_tickTime > _end } };
	sleep 1;
	publicVariableServer _var;
};

// The log as compact text: one "t key value" item per change.
BCT_handbackText = {
	params ["_log"];
	(_log apply { format ["%1 %2 %3",_x select 0,_x select 1,_x select 2] }) joinString "; "
};

// The RPT cuts a line at about 1 kB, so print long text as numbered parts.
BCT_handbackLog = {
	params ["_label","_text"];
	private _parts = ceil (count _text / 900) max 1;
	for "_i" from 0 to _parts - 1 do {
		diag_log text format ["%1 %2/%3: %4",_label,_i + 1,_parts,_text select [_i * 900,900]];
	};
};
