// Keep one start enclosed. Open matching starts before and after normal planning
// failure, with a separate positive control for issuing another order after opening.
sleep 0.45;
private _epoch = time;
{ _x call BCR_order } forEach BCR_lanes;
private _open = {
	params ["_label", "_panels", "_start", "_goal"];
	private _a = BCR_lanes select (BCR_lanes findIf { ((_x getVariable "BCR_lane") select 0) == _label });
	[_a, "blocked"] call BCR_snapshot;
	{ deleteVehicle _x } forEach _panels;
};
private _check = {
	params ["_label", "_panels", "_start", "_goal"];
	private _a = BCR_lanes select (BCR_lanes findIf { ((_x getVariable "BCR_lane") select 0) == _label });
	private _v = [_a, "VIEW", objNull] checkVisibility [AGLToASL (_start vectorAdd [0,0,1.4]), AGLToASL (_goal vectorAdd [0,0,1.4])];
	[_a, "opened", [_v, count _panels, { !isNull _x } count _panels]] call BCR_snapshot;
	[count _panels == 3 && { _panels findIf { !isNull _x } < 0 } && { _v >= 0.9 }, "opening"] call BCT_assertTrue;
};
private _early = _doors select { (_x select 0) != "late" };
private _late = _doors select { (_x select 0) == "late" };
waitUntil { time >= _epoch + 9 };
{ _x call _open } forEach _early;
sleep 0.3;
{ _x call _check } forEach _early;
waitUntil { time >= _epoch + 11.5 };
private _manual = BCR_lanes select (BCR_lanes findIf { ((_x getVariable "BCR_lane") select 0) == "manual" });
[_manual, "manual"] call BCR_snapshot;
_manual doMove ((_manual getVariable "BCR_lane") select 2);
waitUntil { time >= _epoch + 19 };
{ _x call _open } forEach _late;
sleep 0.3;
{ _x call _check } forEach _late;
