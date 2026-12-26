
// Observe the original decision once. Keep the soldier's current feet
// separate from the goal even on the frame of a brake.
HE_log = { diag_log text ("[ENDS] " + str _this); };
HE_object = {
	params ["_unit","_label","_foot","_along","_box","_depth","_local"];
	_box params ["_obj","_lo","_hi"];
	private _across = [_along select 1,-(_along select 0),0];
	private _centre = [_foot select 0,_foot select 1,getTerrainHeightASL _foot];
	private _a = _centre vectorDiff (_along vectorMultiply 0.3);
	private _b = _centre vectorAdd (_along vectorMultiply 0.3);
	// Supply an empty box cache to measure only the capsule's rays.
	private _fit = ["crouch","upright"] apply {
		[_unit,_a,_b,(bcombat_hop_gaits get _x) select 2,[],true,false] call bcombat_fnc_hop_capsule_clear
	};
	private _down = 0;
	{
		private _p = _centre vectorAdd _x;
		private _ground = getTerrainHeightASL _p;
		private _hits = lineIntersectsSurfaces [_p vectorAdd [0,0,1.9],_p vectorAdd [0,0,-0.3],_unit,objNull,true,4,"GEOM","FIRE"];
		if (_hits findIf { ((_x select 0) select 2) > _ground + 0.35 && { !((_x select 2) isKindOf "CAManBase") } } >= 0) then { _down = _down + 1; };
	} forEach [[0,0,0],_along vectorMultiply 0.25,_along vectorMultiply -0.25,_across vectorMultiply 0.25,_across vectorMultiply -0.25];
	private _roof = [_unit,_centre] call bcombat_fnc_cover_house_roof;
	private _cross = [];
	private _near = [];
	{
		private _lod = _x;
		private _count = [0,0];
		{
			private _axis = _x vectorMultiply 0.35;
			private _n = _forEachIndex;
			{
				private _p = _centre vectorAdd [0,0,_x];
				private _q = _p vectorDiff _axis;
				private _r = _p vectorAdd _axis;
				{
					if ((lineIntersectsSurfaces (_x + [_unit,objNull,true,4,_lod,"NONE"])) findIf { _obj in (_x select [2,2]) } >= 0) then {
						_count set [_n,1 + (_count select _n)];
					};
				} forEach [[_q,_r],[_r,_q]];
			} forEach [0.3,0.8,1.3,1.7];
		} forEach [_along,_across];
		_cross pushBack _count;
		// Positive control: can a radial fan see this particular object?
		private _p = _centre vectorAdd [0,0,0.65];
		private _dist = 99;
		for "_j" from 0 to 7 do {
			private _q = _p vectorAdd [3.5 * sin (45*_j),3.5 * cos (45*_j),0];
			{
				if (_obj in (_x select [2,2])) then { _dist = _dist min (_p distance2D (_x select 0)); };
			} forEach (lineIntersectsSurfaces [_p,_q,_unit,objNull,true,4,_lod,"NONE"]);
		};
		_near pushBack _dist;
	} forEach ["GEOM","FIRE","VIEW"];
	private _house = _obj isKindOf "House" && { ((_obj buildingPos 0) select 0) != 0 };
	["object",HE_seq,_label,typeOf _obj,(getModelInfo _obj) param [0,""],_house,_hi vectorDiff _lo,
		_depth,_local,_fit,_down,_roof,(_foot select 2) - (_centre select 2),_cross,_near] call HE_log;
};

HE_refusal = {
	params ["_unit","_to","_why","_phase","_width","_path"];
	if (isNull _unit || { _to isEqualTo [] }) exitWith {};
	private _from = getPosASL _unit;
	private _boxes = [_unit, ASLToAGL ((_from vectorAdd _to) vectorMultiply 0.5), (_from distance2D _to) / 2 + 12] call bcombat_fnc_hop_boxes_collect;
	private _id = (_unit getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""];
	HE_seq = HE_seq + 1;
	private _records = 0;
	{
		_x params ["_label","_foot","_toward"];
		private _bearing = _foot getDir _toward;
		private _axis = [sin _bearing,cos _bearing,0];
		{
			_x params ["_obj","_lo","_hi"];
			if ([_unit,_foot,_foot,_width,[_x],true] call bcombat_fnc_hop_boxes_clear) then { continue };
			private _p = _obj worldToModel (ASLToAGL _foot);
			private _depth = _width + selectMin [
				(_p select 0)-(_lo select 0), (_hi select 0)-(_p select 0),
				(_p select 1)-(_lo select 1), (_hi select 1)-(_p select 1)
			];
			[_unit,_label,_foot,_axis,_x,_depth,_p] call HE_object;
			_records = _records + 1;
		} forEach _boxes;
	} forEach [["start",_from,_path param [1,_to]],["goal",_to,if (count _path > 1) then {_path select -2} else {_from}]];
	["refusal",HE_seq,_id,_phase,_why,_width,_records] call HE_log;
};

HE_start = TC_start;
HE_stop = TC_stop;
TC_start = {
	_this call HE_start;
	HE_seq = 0;
	HE_probe = bcombat_fnc_hop_probe;
	HE_watch = bcombat_fnc_hop_check;
	bcombat_fnc_hop_probe = {
		if (!isNil "_heOuter") exitWith { _this call HE_probe };
		private _heOuter = true;
		private _heReply = _this call HE_probe;
		private _heWhy = _heReply get "why";
		if (_heWhy != "") then {
			private _hePath = (_this param [6,createHashMap]) getOrDefault ["points",[]];
			private _heMode = if (_hePath isNotEqualTo []) then { "route" } else { ["short","launch"] select (_this param [5,false]) };
			isNil { [_this select 0,AGLToASL (_this select 1),_heWhy,_heMode,[0.4,0.25] select (_heMode == "route" && { _heWhy != "off the route" }),_hePath] call HE_refusal; };
		};
		_heReply
	};
	bcombat_fnc_hop_check = {
		private _heWhy = _this call HE_watch;
		if (_heWhy == "blocked") then {
			private _heHop = _this select 1;
			private _heWay = [getPosASL (_this select 0)] + ((_heHop get "path") select [_heHop get "leg"]);
			[_this select 0,_heHop get "dest",_heWhy,"brake",0.25,_heWay] call HE_refusal;
		};
		_heWhy
	};
};
TC_stop = {
	bcombat_fnc_hop_probe = HE_probe;
	bcombat_fnc_hop_check = HE_watch;
	["end",HE_seq] call HE_log;
	call HE_stop;
};
