// ---- Appended to tests\helpers.sqf by docs/research/probes/throw_at_wall/run.py close and fights: every hand grenade thrown, what stood in front of the thrower and where it burst.
//   TF scene | mission time | ammo | m: thrown by bCombat, e: by Arma | stance | holds cover | m to the first solid thing in the direction of the throw,
//     asked at 0.5 m over his feet, within 6 m | its top over his feet | his eye over his feet | bCombat's check asked again at the throw |
//     range | degrees the grenade leaves to the right of the enemy | s since the throw was decided | burst: m from him, m from the target | dead within 1 s of the burst: himself, his side, the enemy
if (isServer && { isNil "TF_on" }) then {
	TF_on = true;
	TF_throw = {
		params ["_u", "_ammo", "_shot"];
		private _at = getPosASL _u;
		private _task = _u getVariable ["bcombat_task", []];
		private _byMod = ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw";
		private _enemy = if (_byMod) then { (_task param [3, []]) param [0, objNull] } else { objNull };
		private _v = velocity _shot;
		private _way = vectorNormalized [_v select 0, _v select 1, 0];
		private _top = 0;
		private _face = -1;
		for "_i" from 1 to 60 do {
			private _from = _at vectorAdd [0, 0, _i * 0.1];
			private _hit = lineIntersectsSurfaces [_from, _from vectorAdd (_way vectorMultiply 6), _u, _shot, true, 1, "GEOM", "FIRE"];
			if (_hit isEqualTo []) then { if (_i > 5) then { break; }; } else {
				_top = _i * 0.1;
				if (_face < 0) then { _face = ((_hit select 0) select 0) distance2D _at; };
			};
		};
		private _hold = count (((_u getVariable ["bcombat_owner", createHashMap]) getOrDefault ["cover", createHashMap]) getOrDefault ["hold", []]) >= 4;
		private _check = !isNull _enemy && { [_u, _enemy, [5, 60, 5], 5] call bcombat_fnc_grenade_throwable };
		private _row = createHashMapFromArray [["u", _u], ["at", _at], ["side", side group _u], ["enemy", _enemy],
			["head", format ["%1/%2 | %3 | %4 | %5 | %6 | %7 | %8 | %9 | %10 | %11 | %12 | %13 | %14", BCT_currentTest, BCB_scenario, time toFixed 1, _ammo, ["e", "m"] select _byMod, stance _u, _hold,
				_face toFixed 2, _top toFixed 1, (((eyePos _u) select 2) - (_at select 2)) toFixed 2, _check, (if (isNull _enemy) then { -1 } else { _u distance _enemy }) toFixed 1,
				(if (isNull _enemy) then { 0 } else { ((((_way select 0) atan2 (_way select 1)) - (_u getDir _enemy) + 540) mod 360) - 180 }) toFixed 0,
				(time - (_u getVariable ["TF_began", time])) toFixed 1]]];
		_shot setVariable ["TF_row", _row];
		_shot addEventHandler ["Explode", {
			params ["_shot", "_pos"];
			private _row = _shot getVariable "TF_row";
			private _near = (ASLToAGL _pos) nearEntities ["CAManBase", 15];
			_row set ["near", _near select { alive _x }];
			private _enemy = _row get "enemy";
			_row set ["burst", format ["%1 %2", (_pos distance2D (_row get "at")) toFixed 1, (if (isNull _enemy) then { -1 } else { _pos distance2D _enemy }) toFixed 1]];
			[{
				params ["_row"];
				private _dead = (_row get "near") select { !alive _x };
				private _u = _row get "u";
				private _own = { _x != _u && { _x getVariable ["TF_side", sideUnknown] == (_row get "side") } } count _dead;
				diag_log text format ["[TF] %1 | %2 | %3 %4 %5", _row get "head", _row get "burst", [0, 1] select (_u in _dead), _own,
					({ _x != _u } count _dead) - _own];
			}, [_row], 1] call CBA_fnc_waitAndExecute;
		}];
	};
	[] spawn {
		waitUntil { sleep 0.5; missionNamespace getVariable ["bcombat_init_done", false] };
		while { true } do {
			{
				if !(_x getVariable ["TF_seen", false]) then {
					_x setVariable ["TF_seen", true];
					_x setVariable ["TF_side", side group _x];
					// The class handlers of the mod ran before this one, so the throw has its speed. The task still stands.
					_x addEventHandler ["FiredMan", { params ["_u", "_weapon", "", "", "_ammo", "", "_shot"]; if (_weapon == "Throw" && { local _u }) then { [_u, _ammo, _shot] call TF_throw; }; }];
				};
			} forEach allUnits;
			sleep 1;
		};
	};
	// When the throw task began, by its script handle.
	addMissionEventHandler ["EachFrame", {
		{
			private _task = _x getVariable ["bcombat_task", []];
			if (_task isNotEqualTo [] && { (_x getVariable ["TF_task", scriptNull]) isNotEqualTo (_task select 0) }) then {
				_x setVariable ["TF_task", _task select 0];
				_x setVariable ["TF_began", time];
			};
		} forEach allUnits;
	}];
};
