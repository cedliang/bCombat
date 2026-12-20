private _rank = { (_this call bcombat_fnc_opening_choice) select 0 };
[[false,0,0.5,8,[],true] call _rank,"edge","a fresh blocked view warrants the walk"] call BCT_assertEqual;
[[false,0,0.5,12,[],true] call _rank,"continue","continue wins an ageing tie"] call BCT_assertEqual;
[[true,0,0.5,1,[],true] call _rank,"continue","keep an open view"] call BCT_assertEqual;
[[false,18,0.5,8,[],true] call _rank,"recover","pressure outweighs a walk"] call BCT_assertEqual;
[[false,0,0.5,8,[["Up",3,0]],true] call _rank,"Up","prefer even a costly feasible rise on a tie"] call BCT_assertEqual;
[-1] call compile preprocessFileLineNumbers "tests\edge_fixture.sqf";
