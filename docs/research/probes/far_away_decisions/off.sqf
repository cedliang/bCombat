
// ---- Appended to bench\helpers.sqf by docs/research/probes/far_away_decisions/run.py, which sets FAD_off above.
// Switches off one thing that has no setting of its own, for this mission only.
// "pause": a soldier who opens fire is not held at speed 0 for it. He still fires, and the engine's own stops stay.
// "trips": the search behind every voluntary trip to another position finds nothing. Raising, looking, bursts and all other
// initiative stay. "renewal": a follower's formation order is never renewed. It only runs while Long Strides are off.
if ("trips" in FAD_off) then { bcombat_fnc_position_moves = {}; };
if ("renewal" in FAD_off) then { bcombat_fnc_can_refresh_formation = { false }; };
if ("pause" in FAD_off) then { bcombat_fnc_fire_pause_kind = { "" }; };
diag_log text format ["[FAD] off %1", FAD_off];
