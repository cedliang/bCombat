// Unscored single-player spectator controller. Leaves all bCombat gameplay settings untouched.
if (!hasInterface) exitWith {};
waitUntil { sleep 0.1; time > 0 && { !isNull player } };
player allowDamage false;
player setCaptive true;

BTFP_active = false;
BTFP_squads = [];
BTFP_objs = [];
BTFP_cam = objNull;
BTFP_followIdx = -1;
BTFP_drawEh = -1;
BTFP_loop = scriptNull;

BTFP_stop = {
	if (!isNull BTFP_loop && { !scriptDone BTFP_loop }) then { terminate BTFP_loop; };
	if (BTFP_drawEh >= 0) then { removeMissionEventHandler ["Draw3D", BTFP_drawEh]; BTFP_drawEh = -1; };
	if (!isNull BTFP_cam) then {
		BTFP_cam cameraEffect ["TERMINATE", "BACK"];
		camDestroy BTFP_cam;
		BTFP_cam = objNull;
	};
	{
		_x params ["", "_grp", "_units"];
		{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _units;
		if (!isNull _grp) then { deleteGroup _grp; };
	} forEach BTFP_squads;
	{ if (!isNull _x) then { deleteVehicle _x; }; } forEach BTFP_objs;
	BTFP_squads = [];
	BTFP_objs = [];
	BTFP_active = false;
	hint "Battle reset. Use the action menu to start again.";
};

BTFP_start = {
	params ["_orient"];
	if (BTFP_active) then { call BTFP_stop; };
	BTFP_active = true;
	BTFP_followIdx = -1;
	BTFP_loop = [_orient] execVM "scene.sqf";
	waitUntil { sleep 0.1; count BTFP_squads > 0 || { scriptDone BTFP_loop } };
	if (count BTFP_squads == 0) exitWith { BTFP_active = false; };

	BTFP_cam = "camera" camCreate (BTFP_camOrigin vectorAdd [0, -60, 120]);
	BTFP_cam cameraEffect ["INTERNAL", "BACK"];
	showCinemaBorder false;

	BTFP_drawEh = addMissionEventHandler ["Draw3D", {
		{
			_x params ["_sqName", "", "_units", "_isAtk"];
			{
				if (!isNull _x && { alive _x }) then {
					private _spd = vectorMagnitude velocity _x;
					private _sup = _x getVariable ["bcombat_suppression_level", 0];
					private _col = if (_isAtk) then { [0.25, 0.85, 1, 1] } else { [1, 0.45, 0.35, 1] };
					if (_sup >= 15) then { _col = [1, 0.25, 0.25, 1]; } else {
						if (_spd < 0.3) then { _col = [1, 0.82, 0.25, 1]; };
					};
					private _lbl = format ["%1-%2", _sqName select [0, 2], _forEachIndex];
					drawIcon3D ["", _col, (getPosATLVisual _x) vectorAdd [0, 0, 2.3], 0, 0, 0, _lbl, 2, 0.032, "RobotoCondensed"];
				};
			} forEach _units;
		} forEach BTFP_squads;
	}];

	[] spawn {
		while { BTFP_active && { !isNull BTFP_cam } } do {
			private _pts = [];
			if (BTFP_followIdx >= 0 && { BTFP_followIdx < count BTFP_squads }) then {
				private _us = (BTFP_squads select BTFP_followIdx) select 2;
				{ if (alive _x) then { _pts pushBack (getPosATLVisual _x); }; } forEach _us;
			} else {
				{
					{ if (alive _x) then { _pts pushBack (getPosATLVisual _x); }; } forEach (_x select 2);
				} forEach BTFP_squads;
			};
			if (count _pts > 0) then {
				private _c = [0, 0, 0];
				{ _c = _c vectorAdd _x; } forEach _pts;
				_c = _c vectorMultiply (1 / (count _pts));
				private _rad = 25 max (selectMax (_pts apply { _x distance2D _c }));
				private _h = if (BTFP_followIdx >= 0) then { 36 max (18 + 1.4 * _rad) } else { 95 max (30 + 1.15 * _rad) };
				BTFP_cam camSetTarget (_c vectorAdd [0, 0, 1]);
				BTFP_cam camSetPos (_c vectorAdd [0, -0.45 * _h, _h]);
				BTFP_cam camSetFov 0.9;
				BTFP_cam camCommit 0.25;
			};
			sleep 0.2;
		};
	};
};

player addAction ["Start 24v24 (West attacks)", { ["w"] spawn BTFP_start; }, nil, 10, false, true, "", "!BTFP_active"];
player addAction ["Start 24v24 (East attacks)", { ["e"] spawn BTFP_start; }, nil, 9.9, false, true, "", "!BTFP_active"];
player addAction ["Camera: Full battle overview", { BTFP_followIdx = -1; }, nil, 9.5, false, true, "", "BTFP_active"];
{
	player addAction [format ["Camera: Follow squad %1", _x], { params ["","","","_i"]; BTFP_followIdx = _i; }, _forEachIndex, 9.0 - 0.1 * _forEachIndex, false, true, "", "BTFP_active"];
} forEach ["A1", "A2", "A3", "D1", "D2", "D3"];
player addAction ["Reset / Stop battle", { call BTFP_stop; }, nil, 1.0, false, true, "", "BTFP_active"];

hint "Open the action menu (scroll wheel) to launch the 24v24 scene. Standard bCombat settings apply.";
