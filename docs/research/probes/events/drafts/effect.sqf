params ["_op", "_args"];
switch (_op) do {
	case "attach": {
		_args params ["_pair", "_ids", "_owners", "_protected", "_centre"];
		BCR_pair = _pair;
		BCR_trial = 0;
		BCR_token = objNull;
		private _limit = diag_tickTime + 12;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			diag_tickTime > _limit || { BCR_units findIf { isNull _x } < 0
				&& { (BCR_units apply { local _x }) isEqualTo (_owners apply { _x == clientOwner }) } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		BCR_read = {
			[local _this, alive _this, isDamageAllowed _this, damage _this > 0,
				getSuppression _this > 0, behaviour _this]
		};
		BCR_keys = [];
		{
			if (local _x) then {
				_x disableAI "MOVE";
				_x disableAI "FIREWEAPON";
				if (_protected) then { _x allowDamage false };
			};
			private _near = _x addEventHandler ["AmmoExplodedNear", {
				private _u = _this select 0;
				private _obj = _this param [1, objNull];
				["AmmoExplodedNear", [BCR_units find _u, _this apply { typeName _x },
					_u call BCR_read, !isNull _obj, local _obj, !isNull _obj && { _obj == BCR_token }]] call BCR_emit;
			}];
			private _control = _x addEventHandler ["Explosion", {
				private _u = _this select 0;
				["Explosion", [BCR_units find _u, _this apply { typeName _x }, _u call BCR_read]] call BCR_emit;
			}];
			BCR_keys append [_near, _control];
		} forEach BCR_units;
		["attach", [BCR_units apply { netId _x }, BCR_keys, BCR_units apply { _x distance2D _centre }]] call BCR_emit;
		[BCR_keys findIf { _x < 0 } < 0]
	};
	case "act": {
		// Reuse the synthetic game event from test_mp_hearing. No manual relay.
		BCR_token = createVehicle ["mini_Grenade", _args select 0, [], 0, "CAN_COLLIDE"];
		if (isNull BCR_token || { !local BCR_token }) exitWith { [false] };
		private _key = BCR_token addEventHandler ["Explode", {
			private _obj = _this select 0;
			["Explode", [_this apply { typeName _x }, _obj == BCR_token, local _obj]] call BCR_emit;
		}];
		if (_key < 0) exitWith { [false] };
		["request", [_key, BCR_units apply { _x distance2D BCR_token }]] call BCR_emit;
		triggerAmmo BCR_token;
		["result", BCR_units apply { _x call BCR_read }] call BCR_emit;
		[true]
	};
	case "check": {
		["check", BCR_units apply { _x call BCR_read }] call BCR_emit;
		[BCR_units findIf { isNull _x } < 0]
	};
	case "detach": {
		{
			_x removeEventHandler ["AmmoExplodedNear", BCR_keys select (2 * _forEachIndex)];
			_x removeEventHandler ["Explosion", BCR_keys select (2 * _forEachIndex + 1)];
		} forEach BCR_units;
		["detach", [isNull BCR_token]] call BCR_emit;
		if (!isNull BCR_token) then { deleteVehicle BCR_token };
		[true]
	};
	default { [false] };
}
