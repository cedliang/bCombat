// One controlled intervention per group. No formation or group settings change.
if (_hc || !(_case in ["slotsA","slotsB","offsetA","offsetB","boundA","boundB"]) || _cycles != 1 || _window < 3 || _window > 20 || !(call BCR_clearStock)) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
BCF_point = {
	params ["_pos", "_base"];
	if (count _pos < 2 || { (_pos select [0,2]) isEqualTo [0,0] }) exitWith { [] };
	[(_pos select 0) - (_base select 0), (_pos select 1) - (_base select 1)]
};
private _reverse = _case in ["slotsB","offsetB","boundB"];
private _offsets = _case in ["offsetA","offsetB"];
private _pair = _case in ["boundA","boundB"];
private _step = [[4,8,0],[-4,-8,0]] select _reverse;
private _variants = [];
if (_pair) then {
	{
		private _gap = _x;
		{ _variants pushBack [4,1,[_gap,_x],2] } forEach [-0.25,-0.05,0.05,0.25];
	} forEach [0,1,3,7];
};
if (_offsets) then {
	// Independent groups. The last pair uses one jump versus four increments in the same frame.
	{
		_x params ["_dx","_dy",["_pieces",1]];
		private _delta = [_dx,_dy,0] vectorMultiply ([1,-1] select _reverse);
		_variants pushBack [4,1,_delta,_pieces];
	} forEach [[0,0],[0.5,0],[1.5,0],[3,0],[4,0],[6,0],[10,0],
		[0,0.5],[0,1.5],[0,3],[0,4],[0,6],[0,8],[0,16],[4,8],[4,8,4]];
};
if (!_offsets && !_pair) then {
	{
		for "_i" from -1 to (_x - 1) do { _variants pushBack [_x,_i,_step,1] };
	} forEach [4,5];
};
if (_reverse) then { reverse _variants };
private _sites = [];
private _actors = [];
private _samples = [];
private _bad = 0;
BCF_shots = [];
{
	_x params ["_size","_mover"];
	private _idx = _forEachIndex;
	private _base = [2000 + 300 * (_idx mod 4),2600 + 300 * floor (_idx/4),0];
	private _group = createGroup [west,true];
	private _members = [];
	{
		private _pos = _base vectorAdd [_x select 0,_x select 1,0];
		private _unit = _group createUnit ["B_Soldier_F",_pos,[],0,"NONE"];
		_unit setPosATL _pos;
		_unit setDir 0;
		[_unit] call BCB_prepPassive;
		_unit addEventHandler ["FiredMan",{ BCF_shots pushBack time }];
		_members pushBack _unit;
	} forEach ([[0,0],[5,-5],[-5,-5],[10,-10],[-10,-10]] select [0,_size]);
	{ _x doFollow (_members select 0) } forEach (_members select [1]);
	_actors append _members;
	_sites pushBack [_idx,_size,_mover,_base,_group,_members,[]];
} forEach _variants;
sleep _window;
["groups",[_step,_variants] select (_offsets || _pair),count allUnits,count allPlayers, time] call BCR_log;
{
	_x params ["_idx","_size","_mover","_base","_group","_members"];
	["site",_idx,_size,_mover,_base,formation _group,groupOwner _group,combatMode _group,_members apply {
		[netId _x,local _x,owner _x,alive _x,_x getVariable ["bcombat_init_done",false],
			if (_loaded) then { [_x] call bcombat_fnc_in_scope } else { false }]
	}] call BCR_log;
} forEach _sites;
private _sample = {
	params ["_label"];
	private _frame = diag_frameNo;
	private _tick = time;
	{
		_x params ["_idx","_size","_mover","_base","_group","_members"];
		if (leader _group != (_members select 0) || { units _group isNotEqualTo _members } || {
			formation _group != "WEDGE" || { groupOwner _group != 2 }
		}) then { _bad = _bad + 1 };
		{
			private _u = _x;
			private _destination = expectedDestination _u;
			_samples pushBack ["read",_label,_idx,_forEachIndex,_frame,_tick,
				[getPosATL _u,_base] call BCF_point,[formationPosition _u,_base] call BCF_point,
				_members find (formationLeader _u), _members find (formLeader _u), formationTask _u,
				currentCommand _u, getUnitState _u, unitReady _u, velocity _u, formationDirection _u,
				_destination param [1,""],[_destination param [0,[]],_base] call BCF_point,
				_u checkAIFeature "MOVE",_u checkAIFeature "PATH",behaviour _u,
				if (_loaded) then { [_u,"move"] call bcombat_fnc_owner_holds } else { false }
			];
		} forEach _members;
	} forEach _sites;
	if (diag_frameNo != _frame || { _actors findIf { !local _x || !alive _x } >= 0 }) then { _bad = _bad + 1 };
};
private _shift = {
	params ["_reset"];
	{
		_x params ["_idx","_size","_mover","_base","_group","_members","_saved"];
		if (_pair) then {
			private _targets = _saved;
			if (!_reset) then {
				_x set [6,[getPosATL (_members select 1), getPosATL (_members select 3)]];
				((_variants select _idx) select 2) params ["_gap","_extra"];
				private _distance = 5 + 2*_gap + _extra;
				private _origin = getPosATL (_members select 0);
				private _front = [[5+_gap+_distance,-5,0],[5+_gap,-5-_distance,0]] select _reverse;
				_targets = [_origin vectorAdd _front,_origin vectorAdd [10+_gap,-10,0]];
			};
			{
				(_members select ([1,3] select _x)) setPosATL (_targets select _x);
			} forEach ([[0,1],[1,0]] select _reverse);
			continue;
		};
		// -1 is a sham on the first member.
		private _subject = _members select ([_mover,1] select (_mover < 0));
		if (_reset) then {
			_subject setPosATL _saved;
		} else {
			private _p = getPosATL _subject;
			_x set [6,+_p];
			private _variant = _variants select _idx;
			private _parts = _variant select 3;
			private _delta = _variant select 2;
			for "_part" from 1 to _parts do {
				private _offset = _delta vectorMultiply (_part / _parts);
				private _goal = [_p vectorAdd _offset,_p] select (_mover < 0);
				_subject setPosATL _goal;
				if (_subject distance2D _goal > 0.02) then { _bad = _bad + 1 };
			};
		};
	} forEach _sites;
};
isNil {
	["before"] call _sample;
	[false] call _shift;
	["shift"] call _sample;
};
sleep 0.001;
isNil { ["next"] call _sample };
sleep 0.45;
isNil {
	["held"] call _sample;
	[true] call _shift;
	["reset"] call _sample;
};
sleep 0.001;
isNil { ["last"] call _sample };
["summary",count _actors,count allUnits,_bad,count BCF_shots] call BCR_log;
{ _x call BCR_log } forEach _samples;
[_actors] call BCT_cleanup;
_bad == 0 && BCF_shots isEqualTo []
