// Travel into contact. Each squad sets off AWARE and meets three static opponents up the street with nobody told anything.
// At 90 s the opponents go. At 120 s the live waypoint turns. Damage is off so that the same six can be followed throughout.
params ["_seed"];
call compile preprocessFileLineNumbers "observe.sqf";
private _layout = (_seed - 1) mod 2;
private _flip = [1, -1] select ((floor ((_seed - 1) / 2)) mod 2);
private _routes = (call compile preprocessFileLineNumbers "routes.sqf") select { (_x select 1) == _layout };
{
	[_forEachIndex, _x, "AWARE", _flip] call TF_spawnSquad;
	private _post = (_x select 6) select 0;
	private _toward = _post getDir ((_x select 5) select 6);
	private _other = createGroup [east, true];
	private _foes = [];
	{
		_x params ["_back", "_side"];
		private _p = (_post getPos [_back, _toward + 180]) getPos [_side * _flip, _toward + 90];
		_p set [2, 0];
		private _e = _other createUnit ["O_Soldier_F", _p, [], 0, "NONE"];
		_e setPosATL _p;
		_e setDir _toward;
		_e allowDamage false;
		_e allowFleeing 0;
		_e disableAI "PATH";
		_e addEventHandler ["HitPart", {
			(_this select 0) params ["", "_who"];
			private _k = _who getVariable ["TF_id", -1];
			if (_k >= 0) then { TF_hits set [_k, 1 + (TF_hits getOrDefault [_k, 0])] };
		}];
		_foes pushBack _e;
	} forEach [[0, -2], [1, 2], [5, 0]];
	_other setBehaviour "COMBAT";
	_other setCombatMode "YELLOW";
	(TF_squads select _forEachIndex) set [4, _foes];
	diag_log text format ["[TF] foes %1", [_forEachIndex, _foes apply { (getPosATL _x) select [0, 2] apply { round (_x * 10) / 10 } }]];
} forEach _routes;
call compile preprocessFileLineNumbers "swap.sqf";
sleep 4;
{ if (TF_loaded) then { { [[_x, 8] call BCT_waitUnitInit, "actor initialised"] call BCT_assertTrue } forEach (_x select 3) } } forEach TF_squads;
call TF_startRecorder;
{
	private _wp = (_x select 2) addWaypoint [(_x select 1) select 3, 0];
	_wp setWaypointType "MOVE";
} forEach TF_squads;
waitUntil { sleep 0.05; time - TF_zero >= 90 };
diag_log text format ["[TF] gone %1", [round ((time - TF_zero) * 100)]];
{ private _foes = _x select 4; _x set [4, []]; [_foes] call BCT_cleanup } forEach TF_squads;
waitUntil { sleep 0.05; time - TF_zero >= 120 };
[round ((time - TF_zero) * 100)] call TF_edit;
waitUntil { sleep 0.05; time - TF_zero >= 200 };
call TF_stopRecorder;
[{ { !alive _x } count (_x select 3) > 0 } count TF_squads, 0, "all original members alive"] call BCT_assertEqual;
TF_done = true;
