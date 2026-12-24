// How long Arma's own alarm lasts once the opponent is out of sight, and what renews it. Nine identical squads per
// mission, 2 km apart. The case names the factors: stimulus-contact seconds-hide-squad size-behaviour[-reset[-skill]].
//   stimulus  reveal: he steps out 70 m ahead and the leader is told (reveal 4). natural: he steps out, nobody is told.
//             shots: unseen rounds pass the leader from 120 m ahead, one every 1.5 s. heard: unseen single shots from
//             250 m, fired away from the squad. hit: like shots, and the first round strikes a soldier (no harm done).
//   hide      far: alive, moved 6 km away. wall: alive, behind a stone screen 78 m ahead (wall300, wall800: that far
//             ahead). delete. dead.
//   reset     none, or a stimulus 12 s after he hides: round (one near miss), report (one unseen shot from behind the
//             screen), peek (in view again for 1 s), reveal (reveal 4 with no sight), friendly (a squadmate fires).
//   skill     s2 or s9 for squad skill 0.2 or 0.9; 0.5 otherwise.
(_case splitString "-") params ["_stim", "_contact", "_hide", "_n", "_beh", ["_reset", "none"], ["_skillTag", "s5"]];
_contact = parseNumber _contact;
_n = parseNumber _n;
private _skill = (parseNumber (_skillTag select [1])) / 10;
// Seconds watched after the stimulus: 130 unless --param says otherwise.
private _after = [130, parseNumber _param] select (_param != "");
private _recs = [];
for "_i" from 0 to 8 do {
	private _pos = [_i] call CA_cell;
	private _g = [_pos, _n, _beh, _skill] call CA_squad;
	private _s = [[_i] call CA_park] call CA_enemy;
	private _ahead = _pos vectorAdd [0, 70, 0];
	private _hideDist = if (_hide select [0, 4] == "wall" && { count _hide > 4 }) then { parseNumber (_hide select [4]) } else { 78 };
	private _hidePos = _pos vectorAdd [12, _hideDist, 0];
	private _walls = [_hidePos, _pos] call CA_screen;
	private _farPos = _pos vectorAdd [0, 250, 0];
	_walls append ([_farPos, _pos] call CA_screen);
	if (_stim == "hit") then {
		// The struck soldier keeps his health: the probe needs the event, not the wound.
		private _victim = (units _g) select 0;
		_victim allowDamage true;
		_victim addEventHandler ["HandleDamage", { 0 }];
	};
	private _rec = [_g, _s, time] call CA_sample;
	_rec set ["i", _i];
	_rec set ["walls", _walls];
	_recs pushBack _rec;
	[_g, _s, _pos, _ahead, _hidePos, _farPos, _rec, _i, _stim, _contact, _hide, _reset, _after] spawn {
		params ["_g", "_s", "_pos", "_ahead", "_hidePos", "_farPos", "_rec", "_i", "_stim", "_contact", "_hide", "_reset", "_after"];
		sleep 3;
		private _l = leader _g;
		_rec set ["tStim", time - (_rec get "t0")];
		switch (_stim) do {
			case "reveal": { _s setPosATL _ahead; _s setDir 180; _l reveal [_s, 4]; sleep _contact; };
			case "natural": { _s setPosATL _ahead; _s setDir 180; sleep _contact; };
			case "shots";
			case "hit": {
				_s setPosATL _hidePos;
				private _from = (AGLToASL (_pos vectorAdd [-20, 120, 0])) vectorAdd [0, 0, 1.4];
				private _end = time + _contact;
				private _first = true;
				while { time < _end } do {
					[(units _g) select 0, _s, _first && { _stim == "hit" }, _from] call CA_round;
					_first = false;
					sleep 1.5;
				};
			};
			case "heard": {
				_s setPosATL _farPos;
				private _end = time + _contact;
				while { time < _end } do { [_s, _pos] call CA_report; sleep 2; };
			};
		};
		_rec set ["tHide", time - (_rec get "t0")];
		_rec set ["kaHide", _l knowsAbout _s];
		// He is out of sight either way now: unseen shooters stay where they are, the rest go.
		if (_stim in ["reveal", "natural"]) then { [_s, [_hide, "wall"] select (_hide select [0, 4] == "wall"), _i, _hidePos] call CA_hide; };
		// How the leader's knowledge of him fades: every 10 s after he hides.
		[_rec, _l, _s, _after] spawn {
			params ["_rec", "_l", "_s", "_after"];
			private _track = [];
			_rec set ["kaTrack", _track];
			private _step = (_after / 12) max 10;
			for "_k" from 1 to 12 do {
				sleep _step;
				if (isNull _s || { !alive _l }) exitWith {};
				private _tk = _l targetKnowledge _s;
				_track pushBack [(_l knowsAbout _s) toFixed 2, round (time - (_tk select 3)) min 999];
			};
		};
		if (_reset != "none") then {
			sleep 12;
			_rec set ["tReset", time - (_rec get "t0")];
			switch (_reset) do {
				case "round": { [(units _g) select 0, _s, false, (AGLToASL (_pos vectorAdd [-20, 120, 0])) vectorAdd [0, 0, 1.4]] call CA_round; };
				case "report": { [_s, _pos] call CA_report; };
				case "peek": { private _was = getPosATL _s; _s setPosATL _ahead; sleep 1; _s setPosATL _was; };
				case "reveal": { (leader _g) reveal [_s, 4]; };
				case "friendly": {
					private _f = (units _g) select ((count units _g) - 1);
					_f forceWeaponFire [primaryWeapon _f, "Single"];
				};
			};
		};
	};
};
sleep (3 + _contact + _after);
{
	_x set ["stop", true];
	private _g = _x get "g";
	private _s = _x get "s";
	private _l = leader _g;
	private _hideT = _x getOrDefault ["tHide", -1];
	private _last = (_x getOrDefault ["tReset", _hideT]) max _hideT;
	private _ups = _x get "up";
	private _downs = _x get "down";
	private _down = _downs select { _x > _last };
	private _tk = if (isNull _s) then { [] } else { _l targetKnowledge _s };
	diag_log text format ["[LOG] %1 %2 %3", _case, _x get "i", _x get "log"];
	[["arm", _case], ["i", _x get "i"], ["stim", _stim], ["contact", _contact], ["hide", _hide], ["n", _n], ["beh", _beh], ["reset", _reset], ["skill", _skill],
		["tStim", (_x getOrDefault ["tStim", -1]) call CA_r], ["tHide", _hideT call CA_r], ["tReset", (_x getOrDefault ["tReset", -1]) call CA_r],
		["firstUp", (_ups param [0, -1]) call CA_r], ["ups", count _ups], ["downs", count _downs],
		["lapse", if (_down isEqualTo []) then { -1 } else { ((_down select 0) - _last) call CA_r }],
		["lapseHide", if ((_downs select { _x > _hideT }) isEqualTo []) then { -1 } else { (((_downs select { _x > _hideT }) select 0) - _hideT) call CA_r }],
		["kaHide", (_x getOrDefault ["kaHide", -1]) call CA_r], ["kaEnd", if (isNull _s) then { -1 } else { (_l knowsAbout _s) call CA_r }],
		["fired", if (isNull _s) then { -1 } else { _s getVariable ["CA_fired", 0] }], ["seenAgo", if (_tk isEqualTo []) then { -1 } else { (time - (_tk select 2)) call CA_r }],
		["kaTrack", str (_x getOrDefault ["kaTrack", []])], ["endState", str (_x get "last")], ["upsAt", str (_ups apply { _x call CA_r })], ["downsAt", str (_downs apply { _x call CA_r })]] call MX_row;
} forEach _recs;
{ [units (_x get "g") + [_x get "s"] + (_x get "walls")] call BCT_cleanup } forEach _recs;
true
