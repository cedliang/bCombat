// Direct movement should continue a native run, hold a useful facing through a short shift,
// correct small errors before the first stride and blend around a corner without stopping.
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _run = compile preprocessFileLineNumbers "tests\hop_motion_helpers.sqf";
private _cases = [
	[0, 11.5], [1.3, 11.5], [-45, 11.5], [45, 11.5],
	[-90, 5.5], [90, 5.5], [-135, 5.5], [135, 5.5], [180, 5.5],
	[90, 11.5], [-179, 10.5], [0, 8, false, 2], [0, 8, false, 1.5], [0, 8, false, -2],
	// 75 degrees: too far round to blend, and not far enough for a hop to take him over (test_moving_start).
	[0, 7.8, true], [30, 7.8, true], [75, 7.8, true, 0, true],
	// Test a settled sprint both with room to blend and too close to the spot.
	// The benchmark also measures native braking on the first accelerating step.
	[0, 7.8, true, 0, false, 5], [0, 2.6, true, 0, true, 5], [25, 3.1, true, 0, true, 5]
];
private _runs = [_cases] call _run;
{
	(_cases select _forEachIndex) params ["_angle", "_length", ["_running", false], ["_wall", 0]];
	private _h = _x get "hop";
	private _desc = format ["hop %1 result=%2 miss=%3 turn=%4 moving=%5 peak=%6 delay=%7 gap=%8 drift=%9 frames=%10",
		_cases select _forEachIndex, _x get "result", _x get "miss", _x get "turn", _x get "inStride", _x get "peak", _x get "delay", _x get "gap", _x get "drift", _x get "turnFrames"];
	[_x get "result", "arrived", _desc] call BCT_assertEqual;
	[_x get "released", "Must restore movement after " + _desc] call BCT_assertTrue;
	if (_x get "task") then {
		[_x get "native", "Use engine travel when short of room to turn or stop on " + _desc] call BCT_assertTrue;
		if (_length < 4) then {
			[(_x get "miss") isEqualType 0 && { (_x get "miss") <= 2 }, "Stay in the arrival area after braking on " + _desc] call BCT_assertTrue;
		};
		continue;
	};
	if ((_x get "result") != "arrived") then { continue; };
	[_x get "moving" && { (_x get "gap") < 0.15 }, "No stop between strides on " + _desc] call BCT_assertTrue;
	[(_x get "miss") < 1, "Must brake at the spot on " + _desc] call BCT_assertTrue;
	if (_wall != 0) then {
		[count (_h get "path"), 2, "Must round the wall on " + _desc] call BCT_assertEqual;
	} else {
		if (!_running && { abs _angle > 45 } && { _length > 6 }) then {
			// A long shift may need to turn. Finish the turn before moving and take the short way round.
			[(_x get "peak") <= 12.01, "Limit the largest turn in one frame on " + _desc] call BCT_assertTrue;
			[(_x get "turn") <= abs _angle - 40 && { (_x get "inStride") < 2 }, "Turn before the stride on " + _desc] call BCT_assertTrue;
			continue;
		};
		// A continuing stride and an exactly aligned run start immediately. Even the
		// 1.6 degree correction on a rear diagonal takes several frames at high FPS.
		if (_running || { abs _angle in [0, 90, 180] }) then {
			[_x get "delay", 0, "Give the stride in the takeover frame on " + _desc] call BCT_assertEqual;
		} else {
			[(_x get "delay") < bcombat_hop_check_interval, "Start within one movement check on " + _desc] call BCT_assertTrue;
		};
		if (!_running) then {
			[(_x get "peak") <= 2 && { (_x get "inStride") <= 2 }, "Keep facing through the stride on " + _desc] call BCT_assertTrue;
		} else {
			if (_angle == 0) then {
				// Arma can spread a small turn over several frames during acceleration.
				// Bound total yaw to one 2 degree change and its correction, and check
				// the actual path even if several small steps were all in one direction.
				[(_x get "peak") <= 2 && { (_x get "turn") <= 4 } && { (_x get "drift") < 0.15 },
					"Continue the forward sprint without weaving on " + _desc] call BCT_assertTrue;
			} else {
				[(_x get "turn") < 36 && { (_x get "drift") < 0.4 }, "Keep a moving turn inside the lane on " + _desc] call BCT_assertTrue;
			};
		};
	};
} forEach _runs;
bcombat_degradation_distance = _savedDetail;
