// The cells of each panel: [gait, bearing, distance, method, obstacle, [metres ahead, metres towards the cover]].
private _cells = [];
private _grid = {
	params ["_gaits", "_bearings", "_dists", "_ways"];
	if (!MS_mod) then { _ways = ["arma"]; };
	{ private _g = _x; { private _b = _x; { private _d = _x; { _cells pushBack [_g, _b, _d, _x]; } forEach _ways; } forEach _dists; } forEach _bearings; } forEach _gaits;
};
private _all = ["today", "brake", "carry", "upright", "turn"];
// The cells with something in the way, for the methods _ways.
private _blocked = {
	params ["_ways"];
	{
		_x params ["_g", "_man", "_wall", "_shut"];
		{
			_x params ["_b", "_late"];
			{ private _m = _x; { _cells pushBack [_g, _b, 6, _m, _x select 0, _x select 1]; } forEach [["man", _man], ["wall", _wall], ["shut", _shut], ["late", _late]]; } forEach _ways;
		} forEach [[90, [0.8, 3.6]], [135, [-1.5, 2.9]]];
	} forEach [["run", [2.1, 1.6], [2.6, 3.3], [1.9, 3.05]], ["sprint", [2.6, 1.8], [3.0, 3.3], [2.3, 3.05]]];
};
private _corner = {
	params ["_ways"];
	{ private _g = _x; { _x params ["_b", "_spot"]; { _cells pushBack [_g, _b, 6, _x, "corner", _spot]; } forEach _ways; } forEach [[90, [-2.4, 3]], [135, [-3.8, 0.44]]]; } forEach ["run", "sprint"];
};
private _squad = { params ["_ways"]; { private _b = _x; { _cells pushBack ["run", _b, 6, _x, "squad"]; } forEach _ways; } forEach [90, 135, 180]; };
private _past = {
	params ["_ways"];
	{ private _g = _x; { private _b = _x; { private _m = _x; {
		private _far = 6 + (_x select 1);
		_cells pushBack [_g, _b, 6, _m, _x select 0, [_far * cos _b, _far * sin _b]];
	} forEach [["beyond", 1], ["back", 0.6 + MS_wallHalf]]; } forEach _ways; } forEach [90, 135]; } forEach ["run", "sprint"];
};
switch (MS_panel) do {
	case "pilot": { [["run", "sprint"], [90, 180], [6], _all] call _grid; };
	// Something in the ground a turning runner sweeps. "wall" and "man" are there when the cover is named and stand clear of
	// the ground a stop needs. "shut" is a wall end that closes that as well. "late" is a man who appears 0.3 s later on the
	// straight rest of the way, where only the look-ahead of the running hop can see him.
	case "blocked": { [_all] call _blocked; };
	// The end of a wall across the straight line, so that the way to the spot goes round a corner.
	case "corner": { [_all - ["carry"]] call _corner; };
	// The last man of a squad that runs on.
	case "squad": { [_all] call _squad; };
	case "main": {
		private _bearings = [0, 45, 90, 135, 180];
		[["walk", "tactical", "run", "sprint"], _bearings, [3, 6, 10], _all] call _grid;
		// A crouched man keeps his crouched run, so "upright" is not asked of him.
		[["crouch", "stalk"], _bearings, [3, 6, 10], ["today", "brake", "carry", "turn"]] call _grid;
		// On his way down no method takes him over: "turn" shows what the refusal costs.
		[["dive"], _bearings, [3, 6, 10], ["today", "brake", "turn"]] call _grid;
		[["still"], _bearings, [3, 6, 10], ["today", "upright"]] call _grid;
	};
	// The crouched as the fights have them, with their rifles raised.
	case "raised": { [["crouchup", "stalkup"], [0, 45, 90, 135, 180], [3, 6, 10], ["today", "brake", "carry", "turn"]] call _grid; };
	// The crouched with their rifles lowered again, after the check was given their second way to stop.
	case "lowered": { [["crouch", "stalk"], [0, 45, 90, 135, 180], [3, 6, 10], ["today", "turn"]] call _grid; };
	// "clear" in every cell of the fights, and something straight on past the spot: a man at 1 m, or the face of a wall at 0.6 m.
	case "clear": { [["walk", "tactical", "run", "sprint", "crouchup", "stalkup"], [0, 45, 90, 135, 180], [3, 6, 10], ["clear"]] call _grid; };
	case "past": { [["today", "turn", "clear"]] call _past; };
	// The finished method beside the shipped mod in every scene. Run it with MS_back=2.4, so that the cover's own wall leaves
	// the ground past the spot free: its check then has something to admit.
	case "final": {
		private _two = ["today", "clear"];
		[["walk", "tactical", "run", "sprint", "crouchup", "stalkup"], [0, 45, 90, 135, 180], [3, 6, 10], _two] call _grid;
		{ [_two] call _x; } forEach [_blocked, _corner, _squad, _past];
	};
	case "finalclient": { [["run", "sprint"], [90, 135, 180], [3, 6], ["today", "clear"]] call _grid; };
	// The cells that carry the answer, for the soldier on a Headless Client.
	case "client": { [["run", "sprint"], [90, 135, 180], [3, 6], _all] call _grid; };
};
// One cell alone, to replay a line of the results file: MS_only is [gait, bearing, distance, method, obstacle].
if (!isNil "MS_only") then { _cells = _cells select { _x params ["_g", "_b", "_d", "_m", ["_o", ""]]; [_g, _b, _d, _m, _o] isEqualTo MS_only }; };
_cells
