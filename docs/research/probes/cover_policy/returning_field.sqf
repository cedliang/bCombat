if (_second) then {
			if (_elapsed >= 10 && { !("partner" in _st) }) then {
				_st set ["partner",true];
				[(getPosATL _p) vectorAdd [12,0,0]] call _wall;
				[_p,_v] call _pass;
			};
			// Keep the assignment even if the first release never happened.
			if (time - _start >= 35 && { !("firstBack" in _st) }) then { [_u,false] call CP_onReturn; };
			if ("firstBack" in _st) then {
				private _since = time - (_st get "firstBack");
				if (_since >= 0.40 && { !("intervened" in _st) }) then { [_u] call CP_afterReturn; };
				if (_elapsed >= ([14.5,43] select (_role == "again")) && { _since >= 1.65 } && { !("second" in _st) }) then {
					_st set ["second",true];
					[_u,"atChoice"] call CP_during;
					[_u,"second",[[_team] call CR_roster,_team apply { [_x] call CR_free },
						(([_p] call bcombat_fnc_cover_hold) param [0,objNull]) == _u,group _p == _g]] call CR_event;
					[(getPosATL _u) vectorAdd [-11,3,0]] call _wall;
					if (_name == "second") then { [_u,_v] call _pass; };
				};
			};
		};
