// The menu, the camera and the drawing of the mission to watch. What the soldiers do is in scene.sqf, tool.sqf and corner.sqf.
if (!hasInterface) exitWith {};
waitUntil { sleep 0.1; time > 0 && { !isNull player } };
player allowDamage false;
player setCaptive true;
SCW_folder = "";
call compile preprocessFileLineNumbers "scene.sqf";

SCW_cam = objNull;
SCW_view = "beside";
SCW_views = ["beside", "behind", "enemy", "above", "walk"];
SCW_start = {
	params ["_code", ["_args", []]];
	[_code, _args] spawn { params ["_code", "_args"]; _args call _code; };
	if (isNull SCW_cam && { SCW_view != "walk" }) then {
		SCW_cam = "camera" camCreate (SCW_origin vectorAdd [4, -4, 2]);
		SCW_cam cameraEffect ["INTERNAL", "BACK"];
		showCinemaBorder false;
		// Without this the action menu and the drawing are gone while the camera is up.
		cameraEffectEnableHUD true;
	};
};
SCW_camOff = {
	if (isNull SCW_cam) exitWith {};
	SCW_cam cameraEffect ["TERMINATE", "BACK"];
	camDestroy SCW_cam;
	SCW_cam = objNull;
};

// The camera stands still beside the place, so that what moves in the picture is the soldier.
SCW_camera = {
	if (isNull SCW_cam || { isNull SCW_soldier }) exitWith {};
	private _at = if (SCW_marks isEqualTo []) then { getPosASL SCW_soldier } else { (SCW_marks select 0) select 1 };
	if (count SCW_marks == 1) then { _at = getPosASL SCW_soldier; };
	private _dir = if (isNull SCW_enemy) then { 0 } else { _at getDir (getPosASL SCW_enemy) };
	private _side = SCW_options get "side";
	if (count SCW_offer > 0) then { _side = SCW_offer get "side"; };
	private _fwd = [sin _dir, cos _dir, 0];
	private _right = [cos _dir, -(sin _dir), 0];
	private _fov = 0.7;
	private _look = _at vectorAdd [0, 0, 0.9];
	private _from = switch (SCW_view) do {
		case "behind": { _at vectorAdd (_fwd vectorMultiply -3.5) vectorAdd (_right vectorMultiply (0.8 * _side)) vectorAdd [0, 0, 1.9] };
		case "enemy": { if (isNull SCW_enemy) then { _at vectorAdd (_fwd vectorMultiply 5) vectorAdd [0, 0, 1.4] } else { _fov = 0.07; eyePos SCW_enemy } };
		case "above": { _at vectorAdd (_fwd vectorMultiply -0.5) vectorAdd [0, 0, 6] };
		default { _at vectorAdd (_right vectorMultiply (4 * _side)) vectorAdd (_fwd vectorMultiply -1.8) vectorAdd [0, 0, 1.3] };
	};
	SCW_cam setPosASL _from;
	SCW_cam camSetTarget (ASLToAGL _look);
	SCW_cam camSetFov _fov;
	SCW_cam camCommit 0;
};

SCW_hintAt = 0;
addMissionEventHandler ["Draw3D", {
	call SCW_camera;
	{
		_x params ["_text", "_pos", "_colour"];
		private _foot = ASLToAGL _pos;
		{ drawLine3D [_foot vectorAdd (_x select 0), _foot vectorAdd (_x select 1), _colour]; } forEach [[[-0.15, 0, 0.02], [0.15, 0, 0.02]], [[0, -0.15, 0.02], [0, 0.15, 0.02]], [[0, 0, 0], [0, 0, 0.6]]];
		if (_text != "") then { drawIcon3D ["", _colour, _foot vectorAdd [0, 0, 0.7], 0, 0, 0, _text, 2, 0.03, "RobotoCondensed"]; };
	} forEach SCW_marks;
	if (!isNull SCW_soldier) then {
		drawIcon3D ["", [1, 1, 1, 1], (getPosATLVisual SCW_soldier) vectorAdd [0, 0, 2.1], 0, 0, 0, SCW_status, 2, 0.035, "RobotoCondensed"];
	};
	if (diag_tickTime - SCW_hintAt > 0.2) then {
		SCW_hintAt = diag_tickTime;
		private _order = if (isNull SCW_soldier) then { "-" } else { [currentCommand SCW_soldier, "none"] select (currentCommand SCW_soldier == "") };
		private _gap = if (isNull SCW_soldier) then { 0 } else { (SCW_soldier getVariable ["SCT_gap", [0, 0]]) select 0 };
		hintSilent parseText format ["<t align='left' size='0.9'>stance %1, open on his %2<br/>turns by %3, stops %4<br/>enemy %5, combat mode %6<br/>fights: %7<br/><br/>%8<br/><br/>his order: %9<br/>rounds %10, hits %11, hits taken %12<br/>Arma moves him every %13 s</t>",
			SCW_options get "stance", ["left", "right"] select ((SCW_options get "side") > 0), SCW_options get "method", SCW_options get "stopBy", SCW_options get "enemy", SCW_options get "mode", SCW_options get "who",
			SCW_result, _order, SCW_rounds, SCW_hits, SCW_taken, [_gap toFixed 3, "?"] select (_gap == 0)];
	};
}];

// The menu. An option that is changed takes hold at once: what was shown last begins again.
SCW_choices = [
	["stance", ["kneel", "stand"], ["he kneels", "he stands"], "Stance"],
	["side", [1, -1], ["on his right", "on his left"], "Open side"],
	["method", ["auto", "lean", "step"], ["as the routine picks", "lean", "step out"], "Turns by"],
	["stopBy", ["move", "switch"], ["played (one jump more)", "switched (at once, the pose snaps)"], "A step stops"],
	["enemy", ["quiet", "firing"], ["does nothing", "fires back (nobody can be hurt)"], "Enemy"],
	["mode", ["YELLOW", "RED"], ["YELLOW", "RED"], "Combat mode"],
	["who", ["routine", "mod", "bcombat", "arma"], ["the prototype", "bCombat's corner routine", "bCombat without it", "Arma alone"], "Who fights there"]
];
SCW_label = { params ["_choice"]; _choice params ["_key", "_values", "_words", "_title"]; format ["   %1: %2", _title, _words select (_values find (SCW_options get _key))] };
{ _x params ["_title", "_what", "_arg"]; player addAction [_title, { (_this select 3) params ["_code", "_args"]; [missionNamespace getVariable _code, _args] call SCW_start; }, [_what, [_arg]], 20 - 0.1 * _forEachIndex, false, false]; } forEach [
	["<t color='#9fd3ff'>Step: kneeling</t>", "SCW_steps", "kneel"], ["<t color='#9fd3ff'>Step: standing</t>", "SCW_steps", "stand"], ["<t color='#9fd3ff'>Step: prone</t>", "SCW_steps", "prone"],
	["<t color='#b6f0b0'>Seating: onto the anchor from eight sides</t>", "SCW_seating", ""],
	["<t color='#ffd98a'>Corner of a house, enemy along the far face</t>", "SCW_fight", "corner"], ["<t color='#ffd98a'>End of a free wall</t>", "SCW_fight", "wall"],
	["<t color='#ffd98a'>The corner with a crate in the way</t>", "SCW_fight", "crate"], ["<t color='#ffd98a'>The crate's far corner, enemy on the other side</t>", "SCW_fight", "crateE"],
	["<t color='#ffd98a'>A jog in the wall</t>", "SCW_fight", "jog"], ["<t color='#ffd98a'>A garage</t>", "SCW_fight", "house"]
];
player addAction ["Again", { [SCW_again] call SCW_start; }, nil, 18, false, false, "", "(SCW_last select 0) != """""];
player addAction ["Tell him to stop now", { [SCW_stopNow] call SCW_start; }, nil, 17.9, false, false, "", "!isNull SCW_soldier"];
{
	private _id = player addAction [[_x] call SCW_label, {
		params ["", "", "_id", "_choice"];
		_choice params ["_key", "_values"];
		SCW_options set [_key, _values select (((_values find (SCW_options get _key)) + 1) mod (count _values))];
		player setUserActionText [_id, [_choice] call SCW_label];
		if ((SCW_last select 0) != "") then { [SCW_again] call SCW_start; };
	}, _x, 15 - 0.1 * _forEachIndex, false, false];
} forEach SCW_choices;
SCW_nextView = {
	SCW_view = SCW_views select (((SCW_views find SCW_view) + 1) mod (count SCW_views));
	if (SCW_view == "walk") then { call SCW_camOff; } else {
		if (isNull SCW_cam) then { SCW_cam = "camera" camCreate (SCW_origin vectorAdd [4, -4, 2]); SCW_cam cameraEffect ["INTERNAL", "BACK"]; showCinemaBorder false; cameraEffectEnableHUD true; };
	};
};
player addAction ["   Camera: beside, behind, the enemy's eye, above, walk", { call SCW_nextView; }, nil, 10, false, false];
player addAction ["   Speed: normal or a quarter", { setAccTime ([1, 0.25] select (accTime > 0.5)); }, nil, 9.9, false, false];
player addAction ["   Clear the place", { call SCW_clear; call SCW_camOff; }, nil, 9.8, false, false];

// The same by keys, whatever the camera does to the menu: Page Up the next camera, Page Down again, End the word to stop, Home back to
// walking.
[] spawn {
	waitUntil { sleep 0.1; !isNull (findDisplay 46) };
	(findDisplay 46) displayAddEventHandler ["KeyDown", {
		params ["", "_key"];
		switch (_key) do {
			case 0xC9: { call SCW_nextView; true };
			case 0xD1: { if ((SCW_last select 0) != "") then { [SCW_again] call SCW_start; }; true };
			case 0xCF: { if (!isNull SCW_soldier) then { [SCW_stopNow] call SCW_start; }; true };
			case 0xC7: { SCW_view = "walk"; call SCW_camOff; true };
			default { false };
		}
	}];
};

SCW_result = "Open the action menu (mouse wheel) and choose a scene.<br/>Keys: Page Up next camera, Page Down again, End stop, Home walk.";
