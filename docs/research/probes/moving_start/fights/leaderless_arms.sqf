// Two arms in every mission, for cover without a leader. Goes in front of fight.sqf (run.py --extra). The dev feature is
// on in every field. In every second one the part holds: a soldier whose leader has fallen is held at his cover by a speed
// cap, only hops bring him there, and the takeover may stop him in his run. In the others the rule that asks for all this
// answers no, so they are as before the part. Until the first leader falls nothing sets the arms apart.
//
//   [LL] H  a hold noted while nobody leads: number, field, man, arm (1 has the part), mission time, metres from the cover, speed cap
//   [LL] S  the same soldier 0.3, 2 and 5 s later: number, seconds, alive, metres moved since, nobody leads still, how he got away
//           ("held" while the claim stands, else "over")
bcombat_dev_body = true;
MS_mission = _this select 0;
LL_n = 0;
LL_unled = bcombat_fnc_cover_unled;
bcombat_fnc_cover_unled = {
	params ["_unit"];
	private _id = _unit getVariable "MS_id";
	!isNil "_id" && { ((_id select 0) + MS_mission) mod 2 == 1 } && { _this call LL_unled }
};
LL_said = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
	params ["_u", "_activity", "_phase"];
	private _args = _this;
	isNil {
		private _id = _u getVariable "MS_id";
		if (!isNil "_id" && { _activity == "cover" } && { _phase == "holding" } && { [_u] call bcombat_fnc_is_leaderless }) then {
			LL_n = LL_n + 1;
			private _cover = [_u] call bcombat_fnc_cover_target;
			diag_log text format ["[LL] H %1", [LL_n, _id select 0, _id select 1, ((_id select 0) + MS_mission) mod 2, time toFixed 2,
				(if (_cover isEqualTo []) then { -1 } else { (getPosASL _u) distance2D _cover }) toFixed 2, getForcedSpeed _u] joinString "|"];
			private _hold = [_u] call bcombat_fnc_cover_hold;
			{
				[{
					params ["_u", "_n", "_after", "_from", "_hold"];
					if (isNull _u) exitWith {};
					diag_log text format ["[LL] S %1", [_n, _after, parseNumber alive _u, (_u distance2D _from) toFixed 2, parseNumber ([_u] call bcombat_fnc_is_leaderless),
						["over", "held"] select ([_u, "move"] call bcombat_fnc_owner_holds)] joinString "|"];
				}, [_u, LL_n, _x, getPosATL _u, _hold], _x] call CBA_fnc_waitAndExecute;
			} forEach [0.3, 2, 5];
		};
	};
	_args call LL_said
};
