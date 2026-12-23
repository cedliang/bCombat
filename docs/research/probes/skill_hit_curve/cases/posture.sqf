// fire_shots.py --what-if, plain Arma: the rifleman changes posture, or only holds his fire, on a schedule.
// Arms: 1 stays crouched, 2 crouched 6 s then prone 5 s, 3 stays crouched and holds his fire 5 s after every 6 s, 4 crouched
// 6 s then standing 5 s. Each lane starts its schedule at another moment. Without passes the arm is the last number of the
// cell's name, modulo 4. With passes it is the third decimal of their distance, as in 1.502 m, and the stance is a firm order.
FES_postureLane = FE_makeLane;
FE_makeLane = {
	private _lane = _this call FES_postureLane;
	private _name = _lane get "cell";
	private _parts = _name splitString "/";
	private _miss = _parts select 1;
	private _arm = (if (_miss == "none") then { parseNumber ((_parts select 2) select [2]) } else { round (1000 * parseNumber _miss) mod 10 }) mod 4;
	private _s = _lane get "subject";
	private _firm = FE_params param [9, false];
	if (_firm) then { _s setUnitPos "MIDDLE" } else { _s setUnitPosWeak "Middle" };
	_lane set ["firm", _firm];
	_lane set ["arm", _arm];
	_lane set ["phase", random 11];
	_lane set ["now", ""];
	_lane
};
FES_postureFrame = FE_frame;
FE_frame = {
	call FES_postureFrame;
	if (isNil "FE_t0") exitWith {};
	{
		private _arm = _x get "arm";
		if (_arm == 1) then { continue };
		private _s = _x get "subject";
		private _away = ((time - FE_t0) + (_x get "phase")) mod 11 >= 6;
		private _want = [["Middle", "Up"], ["Middle", "Middle"], ["Middle", "Down"], ["YELLOW", "BLUE"]] select _arm select ([0, 1] select _away);
		if (_want != (_x get "now")) then {
			_x set ["now", _want];
			if (_arm == 3) then { (group _s) setCombatMode _want } else { if (_x get "firm") then { _s setUnitPos (toUpper _want) } else { _s setUnitPosWeak _want } };
		};
	} forEach FE_lanes;
};
