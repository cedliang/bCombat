// Unscored local Eden exercise. No AI, order or visibility changes from the camera.
if (!hasInterface) exitWith {};
if (isMultiplayer) exitWith { hint "Open Cover Patrol in single-player."; };
waitUntil { sleep 0.1; time > 0 && { !isNull player } };
if (isNil "bcombat_fnc_bullet_incoming" || { !(missionNamespace getVariable ["bcombat_enable",false]) }) exitWith {
	hint "Load CBA and one enabled bCombat build.";
};
player allowDamage false;
player setCaptive true;
player setPosATL [25610,21334,0.15];
BCP_active = false;
BCP_actors = [];
{
	player addAction [_x,{
		params ["","","","_case"];
		if (BCP_active) exitWith {};
		BCP_active = true;
		private _scene = [_case] execVM "trial.sqf";
		waitUntil { sleep 0.05; scriptDone _scene || { count BCP_actors == 6 } };
		if (scriptDone _scene) exitWith { BCP_active = false; };
		private _cam = "camera" camCreate ((getPosATL (BCP_actors select 0)) vectorAdd [0,-16,44]);
		_cam cameraEffect ["INTERNAL","BACK"];
		showCinemaBorder false;
		private _tags = addMissionEventHandler ["Draw3D",{
			{
				if (!isNull _x) then {
					private _id = ["L","2","3","4","5","6"] select _forEachIndex;
					private _colour = [[1,0.86,0.44,1],[0.4,0.95,1,1]] select (_forEachIndex == 0);
					drawIcon3D ["",_colour,(getPosATLVisual _x) vectorAdd [0,0,2.4],0,0,0,_id,2,0.04,"RobotoCondensed"];
				};
			} forEach BCP_actors;
		}];
		while { !scriptDone _scene && { count BCP_actors == 6 } } do {
			private _points = BCP_actors apply { getPosATLVisual _x };
			private _centre = [0,0,0];
			{ _centre = _centre vectorAdd _x; } forEach _points;
			_centre = _centre vectorMultiply (1/6);
			private _radius = selectMax (_points apply { _x distance2D _centre });
			private _height = 38 max (13 + 2.2*_radius);
			_cam camSetTarget (_centre vectorAdd [0,0,1]);
			_cam camSetPos (_centre vectorAdd [0,-0.34*_height,_height]);
			_cam camSetFov 1;
			_cam camCommit 0.20;
			sleep 0.14;
		};
		removeMissionEventHandler ["Draw3D",_tags];
		_cam cameraEffect ["TERMINATE","BACK"];
		camDestroy _cam;
		BCP_actors = [];
		BCP_active = false;
	},["streetsA","streetsB"] select _forEachIndex,6 - _forEachIndex*0.1,false,true,"","!BCP_active"];
} forEach ["Watch the six on street A","Watch the six on street B"];
hint "Open the action menu to choose a street. The view keeps north at the top. Each observation lasts two minutes.";
