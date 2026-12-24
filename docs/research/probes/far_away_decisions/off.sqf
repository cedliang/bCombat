
// ---- Appended to bench\helpers.sqf by docs/research/probes/far_away_decisions/run.py, which sets FAD_off above.
// Switches off one thing that has no setting of its own, for this mission only.
// "pause": a soldier who opens fire is not held at speed 0 for it. He still fires, and the engine's own stops stay.
// "trips": the search behind every voluntary trip to another position finds nothing. Raising, looking, bursts and all other
// initiative stay. "renewal": a follower's formation order is never renewed. It only runs while Long Strides are off.
if ("trips" in FAD_off) then { bcombat_fnc_position_moves = {}; };
if ("renewal" in FAD_off) then { bcombat_fnc_can_refresh_formation = { false }; };
if ("pause" in FAD_off) then { bcombat_fnc_fire_pause_kind = { "" }; };
// "bridge" adds instead: maintenance renews a formation order with Long Strides on too, as long as Arma's alarm keeps the strides away.
if ("bridge" in FAD_off) then {
	FAD_fast = bcombat_fnc_fast_move;
	bcombat_fnc_fast_move = {
		private _result = _this call FAD_fast;
		private _u = _this select 0;
		// _releasedNow belongs to the caller, bcombat_fnc_try_combat_actions, which skips the renewal in the pass of a release.
		if (bcombat_allow_long_strides && { !isNil "_releasedNow" } && { !_releasedNow } && { combatBehaviour group _u == "COMBAT" }) then {
			[_u] call bcombat_fnc_try_refresh_formation;
		};
		if (isNil "_result") then { nil } else { _result }
	};
};
diag_log text format ["[FAD] off %1", FAD_off];
