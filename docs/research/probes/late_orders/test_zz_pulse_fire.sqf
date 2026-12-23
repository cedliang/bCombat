// Interrupted fire probe: what does a short interruption of the engine's ATTACK cost a soldier in rounds?
//
// Ten squads of four in RED, each 90 m from an enemy who cannot die and does not shoot. Up to three subordinates in an
// ATTACK get a doStop, as a cover hold does, and wait until the ATTACK is back over it. Half of the squads get a doFire at
// the enemy on top ("fire"). After 5 s of counting, one of:
//   none; follow: doFollow of the leader, which stays under the ATTACK; pulse: his own combat mode BLUE and back;
//   both: the pulse and then the doFollow, in one frame; target: both, then a doTarget at the enemy
// Then 10 s of counting. bCombat acts for these squads if BCT_pulseOn, else it leaves them alone.
private _savedSides = +bcombat_allowed_sides;
private _savedUnits = +bcombat_allowed_units;
private _savedDetail = bcombat_degradation_distance;
private _on = missionNamespace getVariable ["BCT_pulseOn", false];
bcombat_degradation_distance = -1;
bcombat_allowed_sides = [resistance];
private _cleanup = [];
private _lanes = [];
{
	private _base = [1200 + 700 * _forEachIndex, 60, 0];
	private _grp = createGroup [west, true];
	for "_k" from 0 to 3 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_k * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_u addEventHandler ["Fired", { (_this select 0) setVariable ["BCT_n", ((_this select 0) getVariable ["BCT_n", 0]) + 1]; }];
		_cleanup pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	private _e = [east, _base vectorAdd [4, 90, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_cleanup append [_e, group _e, _grp];
	_lanes pushBack [_grp, _e, _x];
} forEach [["", "none"], ["", "follow"], ["", "pulse"], ["", "both"], ["", "target"], ["fire", "none"], ["fire", "follow"], ["fire", "pulse"], ["fire", "both"], ["fire", "target"]];
if (_on) then { bcombat_allowed_sides = []; bcombat_allowed_units = flatten (_lanes apply { units (_x select 0) }); };
{ _x params ["_grp", "_e"]; { [_x, 8] call BCT_waitUnitInit; _x reveal [_e, 4]; } forEach units _grp; } forEach _lanes;
private _scripts = [];
{
	_x params ["_grp", "_enemy", "_way"];
	{
		_scripts pushBack ([_x, _enemy, _way, _on] spawn {
			params ["_u", "_enemy", "_way", "_on"];
			_way params ["_born", "_how"];
			if !([{ [_u] call bcombat_fnc_in_engine_attack }, 30, 0.1] call BCT_waitUntil) exitWith {};
			doStop _u;
			sleep 1;
			if !([{ [_u] call bcombat_fnc_in_engine_attack }, 15, 0.1] call BCT_waitUntil) exitWith {};
			if (_born == "fire") then { _u doFire _enemy; };
			_u setVariable ["BCT_n", 0];
			sleep 5;
			private _before = _u getVariable "BCT_n";
			private _was = currentCommand _u;
			_u setVariable ["BCT_n", 0];
			private _below = "";
			isNil {
				if (_how in ["pulse", "both", "target"]) then { _below = [_u] call bcombat_fnc_attack_pulse; };
				if (_how in ["follow", "both", "target"]) then { _u doFollow leader _u; };
				if (_how == "target") then { _u doTarget _enemy; };
			};
			private _t = time;
			private _seq = [];
			private _without = 0;
			private _last = time;
			private _p = getPosATL _u;
			waitUntil {
				private _c = currentCommand _u;
				if !([_u] call bcombat_fnc_in_engine_attack) then { _without = _without + time - _last; };
				_last = time;
				if (_seq isEqualTo [] || { (_seq select -1) select 1 != _c }) then { _seq pushBack [(time - _t) toFixed 2, _c]; };
				time - _t >= 10
			};
			diag_log text format ["[pulsefire] %1", str [_on, _born, _how, _was, _below, _before, _u getVariable "BCT_n", _without toFixed 2, (_u distance2D _p) toFixed 1, assignedTarget _u == _enemy, _seq]];
		});
	} forEach ((units _grp) - [leader _grp]);
} forEach _lanes;
waitUntil { sleep 0.5; _scripts findIf { !scriptDone _x } < 0 };
[_cleanup] call BCT_cleanup;
bcombat_allowed_units = _savedUnits;
bcombat_allowed_sides = _savedSides;
bcombat_degradation_distance = _savedDetail;
[true, "interrupted fire probe ran"] call BCT_assertTrue;
