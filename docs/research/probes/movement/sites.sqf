// Paired locations. Every measured actor starts from STOP. Some sites first
// receive an order with the front wall present, followed by removal at +8 s.
private _startSite = time;
private _used = if (_case == "sitesBlank") then { [] } else { ["gapUsed", "gapNew", "clearUsed", "clearNew"] };
private _new = ["gapNew", "clearNew"];
{
	_x params ["_i", "_u", "_start", "_goal", "", "", "", "", "", "_geometry"];
	private _blocked = !(_geometry in ["gap", "open"]);
	private _view = [_u, "VIEW", objNull] checkVisibility [
		AGLToASL (_start vectorAdd [0, 0, 1.4]), AGLToASL (_goal vectorAdd [0, 0, 1.4])];
	[if (_blocked) then { _view <= 0.01 } else { _view >= 0.9 }, "unexpected initial screen"] call BCT_assertTrue;
	["site", _i, _geometry, _view, time, netId _u] call BCR_log;
	if (_geometry in _used) then { _u doMove _goal };
} forEach _lanes;
private _opened = false;
private _observed = [];
private _maxDisplacement = 0;
while { time - _startSite < 16 } do {
	sleep 0.1;
	private _removeNow = !_opened && { time - _startSite >= 8 };
	{
		_x params ["_i", "_u", "_start", "_goal", "", "", "", "", "", "_geometry"];
		_maxDisplacement = _maxDisplacement max (_u distance2D _start);
		if (_geometry in _used && { currentCommand _u == "MOVE" }
			&& { ((expectedDestination _u) select 0) distance2D _goal <= 0.35 }) then {
			_observed pushBackUnique _i;
		};
		if (_removeNow && { !(_geometry in ["gap", "open", "ring"]) }) then {
			private _delete = if (_geometry in ["clearCold", "clearUsed", "clearNew"]) then {
				_walls select _i
			} else { _gates select _i };
			{ deleteVehicle _x } forEach _delete;
			["opened", _i, time, count _delete] call BCR_log;
		};
	} forEach _lanes;
	if (_removeNow) then { _opened = true };
};
[_maxDisplacement < 0.4 && { count _observed == count _used }, "preliminary order did not match blockage control"] call BCT_assertTrue;
["siteChecks", _observed, _maxDisplacement, time] call BCR_log;
if (_case == "sitesLate") then { sleep 60 };
{
	_x params ["_i", "_u", "_start", "_goal", "", "", "", "", "", "_geometry"];
	if (_geometry in _new) then {
		deleteVehicle _u;
		private _g = createGroup [west, true];
		_u = _g createUnit ["B_Soldier_F", _start, [], 0, "NONE"];
		_u setPosATL _start;
		_u setDir (90 * _sign);
		_u call _prepare;
		_g setCombatMode "BLUE";
		_g setBehaviour "AWARE";
		_x set [1, _u];
	};
	doStop _u;
	["reset", _i, time, netId _u, { !isNull _x } count (_walls select _i)] call BCR_log;
} forEach _lanes;
sleep 2;
