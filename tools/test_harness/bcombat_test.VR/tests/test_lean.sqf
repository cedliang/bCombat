private _rank = { (_this call bcombat_fnc_opening_choice) select 0 };
[[false,0,0.5,8,[["LeanR",3,3]]] call _rank,"LeanR","a lean that keeps the body screened wins"] call BCT_assertEqual;
[[false,0,0.5,8,[["Up",3,3],["LeanL",3,2]]] call _rank,"LeanL","a lean giving up one torso point beats standing"] call BCT_assertEqual;
[[false,0,0.5,8,[["Up",3,3],["LeanR",3,1]]] call _rank,"Up","standing beats a lean that exposes the torso"] call BCT_assertEqual;
[[false,25,0.5,8,[["LeanR",3,2]]] call _rank,"recover","pressure outweighs a lean"] call BCT_assertEqual;
[[false,0,0.5,29,[["LeanR",3,2]]] call _rank,"continue","an old sight does not warrant a lean"] call BCT_assertEqual;
[-1] call compile preprocessFileLineNumbers "tests\lean_fixture.sqf";
