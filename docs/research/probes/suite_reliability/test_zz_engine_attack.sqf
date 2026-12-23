// Suite reliability probe: the codex lanes with bCombat switched off, to see whether
// the engine alone forms ATTACK at these spots. Lanes where test_attack_codex stood until
// December 2026 (y 1130 m), plus the same three lanes 860 m north. Logs "[zz engine]".
private _was = bcombat_enable;
bcombat_enable = false;
private _cleanup = [];
private _lanes = [];
{
	private _kind = _x;
	{
		private _p = [1210+3100*_forEachIndex,1130+_kind,0];
		private _g = createGroup [west,true];
		private _l = _g createUnit ["B_Soldier_F",_p vectorAdd [-6,0,0],[],0,"NONE"];
		private _u = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
		private _e = [east,_p vectorAdd [0,90,0]] call BCT_spawnUnit;
		{ _x allowDamage false; _x allowFleeing 0; _x setDir 0; } forEach [_u,_l,_e];
		_l disableAI "PATH";
		_e disableAI "MOVE";
		_e disableAI "FIREWEAPON";
		_e setUnitPos "UP";
		_g setBehaviour "COMBAT";
		_g setCombatMode "RED";
		if (_x != "fresh") then { doStop _u; };
		_lanes pushBack [format ["%1+%2",_x,_kind],_u,_e,_p,_l];
		_cleanup append [_l,_u,_e,_g,group _e];
	} forEach ["fresh","stop","move"];
} forEach [0,860];
sleep 1;
{ _x params ["","_u","_e"]; group _u reveal [_e,4]; _u doFire _e; } forEach _lanes;
sleep 8;
diag_log text format ["[zz engine] %1", _lanes apply { _x params ["_k","_u","_e","_p","_l"]; [_k,currentCommand _u,currentCommand _l,
	([objNull,"VIEW"] checkVisibility [eyePos _l, eyePos _e]) toFixed 2, ([objNull,"VIEW"] checkVisibility [eyePos _u, eyePos _e]) toFixed 2,
	count (_p nearObjects ["SmokeShell", 600]), count (_p nearObjects 600), count (nearestObjects [_p, [], 600, true, true]),
	count ((_p nearEntities 600) - [_u,_l,_e])] }];
[_cleanup] call BCT_cleanup;
bcombat_enable = _was;
