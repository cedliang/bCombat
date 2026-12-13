params ["_op", "_args"];
switch (_op) do {
	case "place": { [_op, _args] call compile preprocessFileLineNumbers "knowledge.sqf" };
	case "attach": {
		_args params ["_pair", "_ids", "_subjects", "_here", "_marks", "_spots", "_walls"];
		BCR_wallIds = _walls;
		BCR_pair = _pair;
		BCR_trial = 0;
		BCR_marks = _marks;
		BCR_spots = _spots;
		private _limit = diag_tickTime + 10;
		waitUntil {
			sleep 0.05;
			BCR_units = _ids apply { objectFromNetId _x };
			BCR_targets = _subjects apply { objectFromNetId _x };
			diag_tickTime > _limit || { BCR_units findIf { !alive _x || { local _x != _here } } < 0
				&& { BCR_targets findIf { !alive _x || { local _x != isServer } } < 0 } }
		};
		if (diag_tickTime > _limit) exitWith { [false] };
		BCR_group = group (BCR_units select 0);
		BCR_key = BCR_group addEventHandler ["KnowsAboutChanged", {
			_this params ["_g", "_t", "_new", "_old"];
			["KnowsAboutChanged", [_g == BCR_group, BCR_targets find _t, _new, _old, local _g,
				BCR_units apply { (_x targetKnowledge _t) select 2 }, typeOf _t, netId _t,
				BCR_wallIds find (netId _t), BCR_units find _t, isNull _t,
				BCR_units apply { _t in (_x targets [true, 2000]) }]] call BCR_emit;
		}];
		["attach", [BCR_units apply { netId _x }, BCR_targets apply { netId _x }, local BCR_group, BCR_key]] call BCR_emit;
		[BCR_key >= 0 && { local BCR_group == _here }]
	};
	case "check": {
		["check", [local BCR_group, [0, 1] apply { (BCR_units select _x) distance2D (BCR_marks select _x) }]] call BCR_emit;
		{
			private _t = _x;
			private _i = _forEachIndex;
			private _reads = BCR_units apply {
				private _k = _x targetKnowledge _t;
				private _v = [_x, "VIEW", _t];
				private _s = _k select 2;
				private _about = _x knowsAbout _t;
				private _listed = _t in (_x targets [true, 2000]);
				private _age = if (BCR_loaded && local _x) then {
					([_x, _t] call bcombat_fnc_get_target_knowledge) select 1
				} else { -999 };
				[_k select 0, _k select 1, _s, _s >= 0, _k select 3, str (_k select 4), _k select 5,
					(_k select 6) isEqualTo [0, 0, 0], _about, _listed, _age,
					_v checkVisibility [eyePos _x, eyePos _t], _v checkVisibility [eyePos _x, aimPos _t],
					(_x targetKnowledge _t) select 2]
			};
			["read", [_i, local _t, _t distance2D (BCR_spots select _i), _reads]] call BCR_emit;
		} forEach BCR_targets;
		[BCR_units findIf { !alive _x || { local _x != local BCR_group } || { group _x != BCR_group } } < 0
			&& { BCR_targets findIf { !alive _x } < 0 }]
	};
	case "detach": {
		BCR_group removeEventHandler ["KnowsAboutChanged", BCR_key];
		["detach"] call BCR_emit;
		[true]
	};
	default { [false] };
}
