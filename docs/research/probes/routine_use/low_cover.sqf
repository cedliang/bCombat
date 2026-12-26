// Behind low cover of 18 kinds: could a man who lies there fire over it from one knee and see over it? Per class and distance to the
// cover (m): weapon clear and eyes clear, each lying, kneeling and standing, of an enemy 75 m off as a look on a report judges it.
private _u = (createGroup [west,true]) createUnit ["B_Soldier_F", [600,600,0], [], 0, "CAN_COLLIDE"];
private _e = (createGroup [east,true]) createUnit ["O_Soldier_F", [600,675,0], [], 0, "CAN_COLLIDE"];
{ _x disableAI "ALL"; _x allowDamage false; } forEach [_u,_e];
_u setDir 0; _e setUnitPos "UP";
_u disableAI "ALL"; _u setUnitPos "DOWN"; _u switchMove "AmovPpneMstpSrasWrflDnon";
sleep 5;
{
	private _class = _x;
	private _w = createVehicle [_class, [600,602,0], [], 0, "CAN_COLLIDE"];
	private _bb = boundingBoxReal [_w, "FireGeometry"];
	{
		private _back = _x;
		_w setPosATL [600, 600 + _back, 0];
		sleep 0.3;
		_u reveal [_e, 4];
		private _place = (aimPos _e) vectorAdd [0,0,-bcombat_blind_kneel_drop];
		private _eyes = ["Down","Middle","Up"] apply { ([_u,"VIEW",_e] checkVisibility [(getPosASL _u) vectorAdd [0,0,(bcombat_stance_heights get _x) select 1], _place]) toFixed 1 };
		private _m = ["Down","Middle","Up"] apply { [_u, _place, (bcombat_stance_heights get _x) select 0, _e, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear };
		(["C", _m, _class, ((_bb select 1 select 2) - (_bb select 0 select 2)) toFixed 2, _back, _eyes] joinString "|") call HP_log;
	} forEach [1.2, 1.8, 3];
	deleteVehicle _w;
	sleep 0.3;
} forEach ["Land_BagFence_Long_F","Land_BagFence_Short_F","Land_HBarrier_1_F","Land_HBarrier_3_F","Land_Stone_4m_F","Land_Mound01_8m_F","Land_CncBarrier_F","Land_CncBarrierMedium_F","Land_CncShelter_F","Land_LowWall","Land_Pipes_small_F","Land_WoodPile_F","Land_Sacks_heap_F","Land_BarrelSand_F","Land_City_4m_F","Land_Wall_IndCnc_4_F","Land_Net_Fence_4m_F","Land_Rampart_F"];
true
