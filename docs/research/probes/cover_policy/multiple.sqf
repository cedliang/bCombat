// Same terrain for each size and cue order, even with one uncued flank.
		[(getPosATL _u) vectorAdd [8,9,0]] call _wall;
		[(getPosATL _p) vectorAdd [12,0,0]] call _wall;
		[(getPosATL (_team select 2)) vectorAdd [-12,0,0]] call _wall;
		private _actors = switch (_role) do {
			case "threePair"; case "fourPair"; case "sixPair": { [0,1] };
			case "threeLast"; case "fourLast"; case "sixLast": { [2,1,0] };
			default { [0,1,2] };
		};
		{
			[_u,"recipient",[_x,diag_frameNo]] call CR_event;
			[_team select _x,_v] call _pass;
		} forEach _actors;
		_st set ["first",[_u] call bcombat_fnc_cover_target];
