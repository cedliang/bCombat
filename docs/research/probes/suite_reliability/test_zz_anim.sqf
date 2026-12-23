// Suite reliability probe: are this mission's soldiers held in the pose for dragging a wounded man
// (AcinPknlMstpSrasWrflDnon, action set MoveWithInjuredMan), and can they leave it?
private _census = {
	private _a = allUnits apply { (animationState _x) select [0,4] };
	(_a arrayIntersect _a) apply { private _p = _x; [_p, { _x == _p } count _a] }
};
diag_log format ["[zz anim] start time=%1 units=%2 census=%3 all=%4", time toFixed 2, count allUnits, call _census,
	allUnits apply { [_x, side _x, animationState _x] }];

private _row = [];
{
	_x params ["_side","_dx"];
	private _u = [_side,[8800 + _dx,2100,0]] call BCT_spawnUnit;
	_u setDir 0;
	_row pushBack _u;
} forEach [[west,0],[west,10],[east,40],[independent,60]];
{ [_x] call BCT_waitUnitInit; } forEach _row;
(_row select 2) disableAI "FIREWEAPON"; (_row select 3) disableAI "FIREWEAPON";
sleep 1;
diag_log format ["[zz anim] spawned time=%1 %2", time toFixed 2, _row apply {
	[_x, side _x, animationState _x, stance _x, currentWeapon _x, behaviour _x, lifeState _x]
}];
private _starts = _row apply { getPosATL _x };
{ _x doMove ((getPosATL _x) vectorAdd [0,30,0]); } forEach _row;
sleep 10;
diag_log format ["[zz anim] after doMove time=%1 %2", time toFixed 2, _row apply {
	[_x, animationState _x, (_x distance2D (_starts select _forEachIndex)) toFixed 1, speed _x toFixed 1, currentCommand _x]
}];
private _stuck = _row select { (animationState _x) select [0,4] == "acin" };
if (_stuck isNotEqualTo []) then {
	// Which way out works? The first soldier gets switchMove, the rest playActionNow of the release.
	{
		if (_forEachIndex == 0) then { _x switchMove "AmovPknlMstpSrasWrflDnon"; } else { _x playActionNow "released"; };
	} forEach _stuck;
	sleep 3;
	{ _x doMove ((getPosATL _x) vectorAdd [0,30,0]); } forEach _stuck;
	sleep 8;
	diag_log format ["[zz anim] after release time=%1 %2", time toFixed 2, _stuck apply {
		[_x, animationState _x, speed _x toFixed 1, currentCommand _x]
	}];
};
diag_log format ["[zz anim] end census=%1 stuck=%2", call _census, count _stuck];
[count _stuck == 0, format ["no soldier held in the drag pose (%1 of %2)", count _stuck, count _row]] call BCT_assertTrue;
{ deleteVehicle _x } forEach _row;
