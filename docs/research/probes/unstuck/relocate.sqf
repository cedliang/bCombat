// Diagnostic release onto an open route. Keep the original enclosure intact.
// The displacement itself is never attributed to the helper.
sleep 0.45;
private _epoch = time;
{ _x call BCR_order } forEach BCR_lanes;
private _put = {
	private _a = _this;
	(_a getVariable "BCR_lane") params ["_label", "_start", "_goal"];
	private _clear = _start vectorAdd [BCR_sign * 11, 0, 0];
	[_a, "beforePut"] call BCR_snapshot;
	_a setPosATL _clear;
	private _v = [_a, "VIEW", objNull] checkVisibility [AGLToASL (_clear vectorAdd [0,0,1.4]), AGLToASL (_goal vectorAdd [0,0,1.4])];
	[_a, "afterPut", [_v, _a distance2D _clear]] call BCR_snapshot;
	[_v >= 0.9 && { _a distance2D _clear < 0.1 }, "relocation and onward ray"] call BCT_assertTrue;
};
private _one = {
	BCR_lanes select (BCR_lanes findIf { ((_x getVariable "BCR_lane") select 0) == _this })
};
waitUntil { time >= _epoch + 9 };
("earlyPut" call _one) call _put;
waitUntil { time >= _epoch + 19 };
("latePut" call _one) call _put;
private _control = "reorder" call _one;
_control call _put;
waitUntil { time >= _epoch + 21 };
[_control, "manual"] call BCR_snapshot;
_control doMove ((_control getVariable "BCR_lane") select 2);
