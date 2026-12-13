// Each peer keeps a private, ordered journal. Transport it only at collection.
BCR_rows = [];
BCR_sequence = 0;
BCR_pair = -1;
BCR_trial = 0;
BCR_emit = {
	params ["_kind", ["_data", []]];
	BCR_sequence = BCR_sequence + 1;
	BCR_rows pushBack ["row", clientOwner, BCR_sequence, BCR_pair, BCR_trial, _kind,
		time, diag_frameNo, diag_tickTime, _data];
};
BCR_node = {
	params ["_op", "_args"];
	switch (_op) do {
		case "boot": {
			_args params ["_mode", "_family"];
			BCR_loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
			BCR_mode = _mode;
			BCR_family = compile preprocessFileLineNumbers (_family + ".sqf");
			private _limit = diag_tickTime + 12;
			waitUntil {
				sleep 0.05;
				diag_tickTime > _limit || {
					(isServer || { !isNull player }) && {
						!BCR_loaded || { missionNamespace getVariable ["bcombat_init_done", false]
						&& { missionNamespace getVariable ["cba_settings_ready", false] } }
					}
				}
			};
			if (BCR_loaded) then {
				BCR_saved = [bcombat_degradation_distance, bcombat_allowed_sides];
				if (_mode == "detail") then { bcombat_degradation_distance = -1 };
				if (_mode == "excluded") then { bcombat_allowed_sides = [civilian] };
			};
			["boot", [isServer, hasInterface, productVersion, BCR_loaded, isClass (configFile >> "CfgPatches" >> "cba_main"),
				!isNull player, if (isServer) then { [] } else { getPosATL player },
				getPosATL HC1, viewDistance, getObjectViewDistance, _family]] call BCR_emit;
			[BCR_loaded == (_mode != "native") && { diag_tickTime <= _limit }]
		};
		case "mark": {
			BCR_trial = _args select 0;
			["mark"] call BCR_emit;
			[true]
		};
		case "drain": {
			["drain"] call BCR_emit;
			private _out = BCR_rows;
			BCR_rows = [];
			[true, _out]
		};
		case "finish": {
			if (BCR_loaded) then {
				bcombat_degradation_distance = BCR_saved select 0;
				bcombat_allowed_sides = BCR_saved select 1;
			};
			[true, BCR_sequence]
		};
		default { [_op, _args] call BCR_family };
	}
};
true
