// Coordinates are relative to the wall, the formation centre or the west cover line.
BMD_track = {
	params ["_u", "_enemies", "_walls", "_base", "_goal", "_label"];
	_u setVariable ["BMD_id", count BMD_subjects];
	_u setVariable ["BMD_origin", _base];
	BMD_subjects pushBack _this;
};
BMD_wall = {
	params ["_class", "_pos"];
	private _w = createVehicle [_class,_pos,[],0,"CAN_COLLIDE"];
	_w setDir 0;
	BMD_objects pushBack _w;
	_w
};
BMD_watch = {
	params ["_actors", "_trial"];
	{ [_x,_trial] call BCB_watchTrialUnit } forEach _actors;
	BMD_units append _actors;
};
switch (BMD_scene) do {
	case "wall": {
		// Scripted pass, hold fire. Alternate goals across the two rows.
		for "_t" from 0 to 7 do {
			private _base = [1100 + (_t mod 4)*1850, 2100 + floor (_t/4)*3000, 0];
			private _d = [6.35,8] select ((_t + floor (_t/4)) mod 2);
			private _wall = ["Land_Stone_8m_F",_base] call BMD_wall;
			private _u = [west,_base vectorAdd [1.8,2,0]] call BCT_spawnUnit;
			private _enemy = [east,_base vectorAdd [0,19,0]] call BCT_spawnUnit;
			[_u] call BCB_prepPassive;
			[_enemy] call BCB_prepUnarmed;
			_enemy disableAI "ALL";
			_enemy setDir 180;
			[[_u,_enemy],_t] call BMD_watch;
			[_u,[_enemy],[_wall],_base,_base vectorAdd [1.8,-_d,0],str _d] call BMD_track;
		};
	};
	case "route";
	case "group": {
		for "_t" from 0 to 3 do {
			private _base = [1500 + (_t mod 2)*3000,2450 + floor (_t/2)*3000,0];
			private _walls = [-7.5,7.5] apply { ["Land_Stone_8m_F",_base vectorAdd [_x,-4,0]] call BMD_wall };
			private _enemy = [east,_base vectorAdd [0,100,0]] call BCT_spawnUnit;
			[_enemy] call BCB_prepUnarmed;
			_enemy disableAI "ALL";
			_enemy setDir 180;
			private _grp = createGroup [west,true];
			{
				private _pos = _base vectorAdd [_x,0,0];
				private _u = _grp createUnit ["B_Soldier_F",_pos,[],0,"NONE"];
				_u setPosATL _pos;
				_u setDir 0;
				if (_forEachIndex == 0) then { _grp setFormation "LINE"; _grp setFormDir 0 };
				[_u] call BCB_prepPassive;
				[_u,[_enemy],_walls,_base,_base vectorAdd [0,-40,0],["member","leader"] select (_forEachIndex == 0)] call BMD_track;
			} forEach [0,5,-5,10];
			[(units _grp) + [_enemy],_t] call BMD_watch;
		};
	};
	case "lull": {
		// Same placements, actors, damage, combat mode and reveal as teams_200m_yellow.
		for "_t" from 0 to 1 do {
			private _base = [1500 + _t*3000,6000,0];
			private _walls = [];
			private _teams = [];
			{
				_x params ["_side","_prefix","_dy","_dir","_offset"];
				{
					_x params ["_cls","_dx"];
					_walls pushBack ([_cls,_base vectorAdd [_dx,_dy,0]] call BMD_wall);
				} forEach [["Land_CncBarrier_F",-9],["Land_CncBarrier_F",-3],["Land_CncBarrier_F",3],
					["Land_CncBarrier_F",9],["Land_CncWall1_F",-6],["Land_CncWall1_F",6]];
				private _grp = createGroup [_side,true];
				private _team = [];
				{
					private _u = _grp createUnit [_prefix + _x, _base vectorAdd [-6+_forEachIndex*4,_dy+_offset,0],[],0,"NONE"];
					_u setDir _dir;
					_u allowFleeing 0;
					_u allowDamage false;
					_team pushBack _u;
				} forEach ["Soldier_TL_F","Soldier_AR_F","Soldier_F","Soldier_F"];
				_grp setBehaviour "COMBAT";
				_grp setCombatMode "YELLOW";
				[_team,_t] call BMD_watch;
				_teams pushBack _team;
			} forEach [[west,"B_",0,0,-5],[east,"O_",200,180,5]];
			{
				private _other = _teams select (1-_forEachIndex);
				{ [_x,_other,_walls,_base,_base,str side _x] call BMD_track } forEach _x;
			} forEach _teams;
		};
	};
	case "window": {
		// A finite opening with alternative shelter. Stops and orders are mission commands.
		for "_t" from 0 to 3 do {
			private _base = [1500+(_t mod 2)*3000,2200+floor (_t/2)*3000,0];
			private _label = if (BMD_low) then { "low" } else {
				["side","low","attack",["stop","rear"] select BMD_steady] select _t
			};
			if (BMD_stack) then { _label = "attack" };
			private _wall = if (_label == "low" || { BMD_stackLow }) then {
				["Land_CncBarrier_F",_base vectorAdd [0,5,0]] call BMD_wall
			} else {
				private _offset = [[6.8,1.2,0],[0,-3.7,0]] select (_label == "rear");
				["Land_Stone_8m_F",_base vectorAdd _offset] call BMD_wall
			};
			private _gate = ["Land_Stone_8m_F",_base vectorAdd [0,116,0]] call BMD_wall;
			private _u = [west,_base] call BCT_spawnUnit;
			private _enemy = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
			[_enemy] call BCB_prepUnarmed;
			_enemy disableAI "ALL";
			_enemy setDir 180;
			_u allowDamage false;
			_u allowFleeing 0;
			_u setDir 0;
			(group _u) setBehaviour "COMBAT";
			(group _u) setCombatMode "YELLOW";
			_u setVariable ["BMD_gate",_gate];
			[[_u,_enemy],_t] call BMD_watch;
			[_u,[_enemy],[_wall],_base,_base vectorAdd [-24,-6,0],_label] call BMD_track;
		};
	};
};
