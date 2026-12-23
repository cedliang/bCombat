// A known body position and actual native engagement on every lane.
// Break the view at 8 s, move the opponent and measure contact recovery.
// At 28 s a mission's doMove, at 31 s the opponent dies. `gain` is the ground made towards the order by 42 s. The hold's cap
// is 20 s, and the maintenance round that ends it comes up to 3 s later: an order given in that gap measured which of the two
// came first.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allowed_sides, bcombat_allow_halt_cover, bcombat_allow_smoke_grenades];
bcombat_degradation_distance = -1;
bcombat_allowed_sides = [west];
bcombat_allow_halt_cover = false;
bcombat_allow_smoke_grenades = false;
private _scenarios = [
	["attack_openings_codex", 42, 8, []]
];
{
	_x params ["_name", "_window", "_trials"];
	if !([_name] call BCB_runScenario) then { continue; };
	call BCB_beginIsolationCheck;
	private _cleanup = [];
	private _lanes = [];
	for "_i" from 0 to (_trials - 1) do {
		private _p = [720 + 3100 * (_i mod 3), 720 + 3100 * floor (_i / 3), 0];
		private _g = createGroup [west, true];
		private _l = _g createUnit ["B_Soldier_F", _p vectorAdd [-6,-4,0], [], 0, "NONE"];
		private _u = _g createUnit ["B_Soldier_F", _p, [], 0, "NONE"];
		private _e = [east, _p vectorAdd [0,80,0]] call BCT_spawnUnit;
		{ _x allowDamage false; _x allowFleeing 0; [_x, _i] call BCB_watchTrialUnit; } forEach [_l,_u,_e];
		_cleanup append [_u,_l,_e,_g,group _e];
		_l disableAI "PATH";
		_l disableAI "FIREWEAPON";
		_e disableAI "MOVE";
		_e disableAI "FIREWEAPON";
		_e setUnitPos "UP";
		_g setBehaviour "COMBAT";
		_g setCombatMode "BLUE";
		_u disableAI "PATH";
		_u setDir 0;
		_u setPosATL _p;
		_u setUnitPos (["UP","MIDDLE"] select (_i mod 2));
		_g reveal [_e,4];
		_lanes pushBack [_i,_p,_u,_l,_e,createHashMap];
	};
	{ [[_x select 2,8] call BCT_waitUnitInit,"cover observer ready"] call BCT_assertTrue; } forEach _lanes;
	[{ _lanes findIf { ((_x select 2) targetKnowledge (_x select 4) select 2) <= 0 } < 0 },6,0.05] call BCT_waitUntil;
	{
		_x params ["_i","_p","_u","_l","_e","_stats"];
		private _high = _i in [2,3,4,5];
		private _at = _p vectorAdd [0,1.7,if (_high) then {0} else {[-0.12,-0.42] select (_i mod 2)}];
		private _wall = createVehicle [["Land_HBarrier_3_F","Land_CncWall4_F"] select _high,_at,[],0,"CAN_COLLIDE"];
		_wall setPosATL _at;
		_cleanup pushBack _wall;
		_u setVariable ["BCB_codex",[_e,_wall,_stats]];
		_u addEventHandler ["FiredMan",{
			params ["_actor","_weapon","","","","","_projectile"];
			if (_weapon != primaryWeapon _actor) exitWith {};
			(_actor getVariable "BCB_codex") params ["_e","_wall","_stats"];
			private _screen = {
				private _body = _actor modelToWorldWorld (_actor selectionPosition [_x,"HitPoints"]);
				_wall in ((lineIntersectsSurfaces [eyePos _e,_body,_actor,_e,true,1,"FIRE","GEOM"]) param [0,[]])
			} count ["pelvis","spine2","spine3"];
			_stats set ["shots",1+(_stats getOrDefault ["shots",0])];
			_projectile setVariable ["BCB_codex",[_stats,_screen]];
		}];
		_e addEventHandler ["HitPart",{
			private _proj = (_this select 0) select 2;
			private _tag = _proj getVariable ["BCB_codex",[]];
			if (_tag isEqualTo []) exitWith {};
			_tag params ["_stats","_screen"];
			_proj setVariable ["BCB_codex",nil];
			_stats set ["links",1+(_stats getOrDefault ["links",0])];
			if (_screen >= 2) then { _stats set ["protected",1+(_stats getOrDefault ["protected",0])]; };
		}];
		isNil {
			[_u,_l,_p,[]] call bcombat_fnc_cover_claim_move;
			[_u,_p,"STOP"] call bcombat_fnc_owner_move_order;
			[_u,time+8,time+20,8,_e] call bcombat_fnc_cover_hold_begin;
			_u enableAI "PATH";
			group _u setCombatMode "RED";
			_u setUnitCombatMode "RED";
			_u doFire _e;
			if (_i in [4,5,6,7]) then {
				[_u,1,65,time+5,time+10,time+15,_e] call bcombat_fnc_fsm_trigger;
			};
		};
	} forEach _lanes;
	private _start = time;
	private _last = 0;
	while { time-_start < _window } do {
		private _t = time-_start;
		{
			_x params ["_i","_p","_u","_l","_e","_stats"];
			[_u,_l,_e] call BCB_sampleTrialTargets;
			if (_t >= 8 && { !("break" in _stats) }) then {
				_stats set ["break",true];
				private _pos = _p vectorAdd [0,35,0];
				private _block = createVehicle ["Land_Stone_8m_F",_pos,[],0,"CAN_COLLIDE"];
				_block setPosATL _pos;
				_cleanup pushBack _block;
				_e setPosATL (_p vectorAdd [6,91,0]);
			};
			private _sight = (_u targetKnowledge _e select 2) > time-1 && { ([_u,"VIEW",_e] checkVisibility [eyePos _u,eyePos _e]) > 0.5 };
			if (_t >= 9 && { _sight && { !("contact" in _stats) } }) then { _stats set ["contact",_t-8]; };
			if (_t >= 28 && { !("order" in _stats) }) then {
				private _goal = _p vectorAdd [-60,-10,0];
				_stats set ["order",_u distance2D _goal];
				_u doMove _goal;
			};
			if (_t >= 31 && { alive _e }) then { _e allowDamage true; _e setDamage 1; };
			if (_t < 8) then {
				private _b = !([_u,_e] call BCB_isExposed);
				{
					_x params ["_key","_on"];
					if (_on) then { _stats set [_key,(_stats getOrDefault [_key,0])+_t-_last]; };
				} forEach [["attack",currentCommand _u == "ATTACK"],["sight",_sight],["screen",_b],["joint",_sight && _b],
					["pause",getForcedSpeed _u == 0.01],["openStill",!_b && {vectorMagnitude velocity _u < 0.5}]];
				_stats set ["drift",(_stats getOrDefault ["drift",0]) max (_u distance2D _p)];
			};
		} forEach _lanes;
		_last = _t;
		sleep 0.1;
	};
	{
		_x params ["_i","_p","_u","","","_stats"];
		private _pairs = ["shots","links","protected","sight","screen","joint","openStill","pause","attack","drift"] apply { [_x,_stats getOrDefault [_x,0]] };
		_pairs append [["contact",_stats getOrDefault ["contact","na"]],["gain",(_stats get "order")-(_u distance2D (_p vectorAdd [-60,-10,0]))]];
		[_name,_i,_pairs] call BCB_emit;
		diag_log format ["[BCOMBAT_TEST] INFO opening %1 %2",_i,[_u] call BCT_ownerEntries];
	} forEach _lanes;
	[_name] call BCB_endIsolationCheck;
	[_cleanup] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allowed_sides = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_smoke_grenades = _saved select 3;
