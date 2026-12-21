// The preference reverses with recovery, observation and a widening gap.
private _choice = { (_this call bcombat_fnc_cover_expiry_choice) select 0 };
[[65,0.5,0,true,false] call _choice,"screened recovery","pressure behind a screen"] call BCT_assertEqual;
[[25,0.5,0,false,false] call _choice,"resume","recovered with no view"] call BCT_assertEqual;
[[25,0.5,0,false,true] call _choice,"screened opening","working personal observation"] call BCT_assertEqual;
[[25,0.5,10,false,true] call _choice,"resume","catching up is worth the lost view"] call BCT_assertEqual;
[[65,0.5,0,true,true] call _choice,"screened recovery","pressure can outweigh the opening"] call BCT_assertEqual;
[[25,1,5,false,true] call _choice,"resume","an exact tie resumes"] call BCT_assertEqual;
[-1] call compile preprocessFileLineNumbers "tests\expiry_fixture.sqf";
