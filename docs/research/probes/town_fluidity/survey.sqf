// Roads and buildings around candidate towns. No actors and no scores.
private _places = nearestLocations [[15360, 15360, 0], ["NameCityCapital", "NameCity", "NameVillage"], 24000];
{ diag_log text format ["[TF] place %1", [text _x, type _x, (locationPosition _x) apply { round _x }]] } forEach _places;
{
	_x params ["_town", "_radius"];
	private _found = _places select { text _x == _town };
	if (_found isEqualTo []) then { diag_log text format ["[TF] missing %1", _town]; continue };
	private _centre = locationPosition (_found select 0);
	_centre set [2, 0];
	private _roads = _centre nearRoads _radius;
	{
		(getRoadInfo _x) params ["_kind", "_width", "", "", "", "", "_from", "_to"];
		diag_log text format ["[TF] road %1", [_town, getObjectID _x, _kind, _width toFixed 1,
			(_from select [0, 2]) apply { round (_x * 10) / 10 }, (_to select [0, 2]) apply { round (_x * 10) / 10 },
			(roadsConnectedTo [_x, true]) apply { getObjectID _x }]];
	} forEach _roads;
	{
		(0 boundingBoxReal _x) params ["_a", "_b"];
		private _p = getPosWorld _x;
		diag_log text format ["[TF] block %1", [_town, typeOf _x, round ((_p select 0) * 10) / 10, round ((_p select 1) * 10) / 10,
			round (getDir _x), round (((_b select 0) - (_a select 0)) * 10) / 10, round (((_b select 1) - (_a select 1)) * 10) / 10,
			round (((_b select 2) - (_a select 2)) * 10) / 10]];
	} forEach (nearestTerrainObjects [_centre, ["BUILDING", "HOUSE", "CHURCH", "CHAPEL", "WALL", "FENCE", "RUIN", "FUELSTATION", "HOSPITAL"], _radius, false, true]);
	diag_log text format ["[TF] town %1", [_town, _centre, count _roads]];
	sleep 0.1;
} forEach [["Neochori", 420], ["Lakka", 380], ["Kavala", 520], ["Pyrgos", 480], ["Athira", 420], ["Paros", 420], ["Zaros", 420], ["Agios Dionysios", 380], ["Sofia", 380], ["Charkia", 420]];
TF_done = true;
