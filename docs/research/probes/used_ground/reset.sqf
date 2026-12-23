
// ---- Arm `reset` of bench.py: a cleanup after which nobody's side believes in an enemy who is gone.
// Before a scene's soldiers are deleted, one new soldier of each side is told of everybody on the other, everybody else dies, and the two
// live on for 10 s. Enemies a scene deletes alive before its cleanup are not covered.
if (UG_reset && { isNil "UG_cleanup" }) then {
	UG_cleanup = BCT_cleanup;
	BCT_cleanup = {
		params [["_items", []]];
		if !(_items isEqualType []) then { _items = [_items] };
		private _men = _items select { _x isEqualType objNull && { !isNull _x } && { _x isKindOf "CAManBase" } };
		private _sides = [west, east, resistance] select { private _s = _x; _men findIf { ([side group _x, [west, east, resistance] select ((["B", "O", "I"] find ((typeOf _x) select [0, 1])) max 0)] select (isNull group _x)) == _s } >= 0 };
		private _told = [];
		{
			private _s = _x;
			private _others = _men select { private _c = ["B", "O", "I"] find ((typeOf _x) select [0, 1]); _c >= 0 && { ([west, east, resistance] select _c) getFriend _s < 0.6 } };
			if (_others isNotEqualTo []) then {
				private _g = createGroup [_s, true];
				private _at = (getPosATL (_others select 0)) vectorAdd [-250, -250, 0];
				private _u = _g createUnit [["B_Soldier_F", "O_Soldier_F", "I_soldier_F"] select ([west, east, resistance] find _s), _at, [], 0, "NONE"];
				_u setCaptive true;
				_u allowDamage false;
				_u disableAI "PATH";
				{ _u reveal [_x, 4] } forEach _others;
				_told pushBack _u;
			};
		} forEach _sides;
		if (_told isNotEqualTo []) then {
			sleep 0.5;
			{ _x allowDamage true; _x setDamage 1 } forEach _men;
			sleep 10;
			diag_log text format ["[UG] cleaned %1 men, %2 told", count _men, count _told];
			_told call UG_cleanup_men;
		};
		[_items] call UG_cleanup
	};
	UG_cleanup_men = { private _groups = _this apply { group _x }; { deleteVehicle _x } forEach _this; { deleteGroup _x } forEach _groups };
};
UG_resetNow = {};
