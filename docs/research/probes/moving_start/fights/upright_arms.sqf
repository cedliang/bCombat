// Two arms in every mission, for the upright start of a soldier who stands. Goes in front of fight.sqf (run.py --extra).
// The dev feature is on in every field. In every second one the first hop of a soldier who stands upright may start in the
// upright run, in the others the rule that admits him answers no. Mission by mission the fields change places.
//
// In both arms, in the moment of the request, the plan of an upright start is made once without use, a frame before the
// cover task makes its own and outside its thread. Who would start upright is then known in both arms by the same
// procedure. The request's "what" gets, after a "#" each:
//   arm (1 starts upright) # what the dry run said: "" admitted, "not wanted", else what he would do instead
//   # the run of his first hop: upright, crouched, "" if none # how that hop ended # seconds from the request to its end
// upright_arms.py reads it.
bcombat_dev_body = true;
MS_arm = { params ["_u"]; private _id = _u getVariable "MS_id"; !isNil "_id" && { ((_id select 0) + MS_mission) mod 2 == 1 } };
MS_mission = _this select 0;
MS_dry = false;
MS_mine = [];

MS_wanted = bcombat_fnc_hop_upright_wanted;
bcombat_fnc_hop_upright_wanted = { (MS_dry || { _this call MS_arm }) && { _this call MS_wanted } };
MS_ask = {
	params ["_u", "_r"];
	private _why = "not wanted";
	if ([_u] call MS_wanted) then {
		MS_dry = true;
		private _plan = [_u, _r get "cover", "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe;
		MS_dry = false;
		_why = switch (true) do {
			case ((_plan get "why") != ""): { _plan get "why" };
			case ("kneel" in _plan && { !("takeover" in _plan) }): { "" };
			case ("takeover" in _plan): { "takeover" };
			case ("request" in _plan && { count (_plan get "path") > 1 }): { "crouched, corner" };
			default { "crouched, the ground past the spot" };
		};
	};
	{ _r set _x; } forEach [["dryWhy", _why], ["why", _r get "what"]];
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
		private _hop = _u getVariable "bcombat_hop";
		if (!isNil "_hop" && { !("hop" in _r) } && { !("end" in _r) }) then { _r set ["hop", _hop]; };
		_hop = _r getOrDefault ["hop", createHashMap];
		private _result = _hop getOrDefault ["result", ""];
		if (_result != "" && { !("hopT" in _r) }) then { _r set ["hopT", time - (_r get "t")]; };
		private _run = if (count _hop == 0) then { "" } else { ["crouched", "upright"] select ("perc" in toLowerANSI (((_hop get "legMoves") select 0))) };
		_r set ["what", [_r get "why", parseNumber ([_u] call MS_arm), _r get "dryWhy", _run, _result, (_r getOrDefault ["hopT", -1]) toFixed 3] joinString "#"];
	} forEach MS_mine;
	MS_mine = MS_mine select { !("end" in _x) || { "hop" in _x && { !("hopT" in _x) } } };
}];
