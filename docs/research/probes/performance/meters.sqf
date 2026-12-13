// Private mission wrappers. First four are disjoint inside this workload.
// Diagnostic children in the deep arm overlap their parents.
BCP_saved = [];
BCP_bind = {
	params ["_suffix", ["_observe", ""], ["_nullable", false], ["_prefix", ""]];
	private _idx = count BCP_saved;
	private _name = "bcombat_fnc_" + _suffix;
	private _original = missionNamespace getVariable _name;
	BCP_saved pushBack [_name, _original];
	missionNamespace setVariable [format ["BCP_saved_%1", _idx], _original];
	private _clock = BCP_meter in ["split", "deep"];
	private _enter = ["", "private _bcpTime = diag_tickTime;"] select _clock;
	private _leave = ["", format [
		"private _bcpElapsed = diag_tickTime - _bcpTime; BCP_cost set [%1, (BCP_cost select %1) + _bcpElapsed];", _idx
	]] select _clock;
	private _guard = ["", "if (isNil '_bcpValue') exitWith { nil };"] select _nullable;
	missionNamespace setVariable [_name, compile format ["
		if (!BCP_recording) exitWith { _this call BCP_saved_%1 };
		%2
		%3
		private _bcpValue = _this call BCP_saved_%1;
		%4
		BCP_n set [%1, 1 + (BCP_n select %1)];
		%5
		%6
		_bcpValue
	", _idx, _prefix, _enter, _leave, _observe, _guard]];
};

BCP_install = {
	if !(BCP_meter in ["counts", "split", "deep"]) exitWith {};
	["cover_situation", "
		if ((_bcpValue get 'anchor') select 0) then { BCP_placed = BCP_placed + 1 };
		if ((_bcpValue get 'search') == 'ready') then { BCP_ready = BCP_ready + 1 };
		if (_bcpValue get 'inMotion') then { BCP_motion = BCP_motion + 1 };
		if (_bcpValue get 'explicit') then { BCP_explicit = BCP_explicit + 1 };
	"] call BCP_bind;
	["cover_held"] call BCP_bind;
	["cover_pool", "BCP_finalists = BCP_finalists + count (_bcpValue select 4);"] call BCP_bind;
	["cover_evaluate", "
		if ((_this select 2) == 'fight') then { BCP_fight = BCP_fight + 1 };
		BCP_priced = BCP_priced + (_bcpValue select 0);
		BCP_checked = BCP_checked + (_bcpValue select 1);
	"] call BCP_bind;
	if (BCP_meter == "deep") then {
		["cover_eval_outdoor", "", true] call BCP_bind;
		["cover_find_defilade", "", true] call BCP_bind;
		["cover_path_term", "", false, "private _bcpRoute = true;"] call BCP_bind;
		["cover_spot_engage_stance", "", false, "private _bcpStance = true;"] call BCP_bind;
		["is_hard_occluded", "
			if (!isNil '_bcpRoute') then { BCP_rays = BCP_rays + 1 };
			if (!isNil '_bcpStance') then { BCP_poses = BCP_poses + 1 };
		"] call BCP_bind;
		{ [_x] call BCP_bind } forEach [
			"cover_anchor", "cover_plan", "can_move_to_cover", "close_cover_probe",
			"cover_pos_clear", "cover_destination_protected", "cover_score", "cover_is_occupied"
		];
	};
};

BCP_remove = {
	{
		missionNamespace setVariable [_x select 0, _x select 1];
		missionNamespace setVariable [format ["BCP_saved_%1", _forEachIndex], nil];
	} forEach BCP_saved;
};
