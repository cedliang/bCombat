// Which way of turning a running soldier keeps him smooth on screen? Each arm runs a steady circle on the same run
// animation, with the features off that a hop switches off. Every frame the simulated and the drawn position and heading
// are written down, on the machine that owns him and on the client (turns.py reads them).
//   straight     no turn at all
//   setdir       setDir on every frame, as hops did
//   setdirsim    setDir only on a frame in which his own simulation moved on
//   setdir10     setDir ten times a second
//   vecdir       setVectorDir on every frame
//   vecdirsim    setVectorDir only on a frame in which his own simulation moved on
//   vecdir10     setVectorDir ten times a second
//   vecdirup     setVectorDirAndUp on every frame
//   vecdirclock  the same, told by his animation clock (getUnitMovesInfo) instead of his position
//   standdir     setDir on every frame while he stands
//   standvec     setVectorDir on every frame while he stands
//   standclock   setVectorDir by the animation clock while he stands
//   transform    setVelocityTransformation on every frame, place and velocity as they are
//   transformgo  the same, and it also carries him on
//   formdir      setFormDir
//   watch        doWatch a point that way
//   watchfree    the same with TARGET and AUTOTARGET left on
//   lookat       lookAt a point that way
//   glance       glanceAt a point that way
// Scene "near" puts the client beside them, "far" 3 km away.
private _arms = ["straight", "setdir", "setdirsim", "setdir10", "vecdir", "vecdirsim", "vecdirclock", "vecdir10", "vecdirup", "standdir", "standvec", "standclock", "transform", "transformgo", "formdir", "watch", "watchfree", "lookat", "glance"];
if (_param != "") then { _arms = _param splitString "," };
private _rate = 90;
private _centre = [3000, 3000, 0];
HC1 setPosATL (_centre vectorAdd ([[0, -15, 0], [0, 3000, 0]] select ("far" in _case)));
private _units = [];
{
	private _start = _centre vectorAdd [((_forEachIndex mod 5) - 2) * 14, floor (_forEachIndex / 5) * 14, 0];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir 0;
	_u allowDamage false;
	(group _u) setBehaviour "COMBAT";
	_u setVariable ["MX_arm", _x, true];
	_units pushBack _u;
} forEach _arms;
sleep 4;
MX_record = {
	params ["_units", "_window"];
	MX_frames = _units apply { [] };
	private _t0 = diag_tickTime;
	private _pfh = [{
		params ["_args"];
		_args params ["_units", "_t0"];
		{
			private _p = getPosWorld _x;
			private _v = getPosWorldVisual _x;
			(MX_frames select _forEachIndex) pushBack [((diag_tickTime - _t0) * 1000) toFixed 1, (_p select 0) - 3000, (_p select 1) - 3000,
				(_v select 0) - 3000, (_v select 1) - 3000, getDir _x, getDirVisual _x];
		} forEach _units;
	}, 0, [_units, _t0]] call CBA_fnc_addPerFrameHandler;
	sleep _window;
	[_pfh] call CBA_fnc_removePerFrameHandler;
	{
		private _arm = _x getVariable ["MX_arm", "?"];
		private _rows = MX_frames select _forEachIndex;
		for "_i" from 0 to count _rows - 1 step 14 do {
			diag_log text format ["[TURN] %1 %2 %3 #", _arm, ["client", "owner"] select local _x, (_rows select [_i, 14]) apply { (_x apply { if (_x isEqualType "") then { _x } else { _x toFixed 3 } }) joinString "," } joinString " "];
		};
	} forEach _units;
};
isNil {
	{
		private _u = _x;
		private _arm = _u getVariable "MX_arm";
		_u disableAI "MOVE";
		if (_arm != "watchfree") then { { _u disableAI _x } forEach ["TARGET", "AUTOTARGET"] };
		_u setUnitPosWeak "Up";
		_u forceSpeed 20;
		if !("stand" in _arm) then { _u playMoveNow "AmovPercMrunSrasWrflDf"; _u playMove "AmovPercMrunSrasWrflDf" };
		_u addEventHandler ["AnimDone", { params ["_u", "_anim"]; if (_anim == "AmovPercMrunSrasWrflDf") then { _u playMove "AmovPercMrunSrasWrflDf" } }];
		[{
			params ["_args", "_handle"];
			_args params ["_u", "_arm", "_t0", "_last", "_was", "_turnAt", "_rate"];
			if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _t = time - _t0;
			private _dt = time - _last;
			_args set [3, time];
			if (_t < 3 || { _arm == "straight" }) exitWith { _args set [5, time] };
			private _want = _rate * (_t - 3);
			private _p = getPosWorld _u;
			private _moved = _p isNotEqualTo _was;
			_args set [4, _p];
			private _clock = getUnitMovesInfo _u;
			private _ticked = _clock isNotEqualTo (_u getVariable ["MX_clock", []]);
			_u setVariable ["MX_clock", _clock];
			private _ticks = _u getVariable ["MX_ticks", [0, 0, 0, 0]];
			_u setVariable ["MX_ticks", [(_ticks select 0) + 1, (_ticks select 1) + parseNumber _ticked, (_ticks select 2) + parseNumber _moved, (_ticks select 3) + parseNumber (_ticked && _moved)]];
			private _dir = [sin _want, cos _want, 0];
			private _new = time >= _turnAt + 0.1;
			switch (_arm) do {
				case "setdir": { _u setDir _want };
				case "setdirsim": { if (_moved) then { _u setDir _want } };
				case "setdir10": { if (_new) then { _args set [5, time]; _u setDir _want } };
				case "vecdir": { _u setVectorDir _dir };
				case "vecdirsim": { if (_moved) then { _u setVectorDir _dir } };
				case "vecdirclock"; case "standclock": { if (_ticked) then { _u setVectorDir _dir } };
				case "standdir": { _u setDir _want };
				case "standvec": { _u setVectorDir _dir };
				case "vecdir10": { if (_new) then { _args set [5, time]; _u setVectorDir _dir } };
				case "vecdirup": { _u setVectorDirAndUp [_dir, [0, 0, 1]] };
				case "transform": {
					private _at = getPosASL _u;
					_u setVelocityTransformation [_at, _at, velocity _u, velocity _u, vectorDir _u, _dir, [0, 0, 1], [0, 0, 1], 1];
				};
				case "transformgo": {
					private _at = getPosASL _u;
					private _v = _dir vectorMultiply 3.93;
					_u setVelocityTransformation [_at, _at vectorAdd (_v vectorMultiply _dt), _v, _v, vectorDir _u, _dir, [0, 0, 1], [0, 0, 1], 1];
				};
				case "formdir": { if (_new) then { _args set [5, time]; _u setFormDir (_want + 20) } };
				case "watch"; case "watchfree": { if (_new) then { _args set [5, time]; _u doWatch ((getPosATL _u) vectorAdd ([sin (_want + 20), cos (_want + 20), 0.075] vectorMultiply 20)) } };
				case "lookat": { if (_new) then { _args set [5, time]; _u lookAt ((getPosATL _u) vectorAdd ([sin (_want + 20), cos (_want + 20), 0.075] vectorMultiply 20)) } };
				case "glance": { if (_new) then { _args set [5, time]; _u glanceAt ((getPosATL _u) vectorAdd ([sin (_want + 20), cos (_want + 20), 0.075] vectorMultiply 20)) } };
			};
		}, 0, [_u, _arm, time, time, [0, 0, 0], time, _rate]] call CBA_fnc_addPerFrameHandler;
	} forEach _units;
};
sleep 3.5;
publicVariable "MX_record";
[_units, _window] remoteExec ["MX_record", HC1];
[_units, _window] call MX_record;
{ [["arm", _x getVariable "MX_arm"], ["fps", round diag_fps], ["anim", animationState _x], ["cmd", currentCommand _x], ["frames_clock_moved_both", str (_x getVariable ["MX_ticks", []])], ["info", str getUnitMovesInfo _x]] call MX_row } forEach _units;
sleep 4;
[_units] call BCT_cleanup;
true
