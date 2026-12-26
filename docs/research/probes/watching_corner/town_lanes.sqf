// Is there a lane to watch past the end of the cover, towards an enemy he or his squad remembers? Counted in the Altis fights of
// ../town_corners, whose observer (observe.sqf) stands before this file. Nothing here gives an order or writes state of the mod.
WL_log = { diag_log text ("[WL] " + str _this); };
WL_rows = [];
WL_cache = createHashMap;
WL_ms = 0;
WL_peak = 0;
WL_asked = 0;
WL_own = [];
WL_squad = [];
WL_eye = 1.05;
WL_open = 20;

// What a kneeling man at _foot sees to 20 m on a bearing, over the ground as it runs.
WL_clear = {
	params ["_eye", "_bearing", "_unit"];
	private _to = _eye getPos [WL_open, _bearing];
	_to set [2, (getTerrainHeightASL _to) + WL_eye];
	([_eye, _to, _unit] call bcombat_fnc_corner_ray) isEqualTo []
};

// The lanes past the ends of cover within the routine's reach of _foot. _point is the remembered place, or for an old sighting one
// 60 m off on its bearing. Answers [fight, screen, open], each [] or [bearing, side, degrees off the cue, edge x, edge y, metres],
// the screen with the metres from it to the place as well.
WL_find = {
	params ["_unit", "_foot", "_point", "_fresh"];
	private _cue = _foot getDir _point;
	private _right = [cos _cue, -(sin _cue), 0];
	private _fight = [];
	private _screen = [];
	private _lane = [];
	{
		private _why = _x get "why";
		if !(_why in ["", "no line past the edge"]) then { continue };
		if ((_x getOrDefault ["reach", 99]) > bcombat_corner_catchment) then { continue };
		private _name = _x get "side";
		private _side = [-1, 1] select (_name == "R");
		private _anchor = _x get "anchor";
		(bcombat_corner_spots get _name) params ["_inside", "_past"];
		private _out = _anchor vectorAdd (_right vectorMultiply (_side * (_inside + _past)));
		_out set [2, getTerrainHeightASL _out];
		private _tell = { [round _this, _name, 0, (_anchor select 0) toFixed 1, (_anchor select 1) toFixed 1] };
		if (_fresh && { _why == "" }) then { if (_fight isEqualTo []) then { _fight = (_cue call _tell) + [0]; }; continue };
		if ([_anchor, _out, _unit] call bcombat_fnc_corner_shut) then { continue };
		private _aside = (_right vectorMultiply bcombat_corner_eye_right) vectorAdd [0, 0, WL_eye];
		private _eyeOut = _out vectorAdd _aside;
		private _eyeIn = _anchor vectorAdd _aside;
		if (_fresh && { _screen isEqualTo [] }) then {
			private _hit = [_eyeOut, _point, _unit] call bcombat_fnc_corner_ray;
			if (_hit isNotEqualTo []) then { _screen = (_cue call _tell) + [round (_hit select 2), round ((_eyeOut distance _point) - (_hit select 2))]; };
		};
		if (_lane isEqualTo []) then {
			{
				private _bearing = _cue + _side * _x;
				if ([_eyeOut, _bearing, _unit] call WL_clear && { !([_eyeIn, _bearing, _unit] call WL_clear) }) exitWith {
					_lane = (((_bearing + 360) mod 360) call _tell) + [0];
					_lane set [2, _x];
				};
			} forEach [0, 5, -5, 10, -10, 15, -15, 20, -20, 25, -25, 30, -30];
		};
	} forEach ([_unit, _foot, _point, 0.3] call bcombat_fnc_corner_find);
	[_fight, _screen, _lane]
};

// For each age of sighting the latest enemy that gives something.
WL_ask = {
	params ["_man"];
	private _foot = getPosASL _man;
	private _known = [_man] call bcombat_fnc_memory_known;
	private _answers = [[], [], []];
	{
		_x params ["", "_age", "_bearing", "_place"];
		private _fresh = _place isNotEqualTo [];
		private _bin = [[2, 1] select (_age < 60), 0] select (_age < 30);
		private _point = if (_fresh) then { +_place } else { private _p = _foot getPos [60, _bearing]; _p set [2, (_foot select 2) + 1.2]; _p };
		if (_fresh && { (_point select 2) - (getTerrainHeightASL _point) < 0.5 }) then { _point set [2, (_point select 2) + 1.2]; };
		private _key = str [round ((_foot select 0) * 4), round ((_foot select 1) * 4), round (_bearing / 3), if (_fresh) then { [round ((_place select 0) / 2), round ((_place select 1) / 2)] } else { 0 }];
		private _found = WL_cache get _key;
		if (isNil "_found") then {
			_found = [_man, _foot, _point, _fresh] call WL_find;
			WL_cache set [_key, _found];
			WL_asked = WL_asked + 1;
		};
		private _rank = _forEachIndex;
		{
			if (_x isEqualTo []) then { continue };
			private _kind = _forEachIndex;
			if (((_answers select _bin) findIf { (_x select 0) == _kind }) >= 0) then { continue };
			(_answers select _bin) pushBack ([_kind, round _age, _rank] + _x);
		} forEach _found;
	} forEach _known;
	[_known apply { round (_x select 1) }, _answers]
};

WL_sampleNow = {
	params ["_sec", "_sq"];
	private _start = diag_tickTime;
	private _members = TC_men select [8 * _sq, 8];
	{
		private _man = _x;
		private _who = _man getVariable "BTF_uid";
		{
			if ((_x select 3) == _man) then { WL_own set [_who, (WL_own select _who) max (_x select 2)]; };
			WL_squad set [_sq, (WL_squad select _sq) max (_x select 2)];
		} forEach ((_man getVariable ["bcombat_memory", []]) + ((group _man) getVariable ["bcombat_memory", []]));
	} forEach _members;
	{
		_x params ["", "", "_who", "_sight", "_incoming", "_moving", "_screen", "_id", "_state", "_why", "_edge"];
		private _contact = _sight || _incoming;
		if (_id > 0) then {
			["held", _sec, _who, _id, (time - (WL_own select _who)) toFixed 1, (time - (WL_squad select _sq)) toFixed 1, (time - (TC_seen select _sq)) toFixed 1, time toFixed 2, _contact] call WL_log;
		};
		if (!_contact) then { continue };
		private _class = "";
		if (_id > 0) then {
			if (_state == "ask" && { _why == "no line past the edge" }) then { _class = ["line, no end", "line, screened"] select (_edge == 1); };
			if (_state == "ask" && { _why == "no threat placed" }) then { _class = "none placed"; };
		} else {
			if (!_moving && { _screen == 1 }) then { _class = "close cover"; };
		};
		if (_class == "") then { continue };
		private _man = TC_men select _who;
		([_man] call WL_ask) params ["_ages", "_answers"];
		private _at = getPosASL _man;
		["lane", _sec, _who, _class, (_at select 0) toFixed 1, (_at select 1) toFixed 1, _ages, _answers] call WL_log;
	} forEach WL_rows;
	private _ms = (diag_tickTime - _start) * 1000;
	WL_ms = WL_ms + _ms;
	WL_peak = WL_peak max _ms;
};

WL_townLog = TC_log;
TC_log = {
	if ((_this select 0) == "second") then { WL_rows pushBack _this; };
	_this call WL_townLog;
};
WL_townBatch = TC_batch;
TC_batch = {
	WL_rows = [];
	_this call WL_townBatch;
	_this call WL_sampleNow;
};
WL_townStart = TC_start;
TC_start = {
	WL_own = (_this select 0) apply { -999 };
	WL_squad = [-999, -999, -999, -999, -999, -999];
	_this call WL_townStart;
	[bcombat_dev_body, "the memory is off"] call BCT_assertTrue;
};
WL_townStop = TC_stop;
TC_stop = {
	["done", WL_asked, WL_ms toFixed 0, WL_peak toFixed 1, selectMax WL_squad > 0] call WL_log;
	call WL_townStop;
};
