// All scores use the production term builders. A single changed input can reverse the choice.
private _press = [2/3,1/3,1,50,5] call bcombat_fnc_cover_press_terms;
private _carry = [_press] call bcombat_fnc_cover_press_score;
private _ready = [_press,1,0,true,true] call bcombat_fnc_cover_smoke_terms;
private _open = [[0,0,0],[25,0,0],[],false,"hard","low",false,0,true] call bcombat_fnc_cover_score;
[_carry,3.333,0.01,"press without commitment"] call BCT_assertNear;
[_open,3.5,0.01,"open run"] call BCT_assertNear;
[_ready select 0,4.217,0.01,"brief screen beats the open run"] call BCT_assertNear;
private _sheltered = _open + 12.5*bcombat_cover_path_shelter;
[_sheltered,11,0.01,"shelter reverses that choice"] call BCT_assertNear;
[([_press,1,0,false,true] call bcombat_fnc_cover_smoke_terms) select 0,-4.733,0.01,"loading reverses it too"] call BCT_assertNear;
private _stationary = [0,1,0,0,5] call bcombat_fnc_cover_press_terms;
[([_stationary,1,0,true,false] call bcombat_fnc_cover_smoke_terms) select 0,-53.7,0.01,"only partial relief at full pressure"] call BCT_assertNear;
[([_stationary,1,0,true,true] call bcombat_fnc_cover_smoke_terms) select 0,-58.95,0.01,"charge own sight once"] call BCT_assertNear;
[([_stationary,0,0,true,false] call bcombat_fnc_cover_smoke_terms) select 0,-88,0.01,"no exposed line earns no relief"] call BCT_assertNear;
private _held = [2/3,1/3,1,50,0] call bcombat_fnc_cover_press_terms;
[[_held] call bcombat_fnc_cover_press_score,10,0.01,"recent Press beats smoke"] call BCT_assertNear;
[[_held,1,0,true,true] call bcombat_fnc_cover_smoke_terms,_ready,"commitment changes Press only"] call BCT_assertEqual;
{
	private _score = [[0,0,0],[_x,0,0],[],false,"hard","low",false,0,true] call bcombat_fnc_cover_score;
	[_score,31,0.03,"no distance cliff"] call BCT_assertNear;
} forEach [13.99,14,14.01];
private _tied = [["stay",65],["continue",65],["press",65],["cover",65],["smoke",65]];
while {_tied isNotEqualTo []} do {
	[[_tied] call bcombat_fnc_utility_best,_tied select 0,"stable tie"] call BCT_assertEqual;
	_tied deleteAt 0;
};
private _ok = true;
{
	private _p = _x;
	{
		private _terms = [_x*(1-_p),_p,1,100,5] call bcombat_fnc_cover_press_terms;
		private _bound = [_terms] call bcombat_fnc_cover_smoke_bound;
		private _pressScore = [_terms] call bcombat_fnc_cover_press_score;
		{
			_x params ["_exposure","_speed","_loaded","_fire"];
			([_terms,_exposure,_speed,_loaded,_fire] call bcombat_fnc_cover_smoke_terms) params ["_score","_signed"];
			private _sum = 0;
			{ _sum = _sum + _x; } forEach values _signed;
			if (_score > _bound + 0.001 || { _bound >= 65 } || { abs (_sum - _score) > 0.001 }) then { _ok = false; };
			{
				private _options = [["press",_pressScore],["cover",_x]];
				private _incumbent = [_options] call bcombat_fnc_utility_best;
				_options pushBack ["smoke",_score];
				private _all = [_options] call bcombat_fnc_utility_best;
				if ((_incumbent select 1) >= _bound && { _all isNotEqualTo _incumbent }) then { _ok = false; };
			} forEach [_score-0.01,_score,_score+0.01,65];
		} forEach [[1,0,true,false],[1,0,false,true],[0.5,1,true,true],[0,0,true,false],[1,3,true,false]];
	} forEach [0,0.25,1];
} forEach [0,1/9,1/3,0.5,1];
[_ok,"signed sums, bounds and exhaustive winners agree"] call BCT_assertTrue;
