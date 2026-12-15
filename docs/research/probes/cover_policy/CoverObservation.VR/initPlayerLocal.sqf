// Eden or single-player only. No remote orders, network callbacks or
// scoring. The camera follows the original pair through any separation.
if (!hasInterface) exitWith {};
if (isMultiplayer) exitWith { hint "Open Cover Observation in single-player."; };
waitUntil { sleep 0.1; time > 0 && { !isNull player } };
if (isNil "bcombat_fnc_bullet_incoming" || { !(missionNamespace getVariable ["bcombat_enable",false]) }) exitWith {
	hint "Start Arma with CBA and one enabled bCombat build.";
};
player allowDamage false;
player setCaptive true;
BCP_active = false;
BCP_actors = [];
{
	_x params ["_name","_case"];
	player addAction [_name,{
		params ["","","","_case"];
		if (BCP_active) exitWith {};
		BCP_active = true;
		private _scene = [_case] execVM "trial.sqf";
		waitUntil { sleep 0.05; scriptDone _scene || { count BCP_actors == 2 } };
		if (scriptDone _scene) exitWith { BCP_active = false; };
		private _cam = "camera" camCreate [2002,1972,18];
		_cam cameraEffect ["INTERNAL","BACK"];
		showCinemaBorder false;
		private _tags = addMissionEventHandler ["Draw3D",{
			{
				if (!isNull _x) then {
					drawIcon3D ["",[[0.45,0.95,1,1],[1,0.83,0.4,1]] select _forEachIndex,
						(getPosATLVisual _x) vectorAdd [0,0,2.45],0,0,0,["L","P"] select _forEachIndex,2,0.045,"RobotoCondensed"];
				};
			} forEach BCP_actors;
		}];
		while { !scriptDone _scene && { count BCP_actors == 2 } } do {
			BCP_actors params ["_a","_b"];
			private _mid = ((getPosATLVisual _a) vectorAdd (getPosATLVisual _b)) vectorMultiply 0.5;
			private _back = 24 max (1.32 * (_a distance2D _b));
			_cam camSetTarget (_mid vectorAdd [0,4,1]);
			_cam camSetPos (_mid vectorAdd [0,-_back,0.78 * _back]);
			_cam camSetFov 0.95;
			_cam camCommit 0.22;
			sleep 0.12;
		};
		removeMissionEventHandler ["Draw3D",_tags];
		_cam cameraEffect ["TERMINATE","BACK"];
		camDestroy _cam;
		BCP_actors = [];
		BCP_active = false;
	},_case,6 - _forEachIndex * 0.1,false,true,"","!BCP_active"];
} forEach [
	["Watch live contact","live"],
	["Both react together, leader first","leader"],
	["Both react together, partner first","partner"],
	["Partner leaves, then leader on an editable route","apart"],
	["Partner leaves, then leader on fixed Moves","point"],
	["Edit the objective during the reaction","edit"],
	["Two trips, shared route","again"],
	["Two trips, new personal Move for L","personal"]
];
hint "Open the action menu to choose an observation. Watch L and P through the final change of course.";
