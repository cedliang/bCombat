// Two arms in every mission, for the moving start as built. Goes in front of fight.sqf (run.py --extra). The dev feature
// is on in every field. In every second one the hop may take a moving soldier over, in the others the rule that admits
// him answers no. Mission by mission the fields change places.
//
// In both arms, in the moment of the request, the plan and the check of the ground a takeover needs are made once without
// use. That is a frame before the cover task makes them, and outside its thread, which it would hold up. Whom the takeover
// would reach is then known in both arms by the same procedure. The request's "what" gets, after a "#" each:
//   arm (1 takes over) # what the dry run said: "" admitted, "not wanted", else its reason # seconds the dry run took
//   # milliseconds of the ground check, dry # milliseconds of the real one, -1 if none # how far the takeover came
//   (stop, slide, turn, run) # how the hop ended # most metres off the checked ground # most metres a step was too long
//   # seconds from the request to the end of the hop, -1 if none
// arms.py reads it.
bcombat_dev_body = true;
MS_arm = { params ["_u"]; private _id = _u getVariable "MS_id"; !isNil "_id" && { ((_id select 0) + MS_mission) mod 2 == 1 } };
MS_mission = _this select 0;
MS_dry = false;
MS_mine = [];
call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";

MS_wanted = bcombat_fnc_hop_takeover_wanted;
bcombat_fnc_hop_takeover_wanted = { (MS_dry || { _this call MS_arm }) && { _this call MS_wanted } };
MS_ground = bcombat_fnc_hop_stop_ground;
bcombat_fnc_hop_stop_ground = {
	private _t = diag_tickTime;
	private _answer = _this call MS_ground;
	private _ms = (diag_tickTime - _t) * 1000;
	private _r = if (isNil "MS_record") then { createHashMap } else { (_this select 0) call MS_record };
	if ("dryWhy" in _r) then { _r set ["realMs", _ms]; };
	_answer
};
MS_ask = {
	params ["_u", "_r"];
	private _why = "not wanted";
	private _ms = -1;
	private _spot = AGLToASL (_r get "cover");
	private _t = diag_tickTime;
	if ([_u, _spot] call MS_wanted) then {
		MS_dry = true;
		private _plan = [_u, ASLToAGL _spot, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe;
		MS_dry = false;
		_why = _plan get "why";
		if ("takeover" in _plan) then {
			private _t = diag_tickTime;
			_why = ([_u, (_plan get "path") select 0, (_plan get "stance") == "Up", _plan get "boxes"] call MS_ground) select 0;
			_ms = (diag_tickTime - _t) * 1000;
		} else {
			_why = "way: " + _why;
		};
	};
	{ _r set _x; } forEach [["dryWhy", _why], ["dryT", diag_tickTime - _t], ["dryMs", _ms], ["why", _r get "what"]];
	MS_mine pushBack _r;
};
MS_said = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_u", "_activity", "_phase"];
	private _args = _this;
	isNil {
		if (_activity == "cover" && { _phase == "requested" }) then {
			// fight.sqf has opened the record just before.
			private _r = _u call MS_record;
			if (count _r > 0 && { !("dryWhy" in _r) }) then { [_u, _r] call MS_ask; };
		};
	};
	_args call MS_said
};

// A record is closed when he holds or asks again. His hop is followed to its own end.
addMissionEventHandler ["EachFrame", {
	{
		private _r = _x;
		private _u = _r get "u";
		[_u, _r] call BCT_msSample;
		private _hop = _r getOrDefault ["hop", createHashMap];
		private _result = _hop getOrDefault ["result", ""];
		if (_result != "" && { !("hopT" in _r) }) then { _r set ["hopT", time - (_r get "t")]; };
		_r set ["what", [_r get "why", parseNumber ([_u] call MS_arm), _r get "dryWhy", (_r get "dryT") toFixed 3, (_r get "dryMs") toFixed 2,
			(_r getOrDefault ["realMs", -1]) toFixed 2, _hop getOrDefault ["takeover", ""], _result,
			(_r getOrDefault ["off", 0]) toFixed 3, (_r getOrDefault ["jump", 0]) toFixed 3, (_r getOrDefault ["hopT", -1]) toFixed 3] joinString "#"];
	} forEach MS_mine;
	MS_mine = MS_mine select { !("end" in _x) || { "hop" in _x && { !("hopT" in _x) } } };
}];
